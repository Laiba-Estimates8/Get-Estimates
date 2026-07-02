import 'package:app/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/bid_projects/domain/usecases/load_bid_chat_access_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/load_bid_project_context_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/send_bid_chat_message_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/submit_bid_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_bid_chat_messages_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_bid_threads_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_my_submitted_bids_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_open_bid_listings_usecase.dart';
import 'package:app/features/bid_projects/presentation/cubit/bid_chat_cubit.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_bid_feed_cubit.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_submit_bid_cubit.dart';
import 'package:get_it/get_it.dart';

void registerBidProjectDependencies(GetIt getIt) {
  if (!getIt.isRegistered<FabricatorBidProjectsRepositoryContract>()) {
    getIt.registerLazySingleton<FabricatorBidProjectsRepositoryContract>(
      () => FirestoreFabricatorBidProjectsRepository.instance,
    );
  }
  if (!getIt.isRegistered<WatchOpenBidListingsUseCase>()) {
    getIt.registerLazySingleton<WatchOpenBidListingsUseCase>(
      () => WatchOpenBidListingsUseCase(
        getIt<FabricatorBidProjectsRepositoryContract>(),
      ),
    );
  }
  if (!getIt.isRegistered<LoadBidProjectContextUseCase>()) {
    getIt.registerLazySingleton<LoadBidProjectContextUseCase>(
      () => LoadBidProjectContextUseCase(
        getIt<FabricatorBidProjectsRepositoryContract>(),
      ),
    );
  }
  if (!getIt.isRegistered<SubmitBidUseCase>()) {
    getIt.registerLazySingleton<SubmitBidUseCase>(
      () => SubmitBidUseCase(getIt<FabricatorBidProjectsRepositoryContract>()),
    );
  }
  if (!getIt.isRegistered<WatchMySubmittedBidsUseCase>()) {
    getIt.registerLazySingleton<WatchMySubmittedBidsUseCase>(
      () => WatchMySubmittedBidsUseCase(
        getIt<FabricatorBidProjectsRepositoryContract>(),
      ),
    );
  }
  if (!getIt.isRegistered<WatchBidThreadsUseCase>()) {
    getIt.registerLazySingleton<WatchBidThreadsUseCase>(
      () => WatchBidThreadsUseCase(
        getIt<FabricatorBidProjectsRepositoryContract>(),
      ),
    );
  }
  if (!getIt.isRegistered<LoadBidChatAccessUseCase>()) {
    getIt.registerLazySingleton<LoadBidChatAccessUseCase>(
      () => LoadBidChatAccessUseCase(
        getIt<FabricatorBidProjectsRepositoryContract>(),
      ),
    );
  }
  if (!getIt.isRegistered<WatchBidChatMessagesUseCase>()) {
    getIt.registerLazySingleton<WatchBidChatMessagesUseCase>(
      () => WatchBidChatMessagesUseCase(
        getIt<FabricatorBidProjectsRepositoryContract>(),
      ),
    );
  }
  if (!getIt.isRegistered<SendBidChatMessageUseCase>()) {
    getIt.registerLazySingleton<SendBidChatMessageUseCase>(
      () => SendBidChatMessageUseCase(
        getIt<FabricatorBidProjectsRepositoryContract>(),
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorBidFeedCubit>()) {
    getIt.registerFactory<FabricatorBidFeedCubit>(
      () => FabricatorBidFeedCubit(getIt<WatchOpenBidListingsUseCase>()),
    );
  }
  if (!getIt.isRegistered<FabricatorSubmitBidCubit>()) {
    getIt.registerFactory<FabricatorSubmitBidCubit>(
      () => FabricatorSubmitBidCubit(
        getIt<LoadBidProjectContextUseCase>(),
        getIt<SubmitBidUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<BidChatCubit>()) {
    getIt.registerFactory<BidChatCubit>(
      () => BidChatCubit(
        getIt<LoadBidChatAccessUseCase>(),
        getIt<WatchBidChatMessagesUseCase>(),
        getIt<SendBidChatMessageUseCase>(),
      ),
    );
  }
}
