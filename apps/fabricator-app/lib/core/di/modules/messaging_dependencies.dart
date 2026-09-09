import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/messaging/application/usecases/send_support_message_usecase.dart';
import 'package:app/features/messaging/application/usecases/watch_messages_inbox_usecase.dart';
import 'package:app/features/messaging/application/usecases/watch_support_chat_usecase.dart';
import 'package:app/features/messaging/data/datasources/messaging_local_datasource.dart';
import 'package:app/features/messaging/data/datasources/messaging_remote_datasource.dart';
import 'package:app/features/messaging/data/repositories/messaging_repository_impl.dart';
import 'package:app/features/messaging/domain/repositories/messaging_repository.dart';
import 'package:app/features/messaging/domain/repositories/support_chat_repository.dart';
import 'package:app/features/messaging/presentation/cubit/live_chat_cubit.dart';
import 'package:app/features/messaging/presentation/cubit/messages_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:get_it/get_it.dart';
import 'package:app/features/messaging/data/repositories/public_lead_chat_repository.dart';
import 'package:app/features/messaging/domain/repositories/public_lead_conversation.dart';
import 'package:app/features/messaging/presentation/cubit/public_lead_chat_cubit.dart';

void registerMessagingDependencies(GetIt getIt) {
  if (!getIt.isRegistered<PublicLeadConversation>()) {
    getIt.registerLazySingleton<PublicLeadConversation>(
      () => PublicLeadChatRepository(
        getIt<MessagingRemoteDataSource>(),
        getIt<FirebaseFirestore>(),
      ),
    );
  }
  if (!getIt.isRegistered<PublicLeadChatCubit>()) {
    getIt.registerFactory<PublicLeadChatCubit>(
      () => PublicLeadChatCubit(
        PublicLeadConversationActions(getIt<PublicLeadConversation>()),
      ),
    );
  }
  if (!getIt.isRegistered<MessagingLocalDataSource>()) {
    getIt.registerLazySingleton<MessagingLocalDataSource>(
      MessagingLocalDataSource.new,
    );
  }
  if (!getIt.isRegistered<MessagingRemoteDataSource>()) {
    getIt.registerLazySingleton<MessagingRemoteDataSource>(
      () => MessagingRemoteDataSource(
        getIt<FirebaseAuth>(),
        getIt<FirebaseFirestore>(),
        FirebaseFunctions.instance,
      ),
    );
  }
  if (!getIt.isRegistered<MessagingRepository>()) {
    getIt.registerLazySingleton<MessagingRepository>(
      () => MessagingRepositoryImpl(
        getIt<MessagingRemoteDataSource>(),
        getIt<MessagingLocalDataSource>(),
        getIt<FabricatorBidProjectsRepositoryContract>(),
      ),
    );
  }
  if (!getIt.isRegistered<SupportChatRepository>()) {
    getIt.registerLazySingleton<SupportChatRepository>(
      () => getIt<MessagingRepository>() as SupportChatRepository,
    );
  }
  if (!getIt.isRegistered<WatchMessagesInboxUseCase>()) {
    getIt.registerLazySingleton<WatchMessagesInboxUseCase>(
      () => WatchMessagesInboxUseCase(getIt<MessagingRepository>()),
    );
  }
  if (!getIt.isRegistered<WatchSupportChatUseCase>()) {
    getIt.registerLazySingleton<WatchSupportChatUseCase>(
      () => WatchSupportChatUseCase(getIt<SupportChatRepository>()),
    );
  }
  if (!getIt.isRegistered<SendSupportMessageUseCase>()) {
    getIt.registerLazySingleton<SendSupportMessageUseCase>(
      () => SendSupportMessageUseCase(getIt<SupportChatRepository>()),
    );
  }
  if (!getIt.isRegistered<MessagesCubit>()) {
    getIt.registerFactory<MessagesCubit>(
      () => MessagesCubit(getIt<WatchMessagesInboxUseCase>()),
    );
  }
  if (!getIt.isRegistered<LiveChatCubit>()) {
    getIt.registerFactory<LiveChatCubit>(
      () => LiveChatCubit(
        getIt<WatchSupportChatUseCase>(),
        getIt<SendSupportMessageUseCase>(),
      ),
    );
  }
}
