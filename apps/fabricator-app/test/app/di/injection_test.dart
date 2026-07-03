import 'package:app/core/di/injector.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/bid_projects/presentation/cubit/bid_chat_cubit.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_bid_feed_cubit.dart';
import 'package:app/features/messaging/presentation/cubit/live_chat_cubit.dart';
import 'package:app/features/messaging/presentation/cubit/messages_cubit.dart';
import 'package:app/features/profile/presentation/cubit/edit_profile_cubit.dart';
import 'package:app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() async {
    await resetDependencies();
  });

  test(
    'configureDependencies registers core and bid feature factories',
    () async {
      await configureDependencies();

      expect(getIt.isRegistered<LocalStorageService>(), isTrue);
      expect(getIt.isRegistered<FabricatorBidFeedCubit>(), isTrue);
      expect(getIt.isRegistered<BidChatCubit>(), isTrue);
      expect(getIt.isRegistered<MessagesCubit>(), isTrue);
      expect(getIt.isRegistered<LiveChatCubit>(), isTrue);
      expect(getIt.isRegistered<ProfileCubit>(), isTrue);
      expect(getIt.isRegistered<EditProfileCubit>(), isTrue);
    },
  );
}


