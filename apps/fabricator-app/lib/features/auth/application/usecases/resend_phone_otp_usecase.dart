import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/models/phone_verification_flow_result.dart';
import 'package:app/features/auth/application/support/otp_auth_error_messages.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:app/features/auth/domain/usecases/request_hybrid_otp_usecase.dart';
import 'package:app/features/auth/domain/usecases/update_pending_phone_verification_hybrid_state_usecase.dart';

class ResendPhoneOtpUseCase {
  const ResendPhoneOtpUseCase(
    this._requestHybridOtp,
    this._updatePendingPhoneVerificationHybridState,
  );

  final RequestHybridOtpUseCase _requestHybridOtp;
  final UpdatePendingPhoneVerificationHybridStateUseCase
  _updatePendingPhoneVerificationHybridState;

  Future<Result<PhoneVerificationFlowResult>> call({
    required String phoneNumber,
    required String flow,
    required AuthSignUpDraft draft,
    required String currentChannel,
    String fullNameOverride = '',
    bool allowGuestProfileCompletion = false,
    bool phoneFallbackUnlocked = false,
  }) async {
    // Keep the old optional arguments for route compatibility, but never use
    // them to switch an active session to Firebase Phone Auth.
    final fullName = fullNameOverride.trim().isNotEmpty
        ? fullNameOverride.trim()
        : draft.fullName.trim();
    try {
      final request = await _requestHybridOtp(
        phoneNumber: phoneNumber,
        flow: flow,
        requestedRole: _requestedRole(draft),
        displayName: fullName,
      );
      if (!request.isWhatsapp || request.sessionId?.trim().isEmpty != false) {
        return const ResultFailure<PhoneVerificationFlowResult>(
          AuthFailure(
            'WhatsApp verification is currently unavailable. Please try again.',
            code: 'whatsappDelivery',
          ),
        );
      }

      await _updatePendingPhoneVerificationHybridState(
        channel: 'whatsapp',
        sessionId: request.sessionId,
        cooldownSeconds: request.cooldownSeconds,
        resendAttempt: request.resendAttempt,
        phoneFallbackUnlocked: false,
        verificationId: '',
      );
      return Success(
        PhoneVerificationFlowResult(
          message: request.message,
          navigation: AuthNavigationResult(
            routeName: '',
            arguments: <String, dynamic>{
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
          'We could not resend the WhatsApp code. Please try again.',
          code: 'unknown',
        ),
      );
    }
  }

  String _requestedRole(AuthSignUpDraft draft) {
    return draft.role == AuthUserRole.architect ? 'architect' : 'fabricator';
  }
}
