import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// One row on **Bid on Estimates** backed by [bid_projects] / Firestore.
class FabricatorOpenBidListing {
  const FabricatorOpenBidListing({
    required this.bidProjectId,
    required this.title,
    required this.customerName,
    required this.daysLeftText,
    required this.windowsText,
    required this.sizeText,
    required this.tags,
    required this.budgetText,
    required this.customerBudgetPkr,
    required this.postedAgoText,
  });

  final String bidProjectId;
  final String title;
  final String customerName;
  final String daysLeftText;
  final String windowsText;
  final String sizeText;
  final List<String> tags;
  final String budgetText;
  final int customerBudgetPkr;
  final String postedAgoText;
}

/// Loads marketplace [bid_projects] for fabricators and maps them to UI models.
class FabricatorBidProjectsRepository {
  FabricatorBidProjectsRepository._();
  static final FabricatorBidProjectsRepository instance =
      FabricatorBidProjectsRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final _pkrFmt = NumberFormat('#,##0');

  String _formatPkr(int v) => 'PKR ${_pkrFmt.format(v)}';

  bool _isListingOpen(Map<String, dynamic> d, DateTime now) {
    final accepted = (d['acceptedResponseId'] ?? '').toString().trim();
    if (accepted.isNotEmpty) return false;
    final status = (d['status'] ?? 'Live').toString().toLowerCase();
    if (status == 'closed' || status == 'cancelled') return false;
    final exp = d['expiresAt'];
    if (exp is Timestamp && !exp.toDate().isAfter(now)) return false;
    return true;
  }

  Future<bool> _vendorAlreadyBid(String projectId, String vendorUid) async {
    if (projectId.isEmpty || vendorUid.isEmpty) return true;
    try {
      final q = await _db
          .collection('bid_projects')
          .doc(projectId)
          .collection('responses')
          .where('vendorId', isEqualTo: vendorUid)
          .limit(1)
          .get();
      return q.docs.isNotEmpty;
    } catch (e) {
      debugPrint('[FabricatorBidProjects] alreadyBid check: $e');
      return true;
    }
  }

  /// Same resolution order as homeowner [bidProjectEstimatedAmountPkr]: payload
  /// totals first (windows sum, totalBudget, budgetPkr), then [estimatedAmountByApp].
  int _parseCustomerBudget(Map<String, dynamic> d) {
    final raw = d['estimatePayload'];
    if (raw is Map) {
      final p = Map<String, dynamic>.from(raw);
      final bp = p['budgetPkr'];
      if (bp is int) return bp;
      if (bp is num) return bp.round();
      final tb = p['totalBudget'];
      if (tb is int) return tb;
      if (tb is num) return tb.round();
      final we = p['windowEstimates'];
      if (we is List) {
        var sum = 0.0;
        for (final e in we) {
          if (e is Map) {
            final t = e['total'];
            if (t is num) sum += t.toDouble();
          }
        }
        if (sum > 0) return sum.round();
      }
    }
    final v = d['estimatedAmountByApp'];
    if (v is int) return v;
    if (v is num) return v.round();
    return 0;
  }

  String _postedAgo(dynamic createdAt) {
    if (createdAt is! Timestamp) return '';
    final t = createdAt.toDate();
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat.yMMMd().format(t);
  }

  String _daysLeftText(dynamic expiresAt) {
    if (expiresAt is! Timestamp) return 'Open';
    final exp = expiresAt.toDate();
    final d = exp.difference(DateTime.now()).inDays;
    if (d < 0) return 'Expired';
    if (d == 0) return 'Last day';
    return '$d days left';
  }

  FabricatorOpenBidListing _openListingFromDoc(
    String id,
    Map<String, dynamic> d,
  ) {
    final scope = (d['scope'] ?? '').toString().trim();
    var title = (d['projectTitle'] ?? '').toString().trim();
    if (title.isEmpty) title = scope.isNotEmpty ? scope : 'Marketplace project';
    final customer = (d['homeownerName'] ?? 'Customer').toString().trim();
    final budgetPkr = _parseCustomerBudget(d);
    final payload = Map<String, dynamic>.from(
      (d['estimatePayload'] as Map?)?.cast<String, dynamic>() ?? const {},
    );

    final windowsText = _windowsLine(scope, payload);
    final sizeText = _sizeLine(scope, payload);
    final tags = <String>[
      if (scope.isNotEmpty) scope,
      ..._extraTags(payload),
    ];

    return FabricatorOpenBidListing(
      bidProjectId: id,
      title: title,
      customerName: customer.isEmpty ? 'Customer' : customer,
      daysLeftText: _daysLeftText(d['expiresAt']),
      windowsText: windowsText,
      sizeText: sizeText,
      tags: tags.isEmpty ? ['Marketplace'] : tags,
      budgetText: budgetPkr > 0 ? _formatPkr(budgetPkr) : 'PKR —',
      customerBudgetPkr: budgetPkr,
      postedAgoText: _postedAgo(d['createdAt']),
    );
  }

  String _windowsLine(String scope, Map<String, dynamic> payload) {
    if (scope == 'windows') {
      final n = payload['panelCount'] ?? payload['windowCount'];
      if (n is num) return '${n.round()} windows';
    }
    return scope.isNotEmpty ? scope : 'Estimate';
  }

  String _sizeLine(String scope, Map<String, dynamic> payload) {
    final w = payload['width'] ?? payload['length'];
    final h = payload['height'];
    if (w != null && h != null) return '$w × $h';
    return '—';
  }

  List<String> _extraTags(Map<String, dynamic> payload) {
    final m = payload['material'] ?? payload['materialLabel'];
    if (m != null && m.toString().trim().isNotEmpty) {
      return [m.toString().trim()];
    }
    return const [];
  }

  Future<List<FabricatorOpenBidListing>> _mapOpenListings(
    QuerySnapshot<Map<String, dynamic>> snap,
    String vendorUid,
  ) async {
    final now = DateTime.now();
    final out = <FabricatorOpenBidListing>[];
    for (final doc in snap.docs) {
      final d = doc.data();
      final homeownerId = (d['homeownerId'] ?? '').toString();
      if (homeownerId == vendorUid) continue;
      if (!_isListingOpen(d, now)) continue;
      if (await _vendorAlreadyBid(doc.id, vendorUid)) continue;
      out.add(_openListingFromDoc(doc.id, d));
    }
    return out;
  }

  /// Live listings the current fabricator can bid on (excludes own posts & already bid).
  Stream<List<FabricatorOpenBidListing>> watchOpenBidListings() {
    return FirebaseAuth.instance.authStateChanges().asyncExpand((user) {
      if (user == null) {
        return Stream.value(const <FabricatorOpenBidListing>[]);
      }
      return _db
          .collection('bid_projects')
          .orderBy('createdAt', descending: true)
          .limit(40)
          .snapshots()
          .asyncMap((snap) => _mapOpenListings(snap, user.uid));
    });
  }

  String _statusLabel(
    Map<String, dynamic> project,
    String myResponseDocId,
    Map<String, dynamic> response,
  ) {
    final accepted = (project['acceptedResponseId'] ?? '').toString().trim();
    final homeownerDecision =
        (response['homeownerDecision'] ?? '').toString().trim().toLowerCase();
    if (accepted.isNotEmpty && accepted == myResponseDocId) {
      return 'Accepted';
    }
    if (homeownerDecision == 'rejected') {
      return 'Rejected';
    }
    if (accepted.isNotEmpty && accepted != myResponseDocId) {
      return 'Rejected';
    }
    return 'Pending';
  }

  FabricatorProjectCardData _cardFromProjectAndResponse({
    required String bidProjectId,
    required Map<String, dynamic> project,
    required QueryDocumentSnapshot<Map<String, dynamic>> responseDoc,
  }) {
    final resp = responseDoc.data();
    final quote = (resp['quotationAmount'] as num?)?.round() ?? 0;
    final scope = (project['scope'] ?? '').toString().trim();
    var title = (project['projectTitle'] ?? '').toString().trim();
    if (title.isEmpty) title = scope.isNotEmpty ? scope : 'Project';
    final customer = (project['homeownerName'] ?? '').toString().trim();
    final budgetPkr = _parseCustomerBudget(project);
    final payload = Map<String, dynamic>.from(
      (project['estimatePayload'] as Map?)?.cast<String, dynamic>() ?? const {},
    );

    final status = _statusLabel(project, responseDoc.id, resp);
    final estimatesText =
        quote > 0 ? 'Your quote: ${_formatPkr(quote)}' : 'Bid submitted';

    return FabricatorProjectCardData(
      designId: bidProjectId,
      title: title,
      status: status,
      location: customer.isEmpty ? 'Customer' : customer,
      customerName: customer.isEmpty ? 'Customer' : customer,
      windowsText: _windowsLine(scope, payload),
      sizeText: _sizeLine(scope, payload),
      tags: <String>[
        if (scope.isNotEmpty) scope,
        ..._extraTags(payload),
      ],
      budgetText: budgetPkr > 0 ? _formatPkr(budgetPkr) : 'PKR —',
      estimatesText: estimatesText,
      dateText: _postedAgo(project['createdAt']),
      postedAgoText: _postedAgo(resp['createdAt']),
      customerBudgetPkr: budgetPkr,
    );
  }

  Future<List<FabricatorProjectCardData>> _mapMyBidCards(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) async {
    final latestByProject =
        <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    for (final doc in snap.docs) {
      final parent = doc.reference.parent.parent;
      if (parent == null) continue;
      final pid = parent.id;
      final prev = latestByProject[pid];
      if (prev == null) {
        latestByProject[pid] = doc;
        continue;
      }
      final a = doc.data()['createdAt'];
      final b = prev.data()['createdAt'];
      if (a is Timestamp && b is Timestamp) {
        if (a.toDate().isAfter(b.toDate())) {
          latestByProject[pid] = doc;
        }
      } else {
        latestByProject[pid] = doc;
      }
    }

    final entries = latestByProject.entries.toList()
      ..sort((a, b) {
        final ta = a.value.data()['createdAt'];
        final tb = b.value.data()['createdAt'];
        if (ta is Timestamp && tb is Timestamp) {
          return tb.toDate().compareTo(ta.toDate());
        }
        return 0;
      });

    final cards = <FabricatorProjectCardData>[];
    for (final e in entries) {
      try {
        final projectSnap =
            await _db.collection('bid_projects').doc(e.key).get();
        if (!projectSnap.exists) continue;
        final data = projectSnap.data() ?? {};
        cards.add(
          _cardFromProjectAndResponse(
            bidProjectId: e.key,
            project: data,
            responseDoc: e.value,
          ),
        );
      } catch (err) {
        debugPrint('[FabricatorBidProjects] map card ${e.key}: $err');
      }
    }
    return cards;
  }

  /// Projects where the current user has submitted a [responses] doc (My Projects).
  Stream<List<FabricatorProjectCardData>> watchMyBidProjectCards() {
    return FirebaseAuth.instance.authStateChanges().asyncExpand((user) {
      if (user == null) {
        return Stream.value(const <FabricatorProjectCardData>[]);
      }
      return _db
          .collectionGroup('responses')
          .where('vendorId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .limit(40)
          .snapshots()
          .asyncMap(_mapMyBidCards);
    });
  }
}
