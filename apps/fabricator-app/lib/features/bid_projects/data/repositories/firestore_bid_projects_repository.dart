import 'dart:async';
import 'package:get_estimates_chat/get_estimates_chat.dart';

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/sync/fabricator_operation_outbox.dart';
import 'package:app/core/sync/pending_fabricator_operation.dart';
import 'package:app/core/sync/watch_account_polling.dart';
import 'package:app/features/bid_projects/data/mappers/bid_project_listing_mapper.dart';
import 'package:app/features/bid_projects/data/models/bid_project_listing_record.dart';
import 'package:app/features/bid_projects/domain/policies/bid_project_access_policy.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

bool isFabricatorBidProjectOpen(Map<String, dynamic> data, DateTime now) {
  final accepted = (data['acceptedResponseId'] ?? '').toString().trim();
  if (accepted.isNotEmpty) return false;
  final status = (data['status'] ?? 'Live').toString().trim().toLowerCase();
  if (status == 'closed' || status == 'cancelled') return false;
  final expiresAt = data['expiresAt'];
  if (expiresAt is Timestamp && !expiresAt.toDate().isAfter(now)) return false;
  return true;
}

DateTime? _dateTimeFromBackend(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

List<Map<String, dynamic>> _fabricatorWindowRows(Map<String, dynamic> payload) {
  final raw = payload['windowEstimates'];
  if (raw is! List) return const <Map<String, dynamic>>[];
  return raw
      .whereType<Map>()
      .map((row) => Map<String, dynamic>.from(row))
      .toList(growable: false);
}

String fabricatorWindowsLine(String scope, Map<String, dynamic> payload) {
  if (scope.toLowerCase() != 'windows') {
    final panelCount = bidProjectsInt(payload['panelCount']);
    if (panelCount > 0) {
      return '$panelCount ${panelCount == 1 ? 'panel' : 'panels'}';
    }
    final flow = (payload['flowLabel'] ?? '').toString().trim();
    if (flow.isNotEmpty) return flow;
    final normalized = scope.replaceAll('_', ' ').trim();
    return normalized.isNotEmpty ? normalized : 'Estimate';
  }
  final rows = _fabricatorWindowRows(payload);
  final names = payload['windowNames'];
  final legacyCount = payload['windowCount'] ?? payload['panelCount'];
  final count = rows.isNotEmpty
      ? rows.length
      : names is List && names.isNotEmpty
      ? names.length
      : legacyCount is num
      ? legacyCount.round()
      : 0;
  return count > 0 ? '$count ${count == 1 ? 'window' : 'windows'}' : 'Windows';
}

String fabricatorWindowSizeLine(Map<String, dynamic> payload) {
  final rows = _fabricatorWindowRows(payload);
  final dimensions = <String>[];
  for (final row in rows) {
    final width = (row['width'] ?? row['widthText'] ?? '').toString().trim();
    final height = (row['height'] ?? row['heightText'] ?? '').toString().trim();
    if (width.isNotEmpty && height.isNotEmpty) {
      dimensions.add('$width × $height');
    }
  }
  if (dimensions.length == 1) return dimensions.first;
  if (dimensions.length > 1) {
    return '${dimensions.first} + ${dimensions.length - 1} more';
  }
  final width = payload['width'] ?? payload['length'];
  final height = payload['height'];
  if (width != null && height != null) return '$width × $height';
  final lengthText = (payload['lengthText'] ?? '').toString().trim();
  final heightText = (payload['heightText'] ?? '').toString().trim();
  if (lengthText.isNotEmpty && heightText.isNotEmpty) {
    return '$lengthText × $heightText';
  }
  return '—';
}

List<String> fabricatorWindowPayloadTags(Map<String, dynamic> payload) {
  final material =
      (payload['materialType'] ??
              payload['material'] ??
              payload['materialLabel'])
          ?.toString()
          .trim();
  final tags = <String>[];
  if (material != null && material.isNotEmpty) tags.add(material);
  final pillar = (payload['pillarOption'] ?? '').toString().trim();
  if (pillar.isNotEmpty) tags.add(pillar);
  if (payload['automaticGate'] == true) tags.add('Automatic Gate');
  final room = (payload['ceilingRoomId'] ?? '').toString().trim();
  if (room.isNotEmpty) tags.add(room.replaceAll('_', ' '));
  return tags;
}

int fabricatorProjectCustomerBudget(Map<String, dynamic> data) {
  final raw = data['estimatePayload'];
  if (raw is Map) {
    final payload = Map<String, dynamic>.from(raw);
    final budgetPkr = payload['budgetPkr'];
    if (budgetPkr is int) return budgetPkr;
    if (budgetPkr is num) return budgetPkr.round();
    final totalBudget = payload['totalBudget'];
    if (totalBudget is int) return totalBudget;
    if (totalBudget is num) return totalBudget.round();
    final windowEstimates = payload['windowEstimates'];
    if (windowEstimates is List) {
      double sum = 0;
      for (final row in windowEstimates) {
        if (row is Map && row['total'] is num) {
          sum += (row['total'] as num).toDouble();
        }
      }
      if (sum > 0) return sum.round();
    }
  }
  return bidProjectsInt(data['estimatedAmountByApp']);
}

String fabricatorBidStatusFromProject({
  required Map<String, dynamic> project,
  required String responseDocId,
  required Map<String, dynamic> response,
}) {
  final accepted = (project['acceptedResponseId'] ?? '').toString().trim();
  final homeownerDecision = (response['homeownerDecision'] ?? '')
      .toString()
      .trim()
      .toLowerCase();
  if (accepted.isNotEmpty && accepted == responseDocId) {
    return 'Accepted';
  }
  if (homeownerDecision == 'rejected') {
    return 'Rejected';
  }
  if (accepted.isNotEmpty && accepted != responseDocId) {
    return 'Rejected';
  }
  return 'Pending';
}

class FirestoreFabricatorBidProjectsRepository
    implements FabricatorBidProjectsRepositoryContract {
  FirestoreFabricatorBidProjectsRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _functions = functions ?? FirebaseFunctions.instance {
    FabricatorOperationOutbox.instance.registerHandler(
      'bid_submission',
      _executePendingBid,
    );
  }

  @Deprecated(
    'Use dependency injection instead of the static repository instance.',
  )
  static final FirestoreFabricatorBidProjectsRepository instance =
      FirestoreFabricatorBidProjectsRepository();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseFunctions _functions;

  static final NumberFormat _pkrFormat = NumberFormat('#,##0', 'en_PK');

  String _formatPkr(int value) => 'PKR ${_pkrFormat.format(value)}';

  String _traceId(String operation) {
    return FabricatorLogger.traceId('bid_projects.$operation');
  }

  void _logFirestoreEvent(
    String eventName,
    Map<String, Object?> fields, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final payload = <String, Object?>{
      ...fields,
      if (error != null) 'error': error.toString(),
      if (stackTrace != null) 'stackTrace': stackTrace.toString(),
    };
    if (eventName.endsWith('_error')) {
      FabricatorLogger.error(eventName, payload);
      return;
    }
    FabricatorLogger.info(eventName, payload);
  }

  Map<String, Object?> _firestoreLogFields({
    required String traceId,
    required String operation,
    required String collection,
    String documentPath = '',
    String queryShape = '',
    List<String> filters = const [],
    List<String> orderBy = const [],
    int? limit,
    String uid = '',
    String city = '',
    String route = '',
    int? durationMs,
    int? resultCount,
    int? rawCount,
    String outcome = '',
  }) {
    return {
      'feature': 'bid_projects',
      'operation': operation,
      'collection': collection,
      'documentPath': documentPath,
      'queryShape': queryShape,
      'filters': filters,
      'orderBy': orderBy,
      'limit': limit,
      'uid': uid,
      'city': city,
      'route': route,
      'traceId': traceId,
      'durationMs': ?durationMs,
      'resultCount': ?resultCount,
      'rawCount': ?rawCount,
      if (outcome.isNotEmpty) 'outcome': outcome,
    };
  }

  String _postedAgo(DateTime? createdAt) {
    if (createdAt == null) return '';
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat.yMMMd().format(createdAt);
  }

  String _daysLeftText(dynamic expiresAt) {
    final date = _dateTimeFromBackend(expiresAt);
    if (date == null) return 'Open';
    final days = date.difference(DateTime.now()).inDays;
    if (days < 0) return 'Expired';
    if (days == 0) return 'Last day';
    return '$days days left';
  }

  String _windowsLine(String scope, Map<String, dynamic> payload) {
    return fabricatorWindowsLine(scope, payload);
  }

  String _sizeLine(Map<String, dynamic> payload) {
    return fabricatorWindowSizeLine(payload);
  }

  List<String> _extraTags(Map<String, dynamic> payload) {
    return fabricatorWindowPayloadTags(payload);
  }

  BidProjectListingRecord _mapListingRecord({
    required String projectId,
    required String vendorId,
    required Map<String, dynamic> projectData,
  }) {
    final scope = (projectData['scope'] ?? '').toString().trim();
    final payload = Map<String, dynamic>.from(
      (projectData['estimatePayload'] as Map?)?.cast<String, dynamic>() ??
          const {},
    );
    final title =
        ((projectData['projectTitle'] ?? '').toString().trim()).isNotEmpty
        ? (projectData['projectTitle'] ?? '').toString().trim()
        : (scope.isNotEmpty ? scope : 'Marketplace project');
    final budget = fabricatorProjectCustomerBudget(projectData);

    return BidProjectListingRecord(
      projectId: projectId,
      vendorId: vendorId,
      title: title,
      customerName: (projectData['homeownerName'] ?? 'Customer')
          .toString()
          .trim(),
      daysLeftText: _daysLeftText(projectData['expiresAt']),
      windowsText: _windowsLine(scope, payload),
      sizeText: _sizeLine(payload),
      tags: <String>[if (scope.isNotEmpty) scope, ..._extraTags(payload)],
      budgetText: budget > 0 ? _formatPkr(budget) : 'PKR —',
      customerBudgetPkr: budget,
      postedAgoText: _postedAgo(_dateTimeFromBackend(projectData['createdAt'])),
    );
  }

  Future<Map<String, dynamic>> _userDoc(String uid) async {
    final snap = await _firestore.collection('users').doc(uid).get();
    return snap.data() ?? const <String, dynamic>{};
  }

  Map<String, dynamic> _projectDataFromCallableListing(
    Map<String, dynamic> raw,
  ) {
    final createdAtMillis = bidProjectsInt(raw['createdAtMillis']);
    final expiresAtMillis = bidProjectsInt(raw['expiresAtMillis']);
    return <String, dynamic>{
      'source': (raw['source'] ?? '').toString().trim(),
      'homeownerId': (raw['homeownerId'] ?? '').toString().trim(),
      'homeownerName': (raw['homeownerName'] ?? 'Customer').toString().trim(),
      'projectTitle': (raw['projectTitle'] ?? '').toString().trim(),
      'scope': (raw['scope'] ?? '').toString().trim(),
      'estimatePayload': Map<String, dynamic>.from(
        (raw['estimatePayload'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{},
      ),
      'estimatedAmountByApp': bidProjectsInt(raw['estimatedAmountByApp']),
      if (createdAtMillis > 0)
        'createdAt': DateTime.fromMillisecondsSinceEpoch(createdAtMillis),
      if (expiresAtMillis > 0)
        'expiresAt': DateTime.fromMillisecondsSinceEpoch(expiresAtMillis),
    };
  }

  Future<List<FabricatorBidProjectListing>> _loadOpenBidListingsViaCallable({
    required String uid,
    required String traceId,
    required Stopwatch stopwatch,
  }) async {
    FabricatorLogger.httpRequestStart(
      feature: 'bid_projects',
      route: '/projects',
      endpoint: 'listFabricatorOpenBidProjects',
      uid: uid,
      traceId: traceId,
      fields: const <String, Object?>{'operation': 'watch_open_bid_listings'},
    );
    try {
      final callable = _functions.httpsCallable(
        'listFabricatorOpenBidProjects',
      );
      final response = await callable.call<Map<String, dynamic>>(
        const <String, dynamic>{},
      );
      final payload = Map<String, dynamic>.from(response.data);
      final listingsData =
          (payload['listings'] as List?)
              ?.map(
                (entry) => Map<String, dynamic>.from(
                  (entry as Map).cast<String, dynamic>(),
                ),
              )
              .toList(growable: false) ??
          const <Map<String, dynamic>>[];
      final listings = listingsData
          .map((entry) {
            final projectId = (entry['projectId'] ?? '').toString().trim();
            if (projectId.isEmpty) {
              return null;
            }
            return _mapListingRecord(
              projectId: projectId,
              vendorId: uid,
              projectData: _projectDataFromCallableListing(entry),
            ).toDomain();
          })
          .whereType<FabricatorBidProjectListing>()
          .toList(growable: false);
      FabricatorLogger.httpResponseSuccess(
        feature: 'bid_projects',
        route: '/projects',
        endpoint: 'listFabricatorOpenBidProjects',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        fields: <String, Object?>{
          'operation': 'watch_open_bid_listings',
          'resultCount': listings.length,
          'city': (payload['cityNormalized'] ?? '').toString().trim(),
          'querySource': 'callable_marketplace_feed',
        },
      );
      return listings;
    } catch (error, stackTrace) {
      FabricatorLogger.httpResponseError(
        feature: 'bid_projects',
        route: '/projects',
        endpoint: 'listFabricatorOpenBidProjects',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        error: error,
        fields: const <String, Object?>{
          'operation': 'watch_open_bid_listings',
          'querySource': 'callable_marketplace_feed',
        },
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<List<FabricatorSubmittedBidProject>>
  _loadSubmittedBidProjectsViaCallable({
    required String uid,
    required String traceId,
    required Stopwatch stopwatch,
  }) async {
    FabricatorLogger.httpRequestStart(
      feature: 'bid_projects',
      route: '/projects',
      endpoint: 'listFabricatorSubmittedBidProjects',
      uid: uid,
      traceId: traceId,
      fields: const <String, Object?>{'operation': 'watch_my_submitted_bids'},
    );
    try {
      final callable = _functions.httpsCallable(
        'listFabricatorSubmittedBidProjects',
      );
      final response = await callable.call<Map<String, dynamic>>(
        const <String, dynamic>{},
      );
      final payload = Map<String, dynamic>.from(response.data);
      final projectsData =
          (payload['projects'] as List?)
              ?.map(
                (entry) => Map<String, dynamic>.from(
                  (entry as Map).cast<String, dynamic>(),
                ),
              )
              .toList(growable: false) ??
          const <Map<String, dynamic>>[];
      final cards = projectsData
          .map((entry) {
            final projectData = _projectDataFromCallableListing(entry);
            final scope = (entry['scope'] ?? '').toString().trim();
            final payloadData = Map<String, dynamic>.from(
              (entry['estimatePayload'] as Map?)?.cast<String, dynamic>() ??
                  const <String, dynamic>{},
            );
            final title =
                ((entry['projectTitle'] ?? '').toString().trim()).isNotEmpty
                ? (entry['projectTitle'] ?? '').toString().trim()
                : (scope.isNotEmpty ? scope : 'Project');
            final budget = fabricatorProjectCustomerBudget(projectData);
            final quotation = bidProjectsInt(entry['quotationAmount']);
            return FabricatorSubmittedBidProject(
              bidProjectId: (entry['projectId'] ?? '').toString().trim(),
              title: title,
              status: (entry['status'] ?? 'Pending').toString().trim(),
              location:
                  ((entry['homeownerName'] ?? '').toString().trim()).isEmpty
                  ? 'Customer'
                  : (entry['homeownerName'] ?? '').toString().trim(),
              customerName:
                  ((entry['homeownerName'] ?? '').toString().trim()).isEmpty
                  ? 'Customer'
                  : (entry['homeownerName'] ?? '').toString().trim(),
              windowsText: _windowsLine(scope, payloadData),
              sizeText: _sizeLine(payloadData),
              tags: <String>[
                if (scope.isNotEmpty) scope,
                ..._extraTags(payloadData),
              ],
              budgetText: budget > 0 ? _formatPkr(budget) : 'PKR —',
              estimatesText: quotation > 0
                  ? 'Your quote: ${_formatPkr(quotation)}'
                  : 'Bid submitted',
              dateText: _postedAgo(
                _dateTimeFromBackend(projectData['createdAt']),
              ),
              postedAgoText: (entry['responseCreatedAtMillis'] is num)
                  ? _postedAgo(
                      DateTime.fromMillisecondsSinceEpoch(
                        (entry['responseCreatedAtMillis'] as num).round(),
                      ),
                    )
                  : '',
              customerBudgetPkr: budget,
              submittedAt: (entry['responseCreatedAtMillis'] is num)
                  ? DateTime.fromMillisecondsSinceEpoch(
                      (entry['responseCreatedAtMillis'] as num).round(),
                    )
                  : null,
            );
          })
          .where((card) => card.bidProjectId.isNotEmpty)
          .toList(growable: false);
      FabricatorLogger.httpResponseSuccess(
        feature: 'bid_projects',
        route: '/projects',
        endpoint: 'listFabricatorSubmittedBidProjects',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        fields: <String, Object?>{
          'operation': 'watch_my_submitted_bids',
          'resultCount': cards.length,
          'rawCount': bidProjectsInt(payload['rawCount']),
          'querySource': 'callable_submitted_bid_projects',
        },
      );
      return cards;
    } catch (error, stackTrace) {
      FabricatorLogger.httpResponseError(
        feature: 'bid_projects',
        route: '/projects',
        endpoint: 'listFabricatorSubmittedBidProjects',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        error: error,
        fields: const <String, Object?>{
          'operation': 'watch_my_submitted_bids',
          'querySource': 'callable_submitted_bid_projects',
        },
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  FabricatorBidProjectResponse? _responseFromCallableMap(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final data = Map<String, dynamic>.from(raw.cast<String, dynamic>());
    return FabricatorBidProjectResponse(
      responseDocId: (data['responseDocId'] ?? '').toString().trim(),
      vendorId: (data['vendorId'] ?? '').toString().trim(),
      vendorName: (data['vendorName'] ?? 'Fabricator').toString().trim(),
      companyName: (data['companyName'] ?? '—').toString().trim(),
      quotationAmount: bidProjectsInt(data['quotationAmount']),
      customerBudget: bidProjectsInt(data['customerBudget']),
      differenceValue: bidProjectsInt(data['differenceValue']),
      differencePercent: (data['differencePercent'] is num)
          ? (data['differencePercent'] as num).toDouble()
          : 0,
      proposalText: (data['proposalText'] ?? '').toString().trim(),
      status: (data['status'] ?? 'Submitted').toString().trim(),
      createdAt: _dateTimeFromBackend(
        (data['createdAtMillis'] is num)
            ? DateTime.fromMillisecondsSinceEpoch(
                (data['createdAtMillis'] as num).round(),
              )
            : null,
      ),
      updatedAt: _dateTimeFromBackend(
        (data['updatedAtMillis'] is num)
            ? DateTime.fromMillisecondsSinceEpoch(
                (data['updatedAtMillis'] as num).round(),
              )
            : null,
      ),
      homeownerDecision: (data['homeownerDecision'] ?? '').toString().trim(),
    );
  }

  Future<FabricatorBidProjectContext> _loadBidProjectContextViaCallable({
    required String projectId,
    required String uid,
    required String traceId,
    required Stopwatch stopwatch,
  }) async {
    FabricatorLogger.httpRequestStart(
      feature: 'bid_projects',
      route: '/projects/bids/submit',
      endpoint: 'getFabricatorBidProjectContext',
      uid: uid,
      traceId: traceId,
      fields: <String, Object?>{
        'operation': 'load_project_context',
        'projectId': projectId,
      },
    );
    try {
      final callable = _functions.httpsCallable(
        'getFabricatorBidProjectContext',
      );
      final response = await callable.call<Map<String, dynamic>>(
        <String, dynamic>{'projectId': projectId},
      );
      final data = Map<String, dynamic>.from(response.data);
      final projectData = Map<String, dynamic>.from(
        (data['projectData'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{},
      );
      final context = FabricatorBidProjectContext(
        projectId: (data['projectId'] ?? projectId).toString().trim(),
        projectTitle: (data['projectTitle'] ?? 'Project').toString().trim(),
        customerName: (data['customerName'] ?? '—').toString().trim(),
        windowsText: (data['windowsText'] ?? '').toString().trim(),
        sizeText: (data['sizeText'] ?? '—').toString().trim(),
        quantityText: (data['quantityText'] ?? '—').toString().trim(),
        frameSpec: (data['frameSpec'] ?? '—').toString().trim(),
        openableSpec: (data['openableSpec'] ?? '—').toString().trim(),
        materialSpec: (data['materialSpec'] ?? '—').toString().trim(),
        customerBudgetPkr: bidProjectsInt(data['customerBudgetPkr']),
        projectData: projectData,
        existingResponse: _responseFromCallableMap(data['existingResponse']),
      );
      FabricatorLogger.httpResponseSuccess(
        feature: 'bid_projects',
        route: '/projects/bids/submit',
        endpoint: 'getFabricatorBidProjectContext',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        fields: <String, Object?>{
          'operation': 'load_project_context',
          'projectId': projectId,
          'hasExistingResponse': context.hasExistingResponse,
          'querySource': 'callable_bid_project_context',
        },
      );
      return context;
    } catch (error, stackTrace) {
      FabricatorLogger.httpResponseError(
        feature: 'bid_projects',
        route: '/projects/bids/submit',
        endpoint: 'getFabricatorBidProjectContext',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        error: error,
        fields: <String, Object?>{
          'operation': 'load_project_context',
          'projectId': projectId,
          'querySource': 'callable_bid_project_context',
        },
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> _submitBidViaCallable({
    required String projectId,
    required int customerBudget,
    required int quotationAmount,
    required String proposalText,
    required String uid,
    required String traceId,
    required Stopwatch stopwatch,
    required String clientOperationId,
  }) async {
    FabricatorLogger.httpRequestStart(
      feature: 'bid_projects',
      route: '/projects/bids/submit',
      endpoint: 'submitFabricatorBid',
      uid: uid,
      traceId: traceId,
      fields: <String, Object?>{
        'operation': 'submit_bid',
        'projectId': projectId,
        'customerBudget': customerBudget,
        'quotationAmount': quotationAmount,
      },
    );
    try {
      final callable = _functions.httpsCallable('submitFabricatorBid');
      await callable.call<Map<String, dynamic>>(<String, dynamic>{
        'projectId': projectId,
        'customerBudget': customerBudget,
        'quotationAmount': quotationAmount,
        'proposalText': proposalText.trim(),
        'clientOperationId': clientOperationId,
      });
      FabricatorLogger.httpResponseSuccess(
        feature: 'bid_projects',
        route: '/projects/bids/submit',
        endpoint: 'submitFabricatorBid',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        fields: <String, Object?>{
          'operation': 'submit_bid',
          'projectId': projectId,
          'querySource': 'callable_bid_submit',
        },
      );
    } catch (error, stackTrace) {
      FabricatorLogger.httpResponseError(
        feature: 'bid_projects',
        route: '/projects/bids/submit',
        endpoint: 'submitFabricatorBid',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        error: error,
        fields: <String, Object?>{
          'operation': 'submit_bid',
          'projectId': projectId,
          'querySource': 'callable_bid_submit',
        },
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  List<BidChatMessage> _bidChatMessagesFromCallablePayload(Object? raw) {
    final rows =
        (raw as List?)
            ?.map(
              (entry) => Map<String, dynamic>.from(
                (entry as Map).cast<String, dynamic>(),
              ),
            )
            .toList(growable: false) ??
        const <Map<String, dynamic>>[];
    return rows
        .map(
          (data) => BidChatMessage(
            id: (data['id'] ?? '').toString().trim(),
            senderId: (data['senderId'] ?? '').toString().trim(),
            text: (data['text'] ?? '').toString(),
            messageType: (data['messageType'] ?? 'text').toString().trim(),
            imageBase64: (data['imageBase64'] ?? '').toString().trim(),
            createdAt: (data['createdAtMillis'] is num)
                ? DateTime.fromMillisecondsSinceEpoch(
                    (data['createdAtMillis'] as num).round(),
                  )
                : null,
          ),
        )
        .toList(growable: false);
  }

  Future<List<BidChatMessage>> _loadBidChatMessagesViaCallable({
    required String bidProjectId,
    required String vendorId,
    required String uid,
    required String traceId,
    required Stopwatch stopwatch,
  }) async {
    FabricatorLogger.httpRequestStart(
      feature: 'bid_projects',
      route: '/projects/bids/chat',
      endpoint: 'getFabricatorBidChatMessages',
      uid: uid,
      traceId: traceId,
      fields: <String, Object?>{
        'operation': 'watch_bid_chat_messages',
        'projectId': bidProjectId,
        'vendorId': vendorId,
      },
    );
    try {
      final callable = _functions.httpsCallable('getFabricatorBidChatMessages');
      final response = await callable.call<Map<String, dynamic>>(
        <String, dynamic>{'projectId': bidProjectId, 'vendorId': vendorId},
      );
      final payload = Map<String, dynamic>.from(response.data);
      final messages = _bidChatMessagesFromCallablePayload(payload['messages']);
      FabricatorLogger.httpResponseSuccess(
        feature: 'bid_projects',
        route: '/projects/bids/chat',
        endpoint: 'getFabricatorBidChatMessages',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        fields: <String, Object?>{
          'operation': 'watch_bid_chat_messages',
          'projectId': bidProjectId,
          'vendorId': vendorId,
          'resultCount': messages.length,
          'querySource': 'callable_bid_chat_messages',
        },
      );
      return messages;
    } catch (error, stackTrace) {
      FabricatorLogger.httpResponseError(
        feature: 'bid_projects',
        route: '/projects/bids/chat',
        endpoint: 'getFabricatorBidChatMessages',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        error: error,
        fields: <String, Object?>{
          'operation': 'watch_bid_chat_messages',
          'projectId': bidProjectId,
          'vendorId': vendorId,
          'querySource': 'callable_bid_chat_messages',
        },
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> _sendBidChatMessageViaCallable({
    required String bidProjectId,
    required String vendorId,
    required String text,
    required String messageType,
    required String imageBase64,
    required String imageMime,
    required String uid,
    required String traceId,
    required Stopwatch stopwatch,
  }) async {
    FabricatorLogger.httpRequestStart(
      feature: 'bid_projects',
      route: '/projects/bids/chat',
      endpoint: 'sendFabricatorBidChatMessage',
      uid: uid,
      traceId: traceId,
      fields: <String, Object?>{
        'operation': 'send_bid_chat_message',
        'projectId': bidProjectId,
        'vendorId': vendorId,
        'outcome': imageBase64.trim().isNotEmpty ? 'image_message' : 'text',
      },
    );
    try {
      final callable = _functions.httpsCallable('sendFabricatorBidChatMessage');
      await MessageOperationStore.instance.send(
        identity: [
          uid,
          bidProjectId,
          vendorId,
          text,
          messageType,
          imageBase64,
          imageMime,
        ],
        submit: (operationId) async {
          if (_auth.currentUser?.uid != uid) {
            throw StateError('Account changed. Try again.');
          }
          await callable.call<Map<String, dynamic>>(<String, dynamic>{
            'clientOperationId': operationId,
            'projectId': bidProjectId,
            'vendorId': vendorId,
            'text': text,
            'messageType': messageType,
            'imageBase64': imageBase64,
            'imageMime': imageMime,
          });
        },
      );
      FabricatorLogger.httpResponseSuccess(
        feature: 'bid_projects',
        route: '/projects/bids/chat',
        endpoint: 'sendFabricatorBidChatMessage',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        fields: <String, Object?>{
          'operation': 'send_bid_chat_message',
          'projectId': bidProjectId,
          'vendorId': vendorId,
          'querySource': 'callable_bid_chat_send',
        },
      );
    } catch (error, stackTrace) {
      FabricatorLogger.httpResponseError(
        feature: 'bid_projects',
        route: '/projects/bids/chat',
        endpoint: 'sendFabricatorBidChatMessage',
        uid: uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        error: error,
        fields: <String, Object?>{
          'operation': 'send_bid_chat_message',
          'projectId': bidProjectId,
          'vendorId': vendorId,
          'querySource': 'callable_bid_chat_send',
        },
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Stream<List<FabricatorBidProjectListing>> watchOpenBidListings() {
    return watchAccountPolling(
      accounts: _auth.authStateChanges().map((user) => user?.uid),
      empty: const <FabricatorBidProjectListing>[],
      fetch: (uid) => _loadOpenBidListingsViaCallable(
        uid: uid,
        traceId: _traceId('watch_open_bid_listings'),
        stopwatch: Stopwatch()..start(),
      ).timeout(const Duration(seconds: 30)),
    );
  }

  @override
  Future<FabricatorBidProjectContext> loadBidProjectContext(
    String projectId,
  ) async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      throw StateError('Please sign in first.');
    }
    final traceId = _traceId('load_project_context');
    final stopwatch = Stopwatch()..start();
    return _loadBidProjectContextViaCallable(
      projectId: projectId,
      uid: uid,
      traceId: traceId,
      stopwatch: stopwatch,
    );
  }

  @override
  Future<void> submitBid({
    required String projectId,
    required int customerBudget,
    required int quotationAmount,
    required String proposalText,
  }) async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      throw StateError('Please sign in first.');
    }
    if (quotationAmount <= 0) {
      throw StateError('Please enter a valid quoted price.');
    }
    if (proposalText.trim().isEmpty) {
      throw StateError('Proposal description is required.');
    }
    final outbox = FabricatorOperationOutbox.instance;
    final operationId = outbox.newOperationId('bid', uid);
    final pending = PendingFabricatorOperation(
      id: operationId,
      type: 'bid_submission',
      payload: <String, dynamic>{
        'uid': uid,
        'projectId': projectId,
        'customerBudget': customerBudget,
        'quotationAmount': quotationAmount,
        'proposalText': proposalText.trim(),
      },
      stagedAssetPaths: const [],
      attempts: 0,
      nextRetryAt: DateTime.now(),
      state: PendingFabricatorOperationState.pending,
    );
    await outbox.enqueue(pending);
    await outbox.runNow(pending);
  }

  Future<void> _executePendingBid(PendingFabricatorOperation operation) async {
    final payload = operation.payload;
    final uid = (payload['uid'] ?? '').toString();
    if (uid.isEmpty || uid != (_auth.currentUser?.uid ?? '')) {
      throw StateError('Bid operation account is unavailable.');
    }
    await _submitBidViaCallable(
      projectId: (payload['projectId'] ?? '').toString(),
      customerBudget: (payload['customerBudget'] as num?)?.toInt() ?? 0,
      quotationAmount: (payload['quotationAmount'] as num?)?.toInt() ?? 0,
      proposalText: (payload['proposalText'] ?? '').toString(),
      uid: uid,
      traceId: _traceId('submit_bid_retry'),
      stopwatch: Stopwatch()..start(),
      clientOperationId: operation.id,
    );
  }

  @override
  Stream<List<FabricatorSubmittedBidProject>> watchMySubmittedBids() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) {
        return Stream.value(const <FabricatorSubmittedBidProject>[]);
      }
      return (() async* {
        while (true) {
          final traceId = _traceId('watch_my_submitted_bids');
          final stopwatch = Stopwatch()..start();
          yield await _loadSubmittedBidProjectsViaCallable(
            uid: user.uid,
            traceId: traceId,
            stopwatch: stopwatch,
          );
          await Future<void>.delayed(const Duration(seconds: 4));
        }
      })();
    });
  }

  @override
  Stream<List<FabricatorBidThreadSummary>> watchBidThreads() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) {
        return Stream.value(const <FabricatorBidThreadSummary>[]);
      }
      final traceId = _traceId('watch_bid_threads');
      final stopwatch = Stopwatch()..start();
      const operation = 'watch_bid_threads';
      final filters = <String>['submittedBid.vendorId == ${user.uid}'];
      _logFirestoreEvent(
        'firestore_query_start',
        _firestoreLogFields(
          traceId: traceId,
          operation: operation,
          collection:
              'bid_projects/{projectId}/vendor_chats/{vendorId}/messages',
          queryShape: 'submitted_bid_projects + latest_vendor_chat_message',
          filters: filters,
          uid: user.uid,
        ),
      );
      late final StreamController<List<FabricatorBidThreadSummary>> controller;
      StreamSubscription<List<FabricatorSubmittedBidProject>>? submittedSub;
      final messageSubs =
          <String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>{};
      final submittedByProject = <String, FabricatorSubmittedBidProject>{};
      final threadByProject = <String, FabricatorBidThreadSummary>{};

      FabricatorBidThreadSummary buildFallbackThread(
        FabricatorSubmittedBidProject project,
      ) {
        return FabricatorBidThreadSummary(
          bidProjectId: project.bidProjectId,
          vendorId: user.uid,
          homeownerId: '',
          projectTitle: project.title.trim().isEmpty
              ? 'Project'
              : project.title,
          peerTitle: project.customerName.trim().isEmpty
              ? 'Customer'
              : project.customerName.trim(),
          preview: 'Tap to open conversation',
          lastMessageType: 'text',
          lastMessageAt: project.submittedAt,
          lastSenderId: '',
        );
      }

      String previewForMessage(Map<String, dynamic> data) {
        final messageType = (data['messageType'] ?? 'text').toString().trim();
        if (messageType == 'image') {
          return 'Photo';
        }
        final preview = (data['text'] ?? '').toString().trim();
        return preview.isEmpty ? 'Tap to open conversation' : preview;
      }

      FabricatorBidThreadSummary buildThreadFromLatestMessage(
        FabricatorSubmittedBidProject project,
        Map<String, dynamic> data,
      ) {
        return FabricatorBidThreadSummary(
          bidProjectId: project.bidProjectId,
          vendorId: user.uid,
          homeownerId: '',
          projectTitle: project.title.trim().isEmpty
              ? 'Project'
              : project.title,
          peerTitle: project.customerName.trim().isEmpty
              ? 'Customer'
              : project.customerName.trim(),
          preview: previewForMessage(data),
          lastMessageType: (data['messageType'] ?? 'text').toString().trim(),
          lastMessageAt: _dateTimeFromBackend(data['createdAt']),
          lastSenderId: (data['senderId'] ?? '').toString().trim(),
        );
      }

      void emitThreads() {
        final threads = threadByProject.values.toList()
          ..sort((a, b) {
            final aTime =
                a.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime =
                b.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
        _logFirestoreEvent(
          threads.isEmpty ? 'firestore_query_empty' : 'firestore_query_success',
          _firestoreLogFields(
            traceId: traceId,
            operation: operation,
            collection:
                'bid_projects/{projectId}/vendor_chats/{vendorId}/messages',
            queryShape: 'submitted_bid_projects + latest_vendor_chat_message',
            filters: filters,
            uid: user.uid,
            durationMs: stopwatch.elapsedMilliseconds,
            resultCount: threads.length,
            rawCount: submittedByProject.length,
          ),
        );
        controller.add(threads);
      }

      void listenProjectMessages(FabricatorSubmittedBidProject project) {
        if (project.bidProjectId.trim().isEmpty ||
            messageSubs.containsKey(project.bidProjectId)) {
          return;
        }
        final stream = _firestore
            .collection('bid_projects')
            .doc(project.bidProjectId)
            .collection('vendor_chats')
            .doc(user.uid)
            .collection('messages')
            .orderBy('createdAt', descending: true)
            .limit(1)
            .snapshots();
        messageSubs[project.bidProjectId] = stream.listen(
          (snapshot) {
            if (snapshot.docs.isEmpty) {
              threadByProject[project.bidProjectId] = buildFallbackThread(
                submittedByProject[project.bidProjectId] ?? project,
              );
            } else {
              final latestProject =
                  submittedByProject[project.bidProjectId] ?? project;
              threadByProject[project.bidProjectId] =
                  buildThreadFromLatestMessage(
                    latestProject,
                    snapshot.docs.first.data(),
                  );
            }
            emitThreads();
          },
          onError: (Object error, StackTrace stackTrace) {
            _logFirestoreEvent(
              'firestore_query_error',
              _firestoreLogFields(
                traceId: traceId,
                operation: '$operation.latest_message',
                collection:
                    'bid_projects/${project.bidProjectId}/vendor_chats/${user.uid}/messages',
                documentPath:
                    'bid_projects/${project.bidProjectId}/vendor_chats/${user.uid}/messages',
                queryShape: 'orderBy(createdAt desc).limit(1).snapshots',
                uid: user.uid,
                durationMs: stopwatch.elapsedMilliseconds,
              ),
              error: error,
              stackTrace: stackTrace,
            );
            controller.addError(error, stackTrace);
          },
        );
      }

      controller = StreamController<List<FabricatorBidThreadSummary>>.broadcast(
        onCancel: () async {
          await submittedSub?.cancel();
          for (final sub in messageSubs.values) {
            await sub.cancel();
          }
        },
      );

      submittedSub = watchMySubmittedBids().listen(
        (projects) {
          final activeIds = <String>{};
          for (final project in projects) {
            if (project.bidProjectId.trim().isEmpty) {
              continue;
            }
            activeIds.add(project.bidProjectId);
            submittedByProject[project.bidProjectId] = project;
            threadByProject[project.bidProjectId] =
                threadByProject[project.bidProjectId] ??
                buildFallbackThread(project);
            listenProjectMessages(project);
          }
          for (final projectId in messageSubs.keys.toList()) {
            if (activeIds.contains(projectId)) {
              continue;
            }
            messageSubs.remove(projectId)?.cancel();
            submittedByProject.remove(projectId);
            threadByProject.remove(projectId);
          }
          emitThreads();
        },
        onError: (Object error, StackTrace stackTrace) {
          _logFirestoreEvent(
            'firestore_query_error',
            _firestoreLogFields(
              traceId: traceId,
              operation: '$operation.submitted_bids',
              collection: 'bid_projects',
              queryShape: 'watchMySubmittedBids',
              filters: filters,
              uid: user.uid,
              durationMs: stopwatch.elapsedMilliseconds,
            ),
            error: error,
            stackTrace: stackTrace,
          );
          controller.addError(error, stackTrace);
        },
      );

      return controller.stream;
    });
  }

  @override
  Future<FabricatorBidChatAccess> loadBidChatAccess({
    required String bidProjectId,
    required String vendorId,
    required String peerTitle,
  }) async {
    final uid = _auth.currentUser?.uid ?? '';
    final normalizedVendorId = vendorId.trim();
    final normalizedProjectId = bidProjectId.trim();

    if (uid.isEmpty ||
        normalizedProjectId.isEmpty ||
        normalizedVendorId.isEmpty ||
        normalizedVendorId != uid) {
      return resolveBidChatAccess(
        currentUserId: uid,
        bidProjectId: bidProjectId,
        vendorId: vendorId,
        peerTitle: peerTitle,
      );
    }

    final results = await Future.wait<Object?>([
      _userDoc(uid),
      _firestore.collection('bid_projects').doc(normalizedProjectId).get(),
    ]);
    final userData = results[0] as Map<String, dynamic>?;
    final projectSnapshot =
        results[1] as DocumentSnapshot<Map<String, dynamic>>;
    final homeownerId = (projectSnapshot.data()?['homeownerId'] ?? '')
        .toString()
        .trim();
    return resolveBidChatAccess(
      currentUserId: uid,
      bidProjectId: bidProjectId,
      vendorId: vendorId,
      peerTitle: peerTitle,
      userData: userData,
      homeownerId: homeownerId,
    );
  }

  @override
  Future<void> reportBidConversation({
    required String bidProjectId,
    required String homeownerId,
    required String reason,
  }) async {
    final uid = _auth.currentUser?.uid ?? '';
    final trimmedReason = reason.trim();
    if (uid.isEmpty || homeownerId.isEmpty || trimmedReason.length < 3) {
      throw StateError('Choose a reason before submitting the report.');
    }
    await _firestore.collection('content_reports').add(<String, dynamic>{
      'reporterId': uid,
      'reportedUserId': homeownerId,
      'targetType': 'bid_chat',
      'targetId': bidProjectId,
      'reason': trimmedReason,
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> blockBidHomeowner(String homeownerId) async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty || homeownerId.isEmpty || uid == homeownerId) {
      throw StateError('This user cannot be blocked.');
    }
    await _firestore
        .collection('user_blocks')
        .doc('${uid}_$homeownerId')
        .set(<String, dynamic>{
          'blockerId': uid,
          'blockedId': homeownerId,
          'source': 'bid_chat',
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  @override
  Stream<List<BidChatMessage>> watchBidChatMessages({
    required String bidProjectId,
    required String vendorId,
  }) {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      return Stream.value(const <BidChatMessage>[]);
    }
    return (() async* {
      while (true) {
        final traceId = _traceId('watch_bid_chat_messages');
        final stopwatch = Stopwatch()..start();
        final messages = await _loadBidChatMessagesViaCallable(
          bidProjectId: bidProjectId,
          vendorId: vendorId,
          uid: uid,
          traceId: traceId,
          stopwatch: stopwatch,
        );
        yield messages;
        await Future<void>.delayed(const Duration(seconds: 3));
      }
    })();
  }

  @override
  Future<void> sendBidChatMessage({
    required String bidProjectId,
    required String vendorId,
    required String text,
    String messageType = 'text',
    String imageBase64 = '',
    String imageMime = '',
  }) async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      throw StateError('Sign in to chat.');
    }
    if (text.trim().isEmpty && imageBase64.trim().isEmpty) {
      throw StateError('Message is empty.');
    }
    final traceId = _traceId('send_bid_chat_message');
    final stopwatch = Stopwatch()..start();
    try {
      await _sendBidChatMessageViaCallable(
        bidProjectId: bidProjectId,
        vendorId: vendorId,
        text: text,
        messageType: messageType,
        imageBase64: imageBase64,
        imageMime: imageMime,
        uid: uid,
        traceId: traceId,
        stopwatch: stopwatch,
      );
    } catch (error) {
      rethrow;
    }
  }
}
