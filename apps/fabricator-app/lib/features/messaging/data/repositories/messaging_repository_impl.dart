import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/messaging/data/datasources/messaging_local_datasource.dart';
import 'package:app/features/messaging/data/datasources/messaging_remote_datasource.dart';
import 'package:app/features/messaging/data/mappers/messaging_role_mapper.dart';
import 'package:app/features/messaging/data/models/message_inbox_thread_local_model.dart';
import 'package:app/features/messaging/data/models/support_chat_message_local_model.dart';
import 'package:app/features/messaging/data/models/support_chat_message_remote_model.dart';
import 'package:app/features/messaging/data/models/support_thread_remote_model.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:app/features/messaging/domain/repositories/messaging_repository.dart';
import 'package:app/features/messaging/domain/repositories/support_chat_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MessagingRepositoryImpl
    implements MessagingRepository, SupportChatRepository {
  MessagingRepositoryImpl(
    this._remoteDataSource,
    this._localDataSource,
    this._bidProjectsRepository,
  );

  final MessagingRemoteDataSource _remoteDataSource;
  final MessagingLocalDataSource _localDataSource;
  final FabricatorBidProjectsRepositoryContract _bidProjectsRepository;

  @override
  Stream<Result<MessagesInboxSnapshot>> watchInbox() async* {
    final uid = _remoteDataSource.currentUserId() ?? '';
    final traceId = FabricatorLogger.traceId('messages-repo');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryLoadStart(
      feature: 'messaging',
      route: 'messages',
      operation: 'watchInbox',
      uid: uid,
      traceId: traceId,
    );
    if (uid.isEmpty) {
      FabricatorLogger.repositoryLoadSuccess(
        feature: 'messaging',
        route: 'messages',
        operation: 'watchInbox',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        fields: {'availability': 'requiresSignIn'},
      );
      yield const Success(
        MessagesInboxSnapshot(
          availability: MessagingAvailability.requiresSignIn,
          currentUserId: '',
          threads: [],
        ),
      );
      return;
    }

    final cachedThreads = await _localDataSource.loadInbox(uid);
    if (cachedThreads.isNotEmpty) {
      FabricatorLogger.repositoryLoadSuccess(
        feature: 'messaging',
        route: 'messages',
        operation: 'watchInbox',
        uid: uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        fields: {'source': 'local_cache', 'resultCount': cachedThreads.length},
      );
      yield Success(
        MessagesInboxSnapshot(
          availability: MessagingAvailability.available,
          currentUserId: uid,
          threads: cachedThreads.map((model) => model.toEntity()).toList(),
        ),
      );
    }

    final controller = StreamController<Result<MessagesInboxSnapshot>>();
    StreamSubscription<Map<String, dynamic>?>? userSub;
    StreamSubscription<SupportThreadRemoteModel>? supportSub;
    StreamSubscription<List<FabricatorBidThreadSummary>>? bidsSub;
    StreamSubscription<List<QueryDocumentSnapshot<Map<String, dynamic>>>>?
    publicLeadsSub;
    StreamSubscription<Set<String>>? blockedUsersSub;

    SupportThreadRemoteModel? latestSupport;
    List<FabricatorBidThreadSummary> latestBidThreads =
        const <FabricatorBidThreadSummary>[];
    List<QueryDocumentSnapshot<Map<String, dynamic>>> latestPublicLeadThreads =
        const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    Set<String> blockedUserIds = const <String>{};
    bool isAllowed = true;

    Future<void> emitSnapshot() async {
      if (!isAllowed) {
        controller.add(
          const Success(
            MessagesInboxSnapshot(
              availability: MessagingAvailability.forbidden,
              currentUserId: '',
              threads: [],
            ),
          ),
        );
        return;
      }
      final threads = <MessageInboxThread>[
        _supportThreadFromRemote(latestSupport),
        ...latestBidThreads
            .where((thread) => !blockedUserIds.contains(thread.homeownerId))
            .map(_bidThreadToEntity),
        ...latestPublicLeadThreads
            .where(
              (doc) => !blockedUserIds.contains(
                (doc.data()['homeownerId'] ?? '').toString(),
              ),
            )
            .map(_publicLeadThreadToEntity),
      ];
      await _localDataSource.saveInbox(
        uid,
        threads.map(MessageInboxThreadLocalModel.fromEntity).toList(),
      );
      FabricatorLogger.repositoryLoadSuccess(
        feature: 'messaging',
        route: 'messages',
        operation: 'watchInbox',
        uid: uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        fields: {'source': 'remote_stream', 'resultCount': threads.length},
      );
      controller.add(
        Success(
          MessagesInboxSnapshot(
            availability: MessagingAvailability.available,
            currentUserId: uid,
            threads: threads,
          ),
        ),
      );
    }

    userSub = _remoteDataSource
        .watchCurrentUserData(uid)
        .listen(
          (userData) async {
            isAllowed = isMessagingFabricatorAllowed(userData);
            await emitSnapshot();
          },
          onError: (Object error, StackTrace stackTrace) {
            FabricatorLogger.repositoryLoadError(
              feature: 'messaging',
              route: 'messages',
              operation: 'watchInbox.user',
              uid: uid,
              durationMs: stopwatch.elapsedMilliseconds,
              traceId: traceId,
              error: error,
            );
            controller.add(ResultFailure(_mapFailure(error)));
          },
        );
    supportSub = _remoteDataSource
        .watchSupportThreadSummary(uid)
        .listen(
          (supportThread) async {
            latestSupport = supportThread;
            await emitSnapshot();
          },
          onError: (Object error, StackTrace stackTrace) {
            FabricatorLogger.repositoryLoadError(
              feature: 'messaging',
              route: 'messages',
              operation: 'watchInbox.support',
              uid: uid,
              durationMs: stopwatch.elapsedMilliseconds,
              traceId: traceId,
              error: error,
            );
            controller.add(ResultFailure(_mapFailure(error)));
          },
        );
    bidsSub = _bidProjectsRepository.watchBidThreads().listen(
      (threads) async {
        latestBidThreads = threads;
        await emitSnapshot();
      },
      onError: (Object error, StackTrace stackTrace) {
        FabricatorLogger.repositoryLoadError(
          feature: 'messaging',
          route: 'messages',
          operation: 'watchInbox.bids',
          uid: uid,
          durationMs: stopwatch.elapsedMilliseconds,
          traceId: traceId,
          error: error,
        );
        controller.add(ResultFailure(_mapFailure(error)));
      },
    );
    publicLeadsSub = _remoteDataSource
        .watchPublicLeadThreads(uid)
        .listen(
          (docs) async {
            latestPublicLeadThreads = docs;
            await emitSnapshot();
          },
          onError: (Object error, StackTrace stackTrace) {
            FabricatorLogger.repositoryLoadError(
              feature: 'messaging',
              route: 'messages',
              operation: 'watchInbox.publicLeads',
              uid: uid,
              durationMs: stopwatch.elapsedMilliseconds,
              traceId: traceId,
              error: error,
            );
            controller.add(ResultFailure(_mapFailure(error)));
          },
        );
    blockedUsersSub = _remoteDataSource
        .watchBlockedUserIds(uid)
        .listen(
          (ids) async {
            blockedUserIds = ids;
            await emitSnapshot();
          },
          onError: (Object error, StackTrace stackTrace) {
            controller.add(ResultFailure(_mapFailure(error)));
          },
        );

    controller.onCancel = () async {
      await userSub?.cancel();
      await supportSub?.cancel();
      await bidsSub?.cancel();
      await publicLeadsSub?.cancel();
      await blockedUsersSub?.cancel();
    };

    yield* controller.stream;
  }

  @override
  Stream<Result<SupportChatSnapshot>> watchSupportChat() async* {
    final uid = _remoteDataSource.currentUserId() ?? '';
    final traceId = FabricatorLogger.traceId('support-repo');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryLoadStart(
      feature: 'messaging',
      route: 'support_chat',
      operation: 'watchSupportChat',
      uid: uid,
      traceId: traceId,
    );
    if (uid.isEmpty) {
      FabricatorLogger.repositoryLoadSuccess(
        feature: 'messaging',
        route: 'support_chat',
        operation: 'watchSupportChat',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        fields: {'availability': 'requiresSignIn'},
      );
      yield const Success(
        SupportChatSnapshot(
          availability: MessagingAvailability.requiresSignIn,
          currentUserId: '',
          title: 'Support',
          messages: [],
        ),
      );
      return;
    }

    final cachedMessages = await _localDataSource.loadSupportMessages(uid);
    if (cachedMessages.isNotEmpty) {
      FabricatorLogger.repositoryLoadSuccess(
        feature: 'messaging',
        route: 'support_chat',
        operation: 'watchSupportChat',
        uid: uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        fields: {'source': 'local_cache', 'resultCount': cachedMessages.length},
      );
      yield Success(
        SupportChatSnapshot(
          availability: MessagingAvailability.available,
          currentUserId: uid,
          title: 'Support',
          messages: cachedMessages.map((model) => model.toEntity()).toList(),
        ),
      );
    }

    final controller = StreamController<Result<SupportChatSnapshot>>();
    StreamSubscription<Map<String, dynamic>?>? userSub;
    StreamSubscription<List<SupportChatMessageRemoteModel>>? messagesSub;
    bool isAllowed = true;

    Future<void> startMessagesWatch() async {
      await _remoteDataSource.ensureSupportThread(uid);
      await messagesSub?.cancel();
      messagesSub = _remoteDataSource
          .watchSupportMessages(uid)
          .listen(
            (messages) async {
              final entities = messages
                  .map(
                    (message) => SupportChatMessage(
                      id: message.id,
                      senderId: message.senderId,
                      text: message.text,
                      createdAt: message.createdAt,
                    ),
                  )
                  .toList(growable: false);
              await _localDataSource.saveSupportMessages(
                uid,
                entities
                    .map(SupportChatMessageLocalModel.fromEntity)
                    .toList(growable: false),
              );
              FabricatorLogger.repositoryLoadSuccess(
                feature: 'messaging',
                route: 'support_chat',
                operation: 'watchSupportChat',
                uid: uid,
                durationMs: stopwatch.elapsedMilliseconds,
                traceId: traceId,
                fields: {
                  'source': 'remote_poll',
                  'resultCount': entities.length,
                },
              );
              controller.add(
                Success(
                  SupportChatSnapshot(
                    availability: MessagingAvailability.available,
                    currentUserId: uid,
                    title: 'Support',
                    messages: entities,
                  ),
                ),
              );
            },
            onError: (Object error, StackTrace stackTrace) {
              FabricatorLogger.repositoryLoadError(
                feature: 'messaging',
                route: 'support_chat',
                operation: 'watchSupportChat.messages',
                uid: uid,
                durationMs: stopwatch.elapsedMilliseconds,
                traceId: traceId,
                error: error,
              );
              controller.add(ResultFailure(_mapFailure(error)));
            },
          );
    }

    userSub = _remoteDataSource
        .watchCurrentUserData(uid)
        .listen(
          (userData) async {
            isAllowed = isMessagingFabricatorAllowed(userData);
            if (!isAllowed) {
              await messagesSub?.cancel();
              controller.add(
                const Success(
                  SupportChatSnapshot(
                    availability: MessagingAvailability.forbidden,
                    currentUserId: '',
                    title: 'Support',
                    messages: [],
                  ),
                ),
              );
              return;
            }
            try {
              await startMessagesWatch();
            } catch (error) {
              FabricatorLogger.repositoryLoadError(
                feature: 'messaging',
                route: 'support_chat',
                operation: 'watchSupportChat.startMessagesWatch',
                uid: uid,
                durationMs: stopwatch.elapsedMilliseconds,
                traceId: traceId,
                error: error,
              );
              controller.add(ResultFailure(_mapFailure(error)));
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            FabricatorLogger.repositoryLoadError(
              feature: 'messaging',
              route: 'support_chat',
              operation: 'watchSupportChat.user',
              uid: uid,
              durationMs: stopwatch.elapsedMilliseconds,
              traceId: traceId,
              error: error,
            );
            controller.add(ResultFailure(_mapFailure(error)));
          },
        );

    controller.onCancel = () async {
      await userSub?.cancel();
      await messagesSub?.cancel();
    };

    yield* controller.stream;
  }

  @override
  Future<Result<void>> sendMessage(String text) async {
    final uid = _remoteDataSource.currentUserId() ?? '';
    final traceId = FabricatorLogger.traceId('support-repo');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryWriteStart(
      feature: 'messaging',
      route: 'support_chat',
      operation: 'sendMessage',
      uid: uid,
      traceId: traceId,
      fields: {'textLength': text.trim().length},
    );
    if (uid.isEmpty) {
      return const ResultFailure(AuthFailure('Sign in to contact support.'));
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const ResultFailure(
        ValidationFailure('Write your message first.'),
      );
    }
    try {
      await _remoteDataSource.sendSupportMessage(uid: uid, text: trimmed);
      FabricatorLogger.repositoryWriteSuccess(
        feature: 'messaging',
        route: 'support_chat',
        operation: 'sendMessage',
        uid: uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
      );
      return const Success<void>(null);
    } catch (error) {
      FabricatorLogger.repositoryWriteError(
        feature: 'messaging',
        route: 'support_chat',
        operation: 'sendMessage',
        uid: uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
      return ResultFailure(_mapFailure(error));
    }
  }

  MessageInboxThread _supportThreadFromRemote(SupportThreadRemoteModel? model) {
    return MessageInboxThread(
      threadId: model?.threadId ?? 'support',
      type: MessagingThreadType.support,
      title: 'Support',
      sender: 'Get Estimates Team',
      preview: model == null || model.lastMessage.trim().isEmpty
          ? 'Start a support conversation'
          : model.lastMessage.trim(),
      updatedAt: model?.updatedAt,
      unread: false,
      unreadCount: 0,
    );
  }

  MessageInboxThread _bidThreadToEntity(FabricatorBidThreadSummary project) {
    return MessageInboxThread(
      threadId: project.bidProjectId,
      type: MessagingThreadType.bid,
      title: 'Project Chat · ${project.projectTitle}',
      sender: project.peerTitle.trim().isNotEmpty
          ? project.peerTitle.trim()
          : 'Customer',
      preview: project.preview.isNotEmpty
          ? project.preview
          : 'Tap to open conversation',
      updatedAt: project.lastMessageAt,
      unread: false,
      unreadCount: 0,
      bidProjectId: project.bidProjectId,
      peerTitle: project.peerTitle.trim().isNotEmpty
          ? project.peerTitle.trim()
          : 'Customer',
      peerUserId: project.homeownerId,
    );
  }

  MessageInboxThread _publicLeadThreadToEntity(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final homeownerName = (data['homeownerName'] ?? '').toString().trim();
    final source = (data['source'] ?? '').toString().trim();
    return MessageInboxThread(
      threadId: doc.id,
      type: MessagingThreadType.publicLead,
      title: homeownerName.isNotEmpty
          ? 'Homeowner Lead · $homeownerName'
          : 'Homeowner Lead',
      sender: homeownerName.isNotEmpty ? homeownerName : 'Homeowner',
      preview: (data['lastMessage'] ?? '').toString().trim().isNotEmpty
          ? (data['lastMessage'] ?? '').toString().trim()
          : 'A homeowner started a conversation from your public profile.',
      updatedAt: _dateTimeFromAny(
        data['lastMessageAt'] ?? data['updatedAt'] ?? data['createdAt'],
      ),
      unread: false,
      unreadCount: 0,
      peerTitle: homeownerName.isNotEmpty ? homeownerName : 'Homeowner',
      publicThreadId: doc.id,
      replyEnabled: data['fabricatorReplyEnabled'] == true,
      peerUserId: (data['homeownerId'] ?? '').toString(),
      bidProjectId: source == 'past_project_details'
          ? (data['sourceProjectId'] ?? '').toString()
          : null,
    );
  }

  DateTime? _dateTimeFromAny(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }

  Failure _mapFailure(Object error) {
    return PersistenceFailure('$error');
  }
}
