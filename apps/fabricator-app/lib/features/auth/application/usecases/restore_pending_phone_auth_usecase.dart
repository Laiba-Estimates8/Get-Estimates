import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/models/phone_verification_flow_result.dart';
import 'package:app/features/auth/domain/usecases/load_pending_phone_verification_usecase.dart';

class RestorePendingPhoneAuthUseCase {
  RestorePendingPhoneAuthUseCase(this._loadPendingPhoneVerification);

  final LoadPendingPhoneVerificationUseCase _loadPendingPhoneVerification;

  Future<Result<PhoneVerificationFlowResult>> call() async {
    for (final delay in const [
      Duration(milliseconds: 400),
      Duration(milliseconds: 1200),
      Duration(milliseconds: 2400),
    ]) {
      await Future<void>.delayed(delay);
      final pending = _loadPendingPhoneVerification();
      if (pending?.hasSessionId ?? false) {
        return Success(
          PhoneVerificationFlowResult(
            message: 'Continue with the OTP we sent to your WhatsApp number.',
            navigation: AuthNavigationResult(
              routeName: AppRouter.loginSignupFiveOtpVerification,
              arguments: <String, dynamic>{
                ...pending!.toRouteArguments(),
                'restoredPending': true,
              },
            ),
          ),
        );
      }
    }
    return const ResultFailure<PhoneVerificationFlowResult>(
      AuthFailure(
        'We could not restore WhatsApp verification. Please request a new code.',
        code: 'sessionExpired',
      ),
    );
  }
}
