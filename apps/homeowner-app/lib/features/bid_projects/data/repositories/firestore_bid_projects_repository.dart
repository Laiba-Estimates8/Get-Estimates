import 'dart:async';

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/shared/widgets/summary/home_owner_summary_image_uris.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:intl/intl.dart';

String _normalizeBidProjectTitleFallback(String value) {
  final cleaned = value
      .trim()
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) return value.trim();
  return cleaned
      .split(' ')
      .map((word) {
        if (word.isEmpty) return word;
        return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
      })
      .join(' ');
}

class FirestoreHomeownerBidProjectsRepository
    implements HomeownerBidProjectsRepositoryContract {
  FirestoreHomeownerBidProjectsRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions = functions ?? FirebaseFunctions.instance;

  static final FirestoreHomeownerBidProjectsRepository instance =
      FirestoreHomeownerBidProjectsRepository();

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  static final NumberFormat _pkrFormat = NumberFormat('#,##0', 'en_PK');

  String _submittedLabel(DateTime? createdAt) {
    if (createdAt == null) return 'Submitted';
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Submitted just now';
    if (diff.inHours < 1) return 'Submitted ${diff.inMinutes} min ago';
    if (diff.inHours < 24) return 'Submitted ${diff.inHours} hr ago';
    if (diff.inDays < 14) return 'Submitted ${diff.inDays} days ago';
    return 'Submitted on ${DateFormat.yMMMd().format(createdAt)}';
  }

  String _statusPillLabel(DateTime? createdAt) {
    if (createdAt == null) return 'New';
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat.MMMd().format(createdAt);
  }

  int _estimatedAmount(Map<String, dynamic> project) {
    final payload = project['estimatePayload'];
    if (payload is Map) {
      final map = Map<String, dynamic>.from(payload);
      final budget = map['budgetPkr'];
      if (budget is int) return budget;
      if (budget is num) return budget.round();
      final totalBudget = map['totalBudget'];
      if (totalBudget is int) return totalBudget;
      if (totalBudget is num) return totalBudget.round();
    }
    return homeownerBidInt(project['estimatedAmountByApp']);
  }

  HomeownerBidResponse _mapResponse(
    String responseDocId,
    Map<String, dynamic> map,
  ) {
    final vendorId = (map['vendorId'] ?? '').toString().trim();
    final vendorName = (map['vendorName'] ?? 'Fabricator').toString().trim();
    final companyName =
        (map['companyName'] ??
                map['businessName'] ??
                map['vendorCompany'] ??
                '')
            .toString()
            .trim();
    final avatarUrl =
        (map['photoUrl'] ??
                map['photoURL'] ??
                map['profileImageUrl'] ??
                map['profileImage'] ??
                map['avatarUrl'] ??
                map['imageUrl'] ??
                '')
            .toString()
            .trim();
    final customerBudget = homeownerBidInt(map['customerBudget']);
    final quote = homeownerBidInt(map['quotationAmount']);
    final differenceValue = map['differenceValue'] is num
        ? (map['differenceValue'] as num).round()
        : quote - customerBudget;
    final differencePercent = map['differencePercent'] is num
        ? (map['differencePercent'] as num).toDouble()
        : (customerBudget == 0
              ? 0.0
              : (differenceValue / customerBudget) * 100);
    final differenceColorValue = quote <= customerBudget
        ? 0xFF00A63E
        : 0xFFC2410C;
    final createdAt = homeownerBidDateTime(map['createdAt']);
    final proposal = (map['proposalText'] ?? '').toString().trim();
    final verified =
        map['verifiedFabricator'] == true ||
        map['isVerified'] == true ||
        map['verified'] == true;
    return HomeownerBidResponse(
      responseDocId: responseDocId,
      quotationAmount: quote,
      vendorId: vendorId,
      bidderName: vendorName.isEmpty ? 'Fabricator' : vendorName,
      companyName: companyName.isEmpty ? '—' : companyName,
      avatarUrl: avatarUrl,
      customerBudget: customerBudget,
      quotedPriceLabel: 'PKR ${_pkrFormat.format(quote)}',
      customerBudgetLabel: 'PKR ${_pkrFormat.format(customerBudget)}',
      differenceValue: differenceValue,
      differencePercent: differencePercent,
      differenceText:
          '${_pkrFormat.format(differenceValue)} PKR (${differencePercent.toStringAsFixed(1)}%)',
      differenceColorValue: differenceColorValue,
      proposal: proposal.isEmpty
          ? 'No proposal description was provided.'
          : proposal,
      submittedText: _submittedLabel(createdAt),
      submittedShortText: _statusPillLabel(createdAt),
      showVerifiedBadge: verified,
      isRejected:
          (map['homeownerDecision'] ?? '').toString().trim().toLowerCase() ==
          'rejected',
      createdAt: createdAt,
      rawData: map,
    );
  }

  Future<void> _upsertVendorChatSummary({
    required String bidProjectId,
    required String vendorId,
    required String lastMessage,
    required String lastMessageType,
    required String lastSenderId,
  }) async {
    final activeUid =
        HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ?? '';
    if (activeUid.isEmpty) {
      throw StateError('Sign in to update vendor chat summary.');
    }
    final projectSnap = await _firestore
        .collection('bid_projects')
        .doc(bidProjectId)
        .get();
    final project = projectSnap.data();
    if (project == null) return;
    final homeownerId = (project['homeownerId'] ?? '').toString().trim();
    if (homeownerId.isEmpty || homeownerId != activeUid) {
      throw StateError(
        'You can only update vendor chats for your own bid project.',
      );
    }
    final projectTitle =
        (project['projectTitle'] ?? project['scope'] ?? 'Project')
            .toString()
            .trim();
    final homeownerName = (project['homeownerName'] ?? 'Customer')
        .toString()
        .trim();
    await _firestore
        .collection('bid_projects')
        .doc(bidProjectId)
        .collection('vendor_chats')
        .doc(vendorId)
        .set({
          'bidProjectId': bidProjectId,
          'homeownerId': homeownerId,
          'homeownerName': homeownerName,
          'vendorId': vendorId,
          'projectTitle': projectTitle.isEmpty
              ? 'Project'
              : _normalizeBidProjectTitleFallback(projectTitle),
          'lastMessage': lastMessage,
          'lastMessageType': lastMessageType,
          'lastMessageAt': FieldValue.serverTimestamp(),
          'lastSenderId': lastSenderId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  List<HomeownerBidChatMessage> _homeownerBidChatMessagesFromCallablePayload(
    Object? raw,
  ) {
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
          (data) => HomeownerBidChatMessage(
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

  Future<List<HomeownerBidChatMessage>> _loadBidChatMessagesViaCallable({
    required String bidProjectId,
    required String vendorId,
  }) async {
    final callable = _functions.httpsCallable('getHomeownerBidChatMessages');
    final response = await callable.call<Map<String, dynamic>>(
      <String, dynamic>{'projectId': bidProjectId, 'vendorId': vendorId},
    );
    final payload = Map<String, dynamic>.from(response.data);
    return _homeownerBidChatMessagesFromCallablePayload(payload['messages']);
  }

  Future<void> _sendBidChatMessageViaCallable({
    required String bidProjectId,
    required String vendorId,
    required String text,
    required String messageType,
    required String imageBase64,
    required String imageMime,
  }) async {
    final callable = _functions.httpsCallable('sendHomeownerBidChatMessage');
    await callable.call<Map<String, dynamic>>(<String, dynamic>{
      'projectId': bidProjectId,
      'vendorId': vendorId,
      'text': text,
      'messageType': messageType,
      'imageBase64': imageBase64,
      'imageMime': imageMime,
    });
  }

  @override
  Stream<HomeownerBidProjectView?> watchBidProjectView(String bidProjectId) {
    HomeownerLogger.debug('firestore_stream_subscribe', <String, Object?>{
      'feature': 'bid_projects',
      'route': 'homeowner_project_bids',
      'operation': 'watchBidProjectView',
      'collection': 'bid_projects',
      'documentPath': 'bid_projects/$bidProjectId',
      'bidProjectId': bidProjectId,
    });
    late final StreamController<HomeownerBidProjectView?> controller;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? projectSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? responsesSub;
    Map<String, dynamic>? latestProject;
    List<HomeownerBidResponse> latestResponses = const [];

    void emitCombined() {
      final projectData = latestProject;
      if (projectData == null) {
        HomeownerLogger.debug('firestore_query_empty', <String, Object?>{
          'feature': 'bid_projects',
          'route': 'homeowner_project_bids',
          'operation': 'watchBidProjectView',
          'collection': 'bid_projects',
          'documentPath': 'bid_projects/$bidProjectId',
          'bidProjectId': bidProjectId,
        });
        controller.add(null);
        return;
      }
      final view = HomeownerBidProjectView(
        project: HomeownerBidProject(
          projectId: bidProjectId,
          homeownerId: (projectData['homeownerId'] ?? '').toString().trim(),
          scope: (projectData['scope'] ?? '').toString().trim(),
          projectTitle: (projectData['projectTitle'] ?? '').toString().trim(),
          designId: (projectData['designId'] ?? '').toString().trim(),
          estimatedAmountPkr: _estimatedAmount(projectData),
          status: (projectData['status'] ?? 'Live').toString().trim(),
          acceptedResponseId: (projectData['acceptedResponseId'] ?? '')
              .toString()
              .trim(),
          projectData: projectData,
        ),
        responses: latestResponses,
      );
      HomeownerLogger.debug('firestore_stream_event', <String, Object?>{
        'feature': 'bid_projects',
        'route': 'homeowner_project_bids',
        'operation': 'watchBidProjectView',
        'collection': 'bid_projects',
        'documentPath': 'bid_projects/$bidProjectId',
        'bidProjectId': bidProjectId,
        'homeownerId': view.project.homeownerId,
        'responseCount': latestResponses.length,
      });
      controller.add(view);
    }

    controller = StreamController<HomeownerBidProjectView?>.broadcast(
      onListen: () {
        projectSub = _firestore
            .collection('bid_projects')
            .doc(bidProjectId)
            .snapshots()
            .listen(
              (snapshot) {
                latestProject = snapshot.data();
                emitCombined();
              },
              onError: (Object error, StackTrace stackTrace) {
                HomeownerLogger.error(
                  'firestore_stream_error',
                  <String, Object?>{
                    'feature': 'bid_projects',
                    'route': 'homeowner_project_bids',
                    'operation': 'watchBidProjectProject',
                    'collection': 'bid_projects',
                    'documentPath': 'bid_projects/$bidProjectId',
                    'bidProjectId': bidProjectId,
                    'errorType': error.runtimeType.toString(),
                  },
                  error: error,
                  stackTrace: stackTrace,
                );
                controller.addError(error, stackTrace);
              },
            );
        responsesSub = _firestore
            .collection('bid_projects')
            .doc(bidProjectId)
            .collection('responses')
            .snapshots()
            .listen(
              (snapshot) {
                latestResponses =
                    snapshot.docs
                        .map((doc) => _mapResponse(doc.id, doc.data()))
                        .toList()
                      ..sort((a, b) {
                        final aDate =
                            a.createdAt ??
                            DateTime.fromMillisecondsSinceEpoch(0);
                        final bDate =
                            b.createdAt ??
                            DateTime.fromMillisecondsSinceEpoch(0);
                        return bDate.compareTo(aDate);
                      });
                emitCombined();
              },
              onError: (Object error, StackTrace stackTrace) {
                HomeownerLogger.error(
                  'firestore_stream_error',
                  <String, Object?>{
                    'feature': 'bid_projects',
                    'route': 'homeowner_project_bids',
                    'operation': 'watchBidProjectResponses',
                    'collection': 'bid_projects',
                    'documentPath': 'bid_projects/$bidProjectId/responses',
                    'bidProjectId': bidProjectId,
                    'errorType': error.runtimeType.toString(),
                  },
                  error: error,
                  stackTrace: stackTrace,
                );
                controller.addError(error, stackTrace);
              },
            );
      },
      onCancel: () async {
        await projectSub?.cancel();
        await responsesSub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> acceptBid({
    required String bidProjectId,
    required HomeownerBidResponse response,
  }) async {
    if (response.responseDocId.isEmpty || response.vendorId.isEmpty) {
      throw StateError('This bid cannot be accepted.');
    }
    final startedAt = DateTime.now();
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    final traceId = HomeownerLogger.activeTraceId;
    HomeownerLogger.repositoryWriteStart(
      feature: 'bid_projects',
      route: 'homeowner_project_bids',
      operation: 'acceptBid',
      uid: uid,
      traceId: traceId,
      fields: <String, Object?>{
        'collection': 'bid_projects',
        'documentPath': 'bid_projects/$bidProjectId',
        'responseDocumentPath':
            'bid_projects/$bidProjectId/responses/${response.responseDocId}',
        'bidProjectId': bidProjectId,
        'responseDocId': response.responseDocId,
        'vendorId': response.vendorId,
      },
    );
    try {
      await _firestore.runTransaction((transaction) async {
        final projectRef = _firestore
            .collection('bid_projects')
            .doc(bidProjectId);
        final responseRef = projectRef
            .collection('responses')
            .doc(response.responseDocId);
        final projectSnap = await transaction.get(projectRef);
        final responseSnap = await transaction.get(responseRef);
        if (!projectSnap.exists || !responseSnap.exists) {
          throw StateError('Project or response not found.');
        }
        final projectData = projectSnap.data() ?? const <String, dynamic>{};
        final acceptedResponseId = (projectData['acceptedResponseId'] ?? '')
            .toString()
            .trim();
        final status = (projectData['status'] ?? 'Live')
            .toString()
            .trim()
            .toLowerCase();
        if (status == 'closed' || status == 'cancelled') {
          throw StateError('This project is already closed.');
        }
        if (acceptedResponseId.isNotEmpty) {
          throw StateError('A bid was already accepted for this project.');
        }
        transaction.update(projectRef, {
          'status': 'Closed',
          'acceptedResponseId': response.responseDocId,
          'acceptedAt': FieldValue.serverTimestamp(),
          'acceptedVendorId': response.vendorId,
          'acceptedVendorName': response.bidderName,
          'acceptedCompanyName': response.companyName,
          'acceptedQuotationAmount': response.quotationAmount,
          'acceptedProposalText': response.proposal,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction.set(responseRef, {
          'status': 'Accepted',
          'homeownerDecision': 'accepted',
          'homeownerDecisionAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'bid_projects',
        route: 'homeowner_project_bids',
        operation: 'acceptBid',
        uid: uid,
        traceId: traceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        fields: <String, Object?>{
          'collection': 'bid_projects',
          'documentPath': 'bid_projects/$bidProjectId',
          'responseDocumentPath':
              'bid_projects/$bidProjectId/responses/${response.responseDocId}',
          'bidProjectId': bidProjectId,
          'responseDocId': response.responseDocId,
          'vendorId': response.vendorId,
        },
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'bid_projects',
        route: 'homeowner_project_bids',
        operation: 'acceptBid',
        uid: uid,
        traceId: traceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'bid_projects',
          'documentPath': 'bid_projects/$bidProjectId',
          'responseDocumentPath':
              'bid_projects/$bidProjectId/responses/${response.responseDocId}',
          'bidProjectId': bidProjectId,
          'responseDocId': response.responseDocId,
          'vendorId': response.vendorId,
        },
      );
      rethrow;
    }
  }

  @override
  Future<void> rejectBid({
    required String bidProjectId,
    required HomeownerBidResponse response,
  }) async {
    if (response.responseDocId.isEmpty) {
      throw StateError('This bid cannot be rejected.');
    }
    final startedAt = DateTime.now();
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    final traceId = HomeownerLogger.activeTraceId;
    HomeownerLogger.repositoryWriteStart(
      feature: 'bid_projects',
      route: 'homeowner_project_bids',
      operation: 'rejectBid',
      uid: uid,
      traceId: traceId,
      fields: <String, Object?>{
        'collection': 'bid_projects',
        'documentPath': 'bid_projects/$bidProjectId',
        'responseDocumentPath':
            'bid_projects/$bidProjectId/responses/${response.responseDocId}',
        'bidProjectId': bidProjectId,
        'responseDocId': response.responseDocId,
        'vendorId': response.vendorId,
      },
    );
    try {
      await _firestore.runTransaction((transaction) async {
        final projectRef = _firestore
            .collection('bid_projects')
            .doc(bidProjectId);
        final responseRef = projectRef
            .collection('responses')
            .doc(response.responseDocId);
        final projectSnap = await transaction.get(projectRef);
        final responseSnap = await transaction.get(responseRef);
        if (!projectSnap.exists || !responseSnap.exists) {
          throw StateError('Project or response not found.');
        }
        final projectData = projectSnap.data() ?? const <String, dynamic>{};
        final acceptedResponseId = (projectData['acceptedResponseId'] ?? '')
            .toString()
            .trim();
        final status = (projectData['status'] ?? 'Live')
            .toString()
            .trim()
            .toLowerCase();
        if (acceptedResponseId.isNotEmpty ||
            status == 'closed' ||
            status == 'cancelled') {
          throw StateError('This project is already closed.');
        }
        transaction.set(responseRef, {
          'status': 'Rejected',
          'homeownerDecision': 'rejected',
          'homeownerDecisionAt': FieldValue.serverTimestamp(),
          'homeownerDecisionVendorId': response.vendorId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'bid_projects',
        route: 'homeowner_project_bids',
        operation: 'rejectBid',
        uid: uid,
        traceId: traceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        fields: <String, Object?>{
          'collection': 'bid_projects',
          'documentPath': 'bid_projects/$bidProjectId',
          'responseDocumentPath':
              'bid_projects/$bidProjectId/responses/${response.responseDocId}',
          'bidProjectId': bidProjectId,
          'responseDocId': response.responseDocId,
          'vendorId': response.vendorId,
        },
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'bid_projects',
        route: 'homeowner_project_bids',
        operation: 'rejectBid',
        uid: uid,
        traceId: traceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'bid_projects',
          'documentPath': 'bid_projects/$bidProjectId',
          'responseDocumentPath':
              'bid_projects/$bidProjectId/responses/${response.responseDocId}',
          'bidProjectId': bidProjectId,
          'responseDocId': response.responseDocId,
          'vendorId': response.vendorId,
        },
      );
      rethrow;
    }
  }

  @override
  Stream<List<HomeownerBidChatMessage>> watchBidChatMessages({
    required String bidProjectId,
    required String vendorId,
  }) {
    final uid =
        HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ?? '';
    if (uid.isEmpty) {
      return Stream.value(const <HomeownerBidChatMessage>[]);
    }
    return (() async* {
      while (true) {
        yield await _loadBidChatMessagesViaCallable(
          bidProjectId: bidProjectId,
          vendorId: vendorId,
        );
        await Future<void>.delayed(const Duration(seconds: 3));
      }
    })();
  }

  @override
  Stream<HomeownerBidChatContext?> watchBidChatContext({
    required String bidProjectId,
    required String vendorId,
  }) {
    HomeownerLogger.debug('firestore_stream_subscribe', <String, Object?>{
      'feature': 'bid_projects',
      'route': 'homeowner_bid_vendor_chat',
      'operation': 'watchBidChatContext',
      'collection': 'bid_projects',
      'documentPath': 'bid_projects/$bidProjectId',
      'bidProjectId': bidProjectId,
      'vendorId': vendorId,
    });
    late final StreamController<HomeownerBidChatContext?> controller;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? projectSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? responsesSub;
    Map<String, dynamic>? latestProject;
    Map<String, dynamic>? latestResponse;

    void emitCombined() {
      final projectData = latestProject;
      final responseData = latestResponse;
      if (projectData == null || responseData == null) {
        HomeownerLogger.debug('firestore_query_empty', <String, Object?>{
          'feature': 'bid_projects',
          'route': 'homeowner_bid_vendor_chat',
          'operation': 'watchBidChatContext',
          'collection': 'bid_projects',
          'documentPath': 'bid_projects/$bidProjectId',
          'bidProjectId': bidProjectId,
          'vendorId': vendorId,
        });
        controller.add(null);
        return;
      }
      HomeownerLogger.debug('firestore_stream_event', <String, Object?>{
        'feature': 'bid_projects',
        'route': 'homeowner_bid_vendor_chat',
        'operation': 'watchBidChatContext',
        'collection': 'bid_projects',
        'documentPath': 'bid_projects/$bidProjectId',
        'bidProjectId': bidProjectId,
        'vendorId': vendorId,
      });
      controller.add(
        HomeownerBidChatContext(
          projectData: projectData,
          responseData: responseData,
        ),
      );
    }

    controller = StreamController<HomeownerBidChatContext?>.broadcast(
      onListen: () {
        projectSub = _firestore
            .collection('bid_projects')
            .doc(bidProjectId)
            .snapshots()
            .listen(
              (snapshot) {
                latestProject = snapshot.data();
                emitCombined();
              },
              onError: (Object error, StackTrace stackTrace) {
                HomeownerLogger.error(
                  'firestore_stream_error',
                  <String, Object?>{
                    'feature': 'bid_projects',
                    'route': 'homeowner_bid_vendor_chat',
                    'operation': 'watchBidChatProject',
                    'collection': 'bid_projects',
                    'documentPath': 'bid_projects/$bidProjectId',
                    'bidProjectId': bidProjectId,
                    'vendorId': vendorId,
                    'errorType': error.runtimeType.toString(),
                  },
                  error: error,
                  stackTrace: stackTrace,
                );
                controller.addError(error, stackTrace);
              },
            );
        responsesSub = _firestore
            .collection('bid_projects')
            .doc(bidProjectId)
            .collection('responses')
            .where('vendorId', isEqualTo: vendorId)
            .snapshots()
            .listen(
              (snapshot) {
                final doc = snapshot.docs.isEmpty ? null : snapshot.docs.first;
                latestResponse = doc?.data();
                emitCombined();
              },
              onError: (Object error, StackTrace stackTrace) {
                HomeownerLogger.error(
                  'firestore_stream_error',
                  <String, Object?>{
                    'feature': 'bid_projects',
                    'route': 'homeowner_bid_vendor_chat',
                    'operation': 'watchBidChatResponse',
                    'collection': 'bid_projects',
                    'documentPath': 'bid_projects/$bidProjectId/responses',
                    'bidProjectId': bidProjectId,
                    'vendorId': vendorId,
                    'errorType': error.runtimeType.toString(),
                  },
                  error: error,
                  stackTrace: stackTrace,
                );
                controller.addError(error, stackTrace);
              },
            );
      },
      onCancel: () async {
        await projectSub?.cancel();
        await responsesSub?.cancel();
      },
    );

    return controller.stream;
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
    final uid =
        HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ?? '';
    if (uid.isEmpty) {
      throw StateError('Sign in to chat.');
    }
    if (text.trim().isEmpty && imageBase64.trim().isEmpty) {
      throw StateError('Message is empty.');
    }
    await _sendBidChatMessageViaCallable(
      bidProjectId: bidProjectId,
      vendorId: vendorId,
      text: text,
      messageType: messageType,
      imageBase64: imageBase64.trim(),
      imageMime: imageMime.trim(),
    );
    await _upsertVendorChatSummary(
      bidProjectId: bidProjectId,
      vendorId: vendorId,
      lastMessage: text.trim().isNotEmpty ? text.trim() : 'Photo',
      lastMessageType: messageType,
      lastSenderId: uid,
    );
  }

  @override
  Future<List<String>> loadSavedEstimateImageUrisForDesign({
    required String designId,
    String? homeownerId,
  }) async {
    final trimmedDesignId = designId.trim();
    if (trimmedDesignId.isEmpty) return const <String>[];

    final uid = homeownerId?.trim().isNotEmpty == true
        ? homeownerId!.trim()
        : HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    if (uid == null || uid.isEmpty) return const <String>[];

    final snapshot = await _firestore
        .collection('saved_estimates')
        .doc('${uid}_$trimmedDesignId')
        .get();
    final data = snapshot.data();
    if (data == null) return const <String>[];

    return homeOwnerCoalesceSummaryImageUris(
      previewImageAssets: data['previewImageAssets'] is List
          ? List<dynamic>.from(data['previewImageAssets'] as List)
          : null,
      single: data['previewImageAsset']?.toString(),
    );
  }
}
