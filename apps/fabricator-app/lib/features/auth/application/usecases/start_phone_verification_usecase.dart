import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/models/phone_verification_flow_result.dart';
import 'package:app/features/auth/application/support/otp_auth_error_messages.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:app/features/auth/domain/usecases/request_hybrid_otp_usecase.dart';
import 'package:app/features/auth/domain/usecases/reset_non_fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_pending_phone_verification_usecase.dart';

class StartPhoneVerificationUseCase {
  const StartPhoneVerificationUseCase(
    this._saveDraft,
    this._savePendingPhoneVerification,
    this._requestHybridOtp,
    this._resetNonFabricatorAuthSession,
  );

  final SaveAuthSignUpDraftUseCase _saveDraft;
  final SavePendingPhoneVerificationUseCase _savePendingPhoneVerification;
  final RequestHybridOtpUseCase _requestHybridOtp;
  final ResetNonFabricatorAuthSessionUseCase _resetNonFabricatorAuthSession;

  Future<Result<PhoneVerificationFlowResult>> call({
    required String phoneNumber,
    required String flow,
    required AuthSignUpDraft draft,
    bool allowGuestProfileCompletion = false,
  }) async {
    await _resetNonFabricatorAuthSession();
    await _saveDraft(draft.copyWith(phoneNumber: phoneNumber));

    try {
      final request = await _requestHybridOtp(
        phoneNumber: phoneNumber,
        flow: flow,
        requestedRole: _requestedRole(draft),
        displayName: draft.fullName,
      );
      if (!request.isWhatsapp || request.sessionId?.trim().isEmpty != false) {
        return const ResultFailure<PhoneVerificationFlowResult>(
          AuthFailure(
            'WhatsApp verification is currently unavailable. Please try again.',
            code: 'whatsappDelivery',
          ),
        );
      }

      await _savePendingPhoneVerification(
        phoneNumber: phoneNumber,
        flow: flow,
        fullName: draft.fullName,
        city: draft.city,
        allowProfileCompletion: allowGuestProfileCompletion,
        channel: 'whatsapp',
        sessionId: request.sessionId,
        cooldownSeconds: request.cooldownSeconds,
        resendAttempt: request.resendAttempt,
        phoneFallbackUnlocked: false,
      );
      return Success(
        PhoneVerificationFlowResult(
          message: request.message,
          navigation: AuthNavigationResult(
            routeName: AppRouter.loginSignupFiveOtpVerification,
            arguments: <String, dynamic>{
              'phoneNumber': phoneNumber,
              'flow': flow,
              'fullName': draft.fullName,
              'city': draft.city,
              'allowProfileCompletion': allowGuestProfileCompletion,
              'channel': 'whatsapp',
              'sessionId': request.sessionId,
              'cooldownSeconds': request.cooldownSeconds,
              'resendAttempt': request.resendAttempt,
              'phoneFallbackUnlocked': false,
            },
          ),
        ),
      );
    } on OtpAuthException catch (error) {
      return ResultFailure<PhoneVerificationFlowResult>(
        authFailureFromOtpException(error),
      );
    } catch (_) {
      return const ResultFailure<PhoneVerificationFlowResult>(
        AuthFailure(
          'We could not start WhatsApp verification. Please try again.',
          code: 'unknown',
        ),
      );
    }
  }

  String _requestedRole(AuthSignUpDraft draft) {
    return draft.role == AuthUserRole.architect ? 'architect' : 'fabricator';
  }
}
