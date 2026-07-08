import 'package:app/core/di/injector.dart';
import 'package:app/core/logging/app_logger.dart';
import 'package:app/core/logging/route_logging.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/presentation/cubit/auth_sign_in_cubit.dart';
import 'package:app/features/auth/presentation/cubit/fabricator_verification_cubit.dart';
import 'package:app/features/auth/presentation/cubit/otp_verification_cubit.dart';
import 'package:app/features/auth/presentation/cubit/phone_entry_cubit.dart';
import 'package:app/features/auth/presentation/cubit/splash_cubit.dart';
import 'package:app/features/bid_projects/presentation/cubit/bid_chat_cubit.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_bid_feed_cubit.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_estimates_cubit.dart';
import 'package:app/features/estimates/shared/presentation/cubit/estimate_action_cubit.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_projects_cubit.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_product_details_cubit.dart';
import 'package:app/features/messaging/presentation/cubit/live_chat_cubit.dart';
import 'package:app/features/messaging/presentation/cubit/messages_cubit.dart';
import 'package:app/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:app/features/profile/presentation/cubit/edit_profile_cubit.dart';
import 'package:app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_projects_cubit.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_shell_cubit.dart';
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
      expect(getIt.isRegistered<AppLogger>(), isTrue);
      expect(getIt.isRegistered<RouteLoggingCoordinator>(), isTrue);
      expect(getIt.isRegistered<AuthSignInCubit>(), isTrue);
      expect(getIt.isRegistered<PhoneEntryCubit>(), isTrue);
      expect(getIt.isRegistered<OtpVerificationCubit>(), isTrue);
      expect(getIt.isRegistered<FabricatorVerificationCubit>(), isTrue);
      expect(getIt.isRegistered<SplashCubit>(), isTrue);
      expect(getIt.isRegistered<FabricatorBidFeedCubit>(), isTrue);
      expect(getIt.isRegistered<BidChatCubit>(), isTrue);
      expect(getIt.isRegistered<MessagesCubit>(), isTrue);
      expect(getIt.isRegistered<LiveChatCubit>(), isTrue);
      expect(getIt.isRegistered<ProfileCubit>(), isTrue);
      expect(getIt.isRegistered<EditProfileCubit>(), isTrue);
      expect(getIt.isRegistered<FabricatorShellCubit>(), isTrue);
      expect(getIt.isRegistered<FabricatorProjectsCubit>(), isTrue);
      expect(getIt.isRegistered<NotificationsCubit>(), isTrue);
      expect(getIt.isRegistered<InspirationGalleryCubit>(), isTrue);
      expect(getIt.isRegistered<InspirationProductDetailsCubit>(), isTrue);
      expect(getIt.isRegistered<SavedEstimatesCubit>(), isTrue);
      expect(getIt.isRegistered<EstimateActionCubit>(), isTrue);
      expect(getIt.isRegistered<SavedProjectsCubit>(), isTrue);
    },
  );
}
