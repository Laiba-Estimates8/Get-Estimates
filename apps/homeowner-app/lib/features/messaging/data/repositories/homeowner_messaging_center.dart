import 'dart:async';
import 'dart:convert';

import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/messaging/data/support/bid_chat_image_encode.dart';
import 'package:app/features/messaging/data/support/bid_chat_incoming_feedback.dart';
import 'package:app/features/notifications/domain/entities/homeowner_notification_payload.dart';
import 'package:app/core/services/notification_service.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Deterministic Firestore id for the homeowner ↔ support thread.
String homeownerSupportThreadDocId(String uid) => 'homeowner_support_$uid';

Future<void> homeownerEnsureSupportThread(String uid) async {
  final id = homeownerSupportThreadDocId(uid);
  final ref = FirebaseFirestore.instance.collection('support_threads').doc(id);
  await ref.set({
    'threadType': 'homeowner_support',
    'participants': [uid],
    'homeownerId': uid,
    'lastMessage': '',
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
}

class SupportThreadPreview {
  const SupportThreadPreview({
    required this.threadId,
    required this.preview,
    required this.lastAt,
  });

  final String threadId;
  final String preview;
  final DateTime? lastAt;
}

class FabricatorThreadRow {
  const FabricatorThreadRow({
    required this.bidProjectId,
    required this.vendorId,
    required this.peerName,
    required this.companyName,
    required this.avatarUrl,
    required this.projectLabel,
    required this.preview,
    required this.lastAt,
    this.lastMessageDocId,
    this.lastMessageSenderId,
  });

  final String bidProjectId;
  final String vendorId;
  final String peerName;
  final String companyName;
  final String avatarUrl;
  final String projectLabel;
  final String preview;
  final DateTime? lastAt;
  final String? lastMessageDocId;
  final String? lastMessageSenderId;

  Map<String, dynamic> toCacheMap() {
    return <String, dynamic>{
      'bidProjectId': bidProjectId,
      'vendorId': vendorId,
      'peerName': peerName,
      'companyName': companyName,
      'avatarUrl': avatarUrl,
      'projectLabel': projectLabel,
      'preview': preview,
      'lastAtMs': lastAt?.millisecondsSinceEpoch,
      'lastMessageDocId': lastMessageDocId,
      'lastMessageSenderId': lastMessageSenderId,
    };
  }

  static FabricatorThreadRow? fromCacheMap(Map<String, dynamic> map) {
    final bidProjectId = (map['bidProjectId'] ?? '').toString().trim();
    final vendorId = (map['vendorId'] ?? '').toString().trim();
    if (bidProjectId.isEmpty || vendorId.isEmpty) return null;
    final peerName = (map['peerName'] ?? '').toString().trim();
    final projectLabel = (map['projectLabel'] ?? '').toString().trim();
    final preview = (map['preview'] ?? '').toString().trim();
    final lastAtMs = map['lastAtMs'];
    return FabricatorThreadRow(
      bidProjectId: bidProjectId,
      vendorId: vendorId,
      peerName: peerName.isEmpty ? 'Fabricator' : peerName,
      companyName: (map['companyName'] ?? '').toString().trim(),
      avatarUrl: (map['avatarUrl'] ?? '').toString().trim(),
      projectLabel: projectLabel.isEmpty ? 'Project' : projectLabel,
      preview: preview.isEmpty ? 'Tap to chat about the quote' : preview,
      lastAt: lastAtMs is int
          ? DateTime.fromMillisecondsSinceEpoch(lastAtMs)
          : null,
      lastMessageDocId: (map['lastMessageDocId'] ?? '').toString().trim(),
      lastMessageSenderId: (map['lastMessageSenderId'] ?? '').toString().trim(),
    );
  }
}

String formatMessageThreadTime(DateTime? t) {
  if (t == null) return '';
  final now = DateTime.now();
  final local = t.toLocal();
  final diff = now.difference(local);
  if (diff.inSeconds < 45) return 'Now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return DateFormat.E().format(local);
  return DateFormat.MMMd().format(local);
}

String _normalizeHomeownerProjectTitle(String value) {
  final cleaned = value
      .trim()
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) return 'Marketplace project';
  return cleaned
      .split(' ')
      .map((word) {
        if (word.isEmpty) return word;
        return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
      })
      .join(' ');
}

/// Live fabricator bid chats + support preview; drives Messages list and
/// foreground local notifications for inbound texts.
class HomeownerMessagingCenter extends ChangeNotifier {
  HomeownerMessagingCenter._();
  static final HomeownerMessagingCenter instance = HomeownerMessagingCenter._();

  bool _started = false;
  String? _uid;
  int _session = 0;

  /// True after an inbound fabricator/support chat message until the user opens Messages.
  bool _chatHeaderUnread = false;

  /// Highlights the home header chat icon (primary green + red dot).
  bool get chatHeaderUnread => _chatHeaderUnread;

  void clearChatHeaderUnread() {
    if (!_chatHeaderUnread) return;
    _chatHeaderUnread = false;
    notifyListeners();
  }

  SupportThreadPreview? supportPreview;
  List<FabricatorThreadRow> fabricatorThreads = const [];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _projectsSub;
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _responseSubs = {};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _fabricLastMessageSubs = {};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _fabricHomeownerGateSubs = {};
  final Map<String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>
  _fabricatorProfileSubs = {};

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _supportLastSub;

  final Map<String, String> _projectTitles = {};
  final Map<String, Map<String, _VendorBidInfo>> _vendorsByProject = {};
  final Map<String, Map<String, dynamic>> _fabricatorProfilesById = {};
  final Map<String, FabricatorThreadRow> _fabricRowsByKey = {};

  final Map<String, bool> _fabricPrimed = {};
  final Map<String, String> _lastFabricMsgDocId = {};

  /// Thread appears in Messages only after homeowner sends ≥1 message from bid chat.
  final Map<String, bool> _fabricThreadGateOpen = {};

  /// Latest message doc id the user has read in bid vendor chat (clears list unread).
  final Map<String, String> _fabricAcknowledgedMessageId = {};
  bool _supportPrimed = false;
  String? _lastSupportMsgDocId;

  /// Bold title + green dot when fabricator sent the latest message and the thread
  /// was not read in bid vendor chat since.
  bool fabricatorThreadHasUnread(FabricatorThreadRow row) {
    final docId = row.lastMessageDocId;
    final sender = row.lastMessageSenderId ?? '';
    if (docId == null || docId.isEmpty) return false;
    if (sender != row.vendorId) return false;
    final key = '${row.bidProjectId}::${row.vendorId}';
    final ack = _fabricAcknowledgedMessageId[key];
    return ack != docId;
  }

  static String _fabricAckPrefsKey(String uid) => 'ho_fabric_read_ack_v1_$uid';
  static String _fabricRowsPrefsKey(String uid) =>
      'ho_fabric_thread_rows_v1_$uid';

  void acknowledgeFabricatorThreadReadThrough(
    String bidProjectId,
    String vendorId,
    String latestMessageDocId,
  ) {
    if (latestMessageDocId.isEmpty) return;
    final key = '$bidProjectId::$vendorId';
    _fabricAcknowledgedMessageId[key] = latestMessageDocId;
    unawaited(_persistFabricReadAcks());
    notifyListeners();
  }

  Future<void> _persistFabricReadAcks() async {
    final uid = _uid;
    if (uid == null || uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _fabricAckPrefsKey(uid),
        jsonEncode(_fabricAcknowledgedMessageId),
      );
    } catch (e) {
      HomeownerLogger.repositoryWriteError(
        feature: 'messaging',
        route: 'homeowner_chat_threads',
        operation: 'persistFabricReadAcks',
        uid: uid,
        durationMs: 0,
        error: e,
        fields: <String, Object?>{
          'threadCount': _fabricAcknowledgedMessageId.length,
        },
      );
    }
  }

  Future<void> _loadFabricReadAcks(String uid, int session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_session != session) return;
      final raw = prefs.getString(_fabricAckPrefsKey(uid));
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      for (final e in decoded.entries) {
        final k = e.key.toString();
        final v = e.value.toString();
        if (k.isNotEmpty && v.isNotEmpty) {
          _fabricAcknowledgedMessageId[k] = v;
        }
      }
    } catch (e) {
      HomeownerLogger.repositoryLoadError(
        feature: 'messaging',
        route: 'homeowner_chat_threads',
        operation: 'loadFabricReadAcks',
        uid: uid,
        durationMs: 0,
        error: e,
      );
    }
  }

  Future<void> _loadCachedFabricRows(String uid, int session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_session != session) return;
      final raw = prefs.getString(_fabricRowsPrefsKey(uid));
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final rows = <String, FabricatorThreadRow>{};
      for (final item in decoded) {
        if (item is! Map) continue;
        final row = FabricatorThreadRow.fromCacheMap(
          Map<String, dynamic>.from(item),
        );
        if (row == null) continue;
        rows['${row.bidProjectId}::${row.vendorId}'] = row;
      }
      if (rows.isEmpty) return;
      _fabricRowsByKey
        ..clear()
        ..addAll(rows);
      _emitFabricList(persist: false);
    } catch (e) {
      HomeownerLogger.repositoryLoadError(
        feature: 'messaging',
        route: 'homeowner_chat_threads',
        operation: 'loadCachedFabricRows',
        uid: uid,
        durationMs: 0,
        error: e,
      );
    }
  }

  Future<void> _persistCachedFabricRows(List<FabricatorThreadRow> rows) async {
    final uid = _uid;
    if (uid == null || uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _fabricRowsPrefsKey(uid),
        jsonEncode(rows.map((row) => row.toCacheMap()).toList()),
      );
    } catch (e) {
      HomeownerLogger.repositoryWriteError(
        feature: 'messaging',
        route: 'homeowner_chat_threads',
        operation: 'persistCachedFabricRows',
        uid: uid,
        durationMs: 0,
        error: e,
        fields: <String, Object?>{'threadCount': rows.length},
      );
    }
  }

  void ensureStarted() {
    if (_started) return;
    _started = true;
    HomeownerAuthSessionUseCase.instance.authenticatedUserChanges.listen(
      _onAuthChanged,
    );
    final cur = HomeownerAuthSessionUseCase.instance.authenticatedUser;
    if (cur != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid !=
            cur.uid) {
          return;
        }
        if (_uid == cur.uid) return;
        unawaited(_bindUser(cur.uid));
      });
    }
  }

  void _onAuthChanged(User? user) {
    unawaited(_bindUser(user?.uid));
  }

  Future<void> _bindUser(String? uid) async {
    final session = ++_session;
    _cancelListeners();
    _uid = uid;
    supportPreview = null;
    fabricatorThreads = const [];
    _projectTitles.clear();
    _vendorsByProject.clear();
    _fabricRowsByKey.clear();
    _fabricPrimed.clear();
    _lastFabricMsgDocId.clear();
    _fabricThreadGateOpen.clear();
    _fabricAcknowledgedMessageId.clear();
    _supportPrimed = false;
    _lastSupportMsgDocId = null;
    _chatHeaderUnread = false;
    notifyListeners();

    if (uid == null || uid.isEmpty) return;

    await _loadFabricReadAcks(uid, session);
    if (_session != session) return;
    await _loadCachedFabricRows(uid, session);
    if (_session != session) return;

    try {
      await homeownerEnsureSupportThread(uid);
    } catch (e) {
      HomeownerLogger.repositoryWriteError(
        feature: 'messaging',
        route: 'homeowner_chat_threads',
        operation: 'ensureSupportThread',
        uid: uid,
        durationMs: 0,
        error: e,
        fields: <String, Object?>{
          'collection': 'support_threads',
          'documentPath': 'support_threads/${homeownerSupportThreadDocId(uid)}',
        },
      );
    }

    if (_session != session) return;
    HomeownerLogger.debug('firestore_stream_subscribe', <String, Object?>{
      'feature': 'messaging',
      'route': 'homeowner_chat_threads',
      'uid': uid,
      'collection': 'bid_projects',
      'queryShape': 'homeownerId==$uid',
      'operation': 'listenProjects',
    });
    _listenSupportLastMessage(uid);
    _projectsSub = FirebaseFirestore.instance
        .collection('bid_projects')
        .where('homeownerId', isEqualTo: uid)
        .snapshots()
        .listen(
          (snapshot) {
            if (_session == session) _onProjectsSnapshot(snapshot);
          },
          onError: (e) {
            HomeownerLogger.error('firestore_stream_error', <String, Object?>{
              'feature': 'messaging',
              'route': 'homeowner_chat_threads',
              'uid': uid,
              'collection': 'bid_projects',
              'queryShape': 'homeownerId==$uid',
              'operation': 'listenProjects',
              'errorType': e.runtimeType.toString(),
            }, error: e);
          },
        );
  }

  void _cancelListeners() {
    _projectsSub?.cancel();
    _projectsSub = null;
    for (final s in _responseSubs.values) {
      s.cancel();
    }
    _responseSubs.clear();
    for (final s in _fabricLastMessageSubs.values) {
      s.cancel();
    }
    _fabricLastMessageSubs.clear();
    for (final s in _fabricHomeownerGateSubs.values) {
      s.cancel();
    }
    _fabricHomeownerGateSubs.clear();
    for (final s in _fabricatorProfileSubs.values) {
      s.cancel();
    }
    _fabricatorProfileSubs.clear();
    _fabricatorProfilesById.clear();
    _supportLastSub?.cancel();
    _supportLastSub = null;
  }

  void _onProjectsSnapshot(QuerySnapshot<Map<String, dynamic>> snap) {
    final uid = _uid;
    if (uid == null) return;

    final active = <String>{};
    for (final d in snap.docs) {
      active.add(d.id);
      final data = d.data();
      final title = (data['title'] ?? data['scope'] ?? 'Marketplace project')
          .toString()
          .trim();
      _projectTitles[d.id] = _normalizeHomeownerProjectTitle(title);
      _listenResponses(d.id);
    }

    for (final id in _responseSubs.keys.toList()) {
      if (!active.contains(id)) {
        _responseSubs.remove(id)?.cancel();
        _removeFabricListenersForProject(id);
        _vendorsByProject.remove(id);
        _projectTitles.remove(id);
      }
    }
  }

  void _listenResponses(String projectId) {
    if (_responseSubs.containsKey(projectId)) return;
    final session = _session;
    _responseSubs[projectId] = FirebaseFirestore.instance
        .collection('bid_projects')
        .doc(projectId)
        .collection('responses')
        .snapshots()
        .listen(
          (snap) {
            if (_session == session) _onResponsesSnapshot(projectId, snap);
          },
          onError: (e) {
            HomeownerLogger.error('firestore_stream_error', <String, Object?>{
              'feature': 'messaging',
              'route': 'homeowner_chat_threads',
              'uid': _uid,
              'collection': 'bid_projects',
              'documentPath': 'bid_projects/$projectId/responses',
              'operation': 'listenResponses',
              'bidProjectId': projectId,
              'errorType': e.runtimeType.toString(),
            }, error: e);
          },
        );
  }

  void _onResponsesSnapshot(
    String projectId,
    QuerySnapshot<Map<String, dynamic>> snap,
  ) {
    final previousVendorIds =
        _vendorsByProject[projectId]?.keys.toSet() ?? const <String>{};
    final byVendor = <String, _VendorBidInfo>{};
    for (final d in snap.docs) {
      final m = d.data();
      final vendorId = (m['vendorId'] ?? '').toString().trim();
      if (vendorId.isEmpty) continue;
      _listenFabricatorProfile(vendorId);
      final vendorName = (m['vendorName'] ?? '').toString().trim();
      final companyName = (m['companyName'] ?? m['vendorCompany'] ?? '')
          .toString()
          .trim();
      final avatarUrl =
          (m['photoUrl'] ??
                  m['photoURL'] ??
                  m['profileImageUrl'] ??
                  m['profileImage'] ??
                  m['avatarUrl'] ??
                  m['imageUrl'] ??
                  '')
              .toString()
              .trim();
      final name = vendorName.isNotEmpty ? vendorName : 'Fabricator';
      byVendor[vendorId] = _VendorBidInfo(
        peerName: name,
        companyName: companyName,
        avatarUrl: avatarUrl,
      );
    }
    _vendorsByProject[projectId] = byVendor;
    for (final vendorId in previousVendorIds.difference(
      byVendor.keys.toSet(),
    )) {
      _releaseFabricatorProfileIfUnused(
        vendorId,
        excludingProjectId: projectId,
      );
    }

    final wantKeys = <String>{};
    for (final vid in byVendor.keys) {
      wantKeys.add('$projectId::$vid');
    }
    for (final k in _fabricLastMessageSubs.keys.toList()) {
      if (k.startsWith('$projectId::') && !wantKeys.contains(k)) {
        _fabricLastMessageSubs.remove(k)?.cancel();
        _fabricHomeownerGateSubs.remove(k)?.cancel();
        _fabricPrimed.remove(k);
        _lastFabricMsgDocId.remove(k);
        _fabricThreadGateOpen.remove(k);
      }
    }

    for (final vid in byVendor.keys) {
      _listenFabricHomeownerGate(
        projectId: projectId,
        vendorId: vid,
        peerName: byVendor[vid]!.peerName,
      );
      _listenFabricLastMessage(
        projectId: projectId,
        vendorId: vid,
        peerName: byVendor[vid]!.peerName,
      );
    }
    _pruneFabricRowsForProject(projectId);
  }

  void _listenFabricatorProfile(String vendorId) {
    if (_fabricatorProfileSubs.containsKey(vendorId)) return;
    final session = _session;
    _fabricatorProfileSubs[vendorId] = FirebaseFirestore.instance
        .collection('fabricators')
        .doc(vendorId)
        .snapshots()
        .listen(
          (doc) {
            if (_session != session) return;
            final data = doc.data();
            if (data == null) {
              _fabricatorProfilesById.remove(vendorId);
            } else {
              _fabricatorProfilesById[vendorId] = data;
            }
            _refreshFabricRowsForVendor(vendorId);
          },
          onError: (e) {
            HomeownerLogger.error('firestore_stream_error', <String, Object?>{
              'feature': 'messaging',
              'route': 'homeowner_chat_threads',
              'uid': _uid,
              'collection': 'fabricators',
              'documentPath': 'fabricators/$vendorId',
              'operation': 'listenFabricatorProfile',
              'vendorId': vendorId,
              'errorType': e.runtimeType.toString(),
            }, error: e);
          },
        );
  }

  void _refreshFabricRowsForVendor(String vendorId) {
    var changed = false;
    for (final entry in _fabricRowsByKey.entries.toList()) {
      final row = entry.value;
      if (row.vendorId != vendorId) continue;
      final info = _vendorInfo(row.bidProjectId, vendorId);
      if (info == null) continue;
      _fabricRowsByKey[entry.key] = FabricatorThreadRow(
        bidProjectId: row.bidProjectId,
        vendorId: row.vendorId,
        peerName: info.peerName,
        companyName: info.companyName,
        avatarUrl: info.avatarUrl,
        projectLabel: row.projectLabel,
        preview: row.preview,
        lastAt: row.lastAt,
        lastMessageDocId: row.lastMessageDocId,
        lastMessageSenderId: row.lastMessageSenderId,
      );
      changed = true;
    }
    if (changed) {
      _emitFabricList();
    }
  }

  _VendorBidInfo? _vendorInfo(String projectId, String vendorId) {
    final response = _vendorsByProject[projectId]?[vendorId];
    final profile = _fabricatorProfilesById[vendorId];
    if (response == null && profile == null) return null;
    return _VendorBidInfo(
      peerName: _firstNonEmpty([
        profile?['fullName'],
        profile?['name'],
        profile?['displayName'],
        response?.peerName,
      ], fallback: 'Fabricator'),
      companyName: _firstNonEmpty([
        profile?['companyName'],
        profile?['businessName'],
        response?.companyName,
      ]),
      avatarUrl: _firstNonEmpty([
        if (profile != null) resolveFirestoreImageUri(profile),
        profile?['photoURL'],
        profile?['profileImageUrl'],
        profile?['profileImage'],
        profile?['avatarUrl'],
        profile?['imageUrl'],
        response?.avatarUrl,
      ]),
    );
  }

  void _removeFabricListenersForProject(String projectId) {
    final vendorIds = _vendorsByProject[projectId]?.keys.toList() ?? const [];
    for (final k in _fabricLastMessageSubs.keys.toList()) {
      if (k.startsWith('$projectId::')) {
        _fabricLastMessageSubs.remove(k)?.cancel();
        _fabricHomeownerGateSubs.remove(k)?.cancel();
        _fabricPrimed.remove(k);
        _lastFabricMsgDocId.remove(k);
        _fabricThreadGateOpen.remove(k);
      }
    }
    _fabricRowsByKey.removeWhere((k, _) => k.startsWith('$projectId::'));
    for (final vendorId in vendorIds) {
      _releaseFabricatorProfileIfUnused(
        vendorId,
        excludingProjectId: projectId,
      );
    }
    _emitFabricList();
  }

  void _releaseFabricatorProfileIfUnused(
    String vendorId, {
    String? excludingProjectId,
  }) {
    final stillUsed = _vendorsByProject.entries.any(
      (entry) =>
          entry.key != excludingProjectId && entry.value.containsKey(vendorId),
    );
    if (stillUsed) return;
    _fabricatorProfileSubs.remove(vendorId)?.cancel();
    _fabricatorProfilesById.remove(vendorId);
  }

  void _pruneFabricRowsForProject(String projectId) {
    final vendors = _vendorsByProject[projectId];
    if (vendors == null || vendors.isEmpty) {
      for (final key in _fabricRowsByKey.keys.toList()) {
        if (!key.startsWith('$projectId::')) continue;
        final vendorId = key.substring(projectId.length + 2);
        _releaseFabricatorProfileIfUnused(
          vendorId,
          excludingProjectId: projectId,
        );
      }
      _fabricRowsByKey.removeWhere((k, _) => k.startsWith('$projectId::'));
      _emitFabricList();
      return;
    }
    final removedVendorIds = <String>[];
    _fabricRowsByKey.removeWhere((k, _) {
      if (!k.startsWith('$projectId::')) return false;
      final vid = k.substring(projectId.length + 2);
      final remove = !vendors.containsKey(vid);
      if (remove) removedVendorIds.add(vid);
      return remove;
    });
    for (final vendorId in removedVendorIds) {
      _releaseFabricatorProfileIfUnused(
        vendorId,
        excludingProjectId: projectId,
      );
    }
    _emitFabricList();
  }

  void _listenFabricHomeownerGate({
    required String projectId,
    required String vendorId,
    required String peerName,
  }) {
    final key = '$projectId::$vendorId';
    if (_fabricHomeownerGateSubs.containsKey(key)) return;
    final session = _session;
    final uid = _uid;
    if (uid == null || uid.isEmpty) return;

    final q = FirebaseFirestore.instance
        .collection('bid_projects')
        .doc(projectId)
        .collection('vendor_chats')
        .doc(vendorId)
        .collection('messages')
        .where('senderId', isEqualTo: uid)
        .limit(1);

    _fabricHomeownerGateSubs[key] = q.snapshots().listen(
      (snap) {
        if (_session != session) return;
        final wasOpen = _fabricThreadGateOpen[key] ?? false;
        final open = snap.docs.isNotEmpty;
        _fabricThreadGateOpen[key] = open;
        if (!open) {
          _fabricRowsByKey.remove(key);
          _emitFabricList();
          return;
        }
        if (!wasOpen) {
          _fabricLastMessageSubs.remove(key)?.cancel();
          _listenFabricLastMessage(
            projectId: projectId,
            vendorId: vendorId,
            peerName: peerName,
          );
        }
        _upsertFabricPlaceholderRow(
          projectId: projectId,
          vendorId: vendorId,
          peerName: peerName,
        );
        _emitFabricList();
      },
      onError: (e) {
        HomeownerLogger.error('firestore_stream_error', <String, Object?>{
          'feature': 'messaging',
          'route': 'homeowner_chat_threads',
          'uid': _uid,
          'collection': 'bid_projects',
          'documentPath':
              'bid_projects/$projectId/vendor_chats/$vendorId/messages',
          'operation': 'listenFabricHomeownerGate',
          'bidProjectId': projectId,
          'vendorId': vendorId,
          'errorType': e.runtimeType.toString(),
        }, error: e);
      },
    );
  }

  void _upsertFabricPlaceholderRow({
    required String projectId,
    required String vendorId,
    required String peerName,
  }) {
    final key = '$projectId::$vendorId';
    if (_fabricRowsByKey.containsKey(key)) return;
    final label = _projectTitles[projectId] ?? 'Project';
    final info =
        _vendorInfo(projectId, vendorId) ??
        _VendorBidInfo(peerName: peerName, companyName: '', avatarUrl: '');
    _fabricRowsByKey[key] = FabricatorThreadRow(
      bidProjectId: projectId,
      vendorId: vendorId,
      peerName: info.peerName,
      companyName: info.companyName,
      avatarUrl: info.avatarUrl,
      projectLabel: label,
      preview: 'Tap to chat about the quote',
      lastAt: null,
    );
  }

  void _emitFabricList({bool persist = true}) {
    final list = _fabricRowsByKey.values.toList();
    list.sort((a, b) {
      final ta = a.lastAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final tb = b.lastAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return tb.compareTo(ta);
    });
    fabricatorThreads = list;
    if (persist) {
      unawaited(_persistCachedFabricRows(list));
    }
    notifyListeners();
  }

  String _previewForFabricMessage(Map<String, dynamic> data) {
    final msgType = (data['messageType'] ?? '').toString();
    if (msgType == kBidChatMessageTypeImage) {
      return kBidChatImagePlaceholderText;
    }
    var preview = (data['text'] ?? '').toString().trim();
    if (preview.isEmpty) preview = 'New message';
    return preview;
  }

  void _listenFabricLastMessage({
    required String projectId,
    required String vendorId,
    required String peerName,
  }) {
    final key = '$projectId::$vendorId';
    if (_fabricLastMessageSubs.containsKey(key)) return;
    final session = _session;

    final q = FirebaseFirestore.instance
        .collection('bid_projects')
        .doc(projectId)
        .collection('vendor_chats')
        .doc(vendorId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(1);

    _fabricLastMessageSubs[key] = q.snapshots().listen(
      (snap) {
        if (_session != session) return;
        final uid = _uid;
        if (uid == null) return;

        final gateOpen = _fabricThreadGateOpen[key] ?? false;
        if (!gateOpen) {
          _fabricRowsByKey.remove(key);
          _emitFabricList();
          return;
        }

        String preview = 'Tap to chat about the quote';
        DateTime? lastAt;
        String? lastDocId;
        String? lastSenderId;
        if (snap.docs.isNotEmpty) {
          final doc = snap.docs.first;
          final data = doc.data();
          preview = _previewForFabricMessage(data);
          final ca = data['createdAt'];
          if (ca is Timestamp) lastAt = ca.toDate();
          lastDocId = doc.id;
          lastSenderId = (data['senderId'] ?? '').toString();
          _handleFabricInbound(
            threadKey: key,
            bidProjectId: projectId,
            vendorId: vendorId,
            peerName: peerName,
            docId: doc.id,
            messageData: data,
            myUid: uid,
          );
        }

        final label = _projectTitles[projectId] ?? 'Project';
        final info =
            _vendorInfo(projectId, vendorId) ??
            _VendorBidInfo(peerName: peerName, companyName: '', avatarUrl: '');
        _fabricRowsByKey[key] = FabricatorThreadRow(
          bidProjectId: projectId,
          vendorId: vendorId,
          peerName: info.peerName,
          companyName: info.companyName,
          avatarUrl: info.avatarUrl,
          projectLabel: label,
          preview: preview,
          lastAt: lastAt,
          lastMessageDocId: lastDocId,
          lastMessageSenderId: lastSenderId,
        );
        _emitFabricList();
      },
      onError: (e) {
        HomeownerLogger.error('firestore_stream_error', <String, Object?>{
          'feature': 'messaging',
          'route': 'homeowner_chat_threads',
          'uid': _uid,
          'collection': 'bid_projects',
          'documentPath':
              'bid_projects/$projectId/vendor_chats/$vendorId/messages',
          'operation': 'listenFabricLastMessage',
          'bidProjectId': projectId,
          'vendorId': vendorId,
          'errorType': e.runtimeType.toString(),
        }, error: e);
      },
    );
  }

  void _handleFabricInbound({
    required String threadKey,
    required String bidProjectId,
    required String vendorId,
    required String peerName,
    required String docId,
    required Map<String, dynamic> messageData,
    required String myUid,
  }) {
    if (!(_fabricThreadGateOpen[threadKey] ?? false)) return;

    final primed = _fabricPrimed[threadKey] ?? false;
    if (!primed) {
      _fabricPrimed[threadKey] = true;
      _lastFabricMsgDocId[threadKey] = docId;
      return;
    }
    final prev = _lastFabricMsgDocId[threadKey];
    if (prev == docId) return;
    _lastFabricMsgDocId[threadKey] = docId;

    final sender = (messageData['senderId'] ?? '').toString();
    if (sender.isEmpty || sender == myUid) return;

    final msgType = (messageData['messageType'] ?? '').toString();
    final text = (messageData['text'] ?? '').toString().trim();
    final body = msgType == kBidChatMessageTypeImage
        ? 'Sent a photo'
        : text.isEmpty
        ? 'New message'
        : (text.length > 140 ? '${text.substring(0, 140)}…' : text);

    _chatHeaderUnread = true;
    unawaited(BidChatIncomingFeedback.play());
    unawaited(
      NotificationService.instance.showInboundChatNotification(
        title: peerName,
        body: body,
        data: HomeownerNotificationPayload.fabricatorChat(
          bidProjectId: bidProjectId,
          vendorId: vendorId,
          peerTitle: peerName,
        ),
      ),
    );
  }

  void _listenSupportLastMessage(String uid) {
    final session = _session;
    final tid = homeownerSupportThreadDocId(uid);
    _supportLastSub?.cancel();
    final q = FirebaseFirestore.instance
        .collection('support_threads')
        .doc(tid)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(1);

    _supportLastSub = q.snapshots().listen(
      (snap) {
        if (_session != session) return;
        String preview = 'Hello! How can we help you today?';
        DateTime? lastAt;
        if (snap.docs.isNotEmpty) {
          final doc = snap.docs.first;
          final data = doc.data();
          preview = (data['text'] ?? '').toString().trim();
          if (preview.isEmpty) preview = 'New message';
          final ca = data['createdAt'];
          if (ca is Timestamp) lastAt = ca.toDate();
          _handleSupportInbound(docId: doc.id, messageData: data, myUid: uid);
        }
        supportPreview = SupportThreadPreview(
          threadId: tid,
          preview: preview,
          lastAt: lastAt,
        );
        notifyListeners();
      },
      onError: (e) {
        HomeownerLogger.error('firestore_stream_error', <String, Object?>{
          'feature': 'messaging',
          'route': 'homeowner_chat_threads',
          'uid': _uid,
          'collection': 'support_threads',
          'documentPath': 'support_threads/$tid/messages',
          'operation': 'listenSupportLastMessage',
          'errorType': e.runtimeType.toString(),
        }, error: e);
      },
    );
  }

  void _handleSupportInbound({
    required String docId,
    required Map<String, dynamic> messageData,
    required String myUid,
  }) {
    if (!_supportPrimed) {
      _supportPrimed = true;
      _lastSupportMsgDocId = docId;
      return;
    }
    if (_lastSupportMsgDocId == docId) return;
    _lastSupportMsgDocId = docId;

    final sender = (messageData['senderId'] ?? '').toString();
    if (sender.isEmpty || sender == myUid) return;

    final text = (messageData['text'] ?? '').toString().trim();
    final body = text.isEmpty
        ? 'Support sent a new message'
        : (text.length > 140 ? '${text.substring(0, 140)}…' : text);

    _chatHeaderUnread = true;
    unawaited(BidChatIncomingFeedback.play());
    unawaited(
      NotificationService.instance.showInboundChatNotification(
        title: 'Support',
        body: body,
        data: HomeownerNotificationPayload.supportChat(),
      ),
    );
  }
}

String _firstNonEmpty(List<dynamic> values, {String fallback = ''}) {
  for (final value in values) {
    final text = (value ?? '').toString().trim();
    if (text.isNotEmpty) return text;
  }
  return fallback;
}

class _VendorBidInfo {
  _VendorBidInfo({
    required this.peerName,
    this.companyName = '',
    this.avatarUrl = '',
  });
  final String peerName;
  final String companyName;
  final String avatarUrl;
}
