import 'package:app/app/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/models/homeowner_auth_navigation_target.dart';
import 'package:app/features/auth/application/models/homeowner_phone_entry_result.dart';

class RestorePendingHomeownerAuthUseCase {
  RestorePendingHomeownerAuthUseCase([LocalStorageService? storage])
    : _storage = storage ?? LocalStorageService.instance;

  final LocalStorageService _storage;

  Future<HomeownerPhoneEntryResult> call() async {
    await _storage.clearExpiredPendingPhoneAuth();
    final pending = _storage.getPendingPhoneAuth();
    if (pending == null ||
        (!(pending.hasVerificationId) &&
            !(pending.sessionId?.isNotEmpty ?? false))) {
      return const HomeownerPhoneEntryResult(
        message: 'No pending verification session was found.',
      );
    }

    return HomeownerPhoneEntryResult(
      message: pending.channel == 'whatsapp'
          ? 'Continue with the OTP we sent on WhatsApp.'
          : 'Continue with the OTP we sent to your phone.',
      navigation: HomeownerAuthNavigationTarget(
        routeName: AppRouter.loginSignupFiveOtpVerification,
        arguments: pending.toRouteArguments(),
      ),
    );
  }
}
