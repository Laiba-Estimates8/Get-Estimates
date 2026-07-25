import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/models/homeowner_auth_navigation_target.dart';
import 'package:app/features/auth/application/models/homeowner_otp_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';

class ResendHomeownerOtpUseCase {
  ResendHomeownerOtpUseCase(this._repository, [LocalStorageService? storage])
    : _storage = storage ?? LocalStorageService.instance;

  final HomeownerAuthRepository _repository;
  final LocalStorageService _storage;

  Future<HomeownerOtpResult> call({
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String currentChannel,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
    required bool phoneFallbackUnlocked,
  }) async {
    final hybridRequest = await _repository.requestHybridOtp(
      phoneNumber: phoneNumber,
      flow: flow.value,
      requestedRole: 'homeowner',
      displayName: fullName,
      preferredChannel: 'whatsapp',
    );

    if (hybridRequest.channel != 'whatsapp') {
      await _storage.clearPendingPhoneAuth();
      throw Exception(
        hybridRequest.message.trim().isNotEmpty
            ? hybridRequest.message.trim()
            : 'We could not resend WhatsApp OTP right now. Please try again.',
      );
    }

    await _storage.updatePendingPhoneAuthHybridState(
      channel: 'whatsapp',
      sessionId: hybridRequest.sessionId,
      cooldownSeconds: hybridRequest.cooldownSeconds,
      resendAttempt: hybridRequest.resendAttempt,
      phoneFallbackUnlocked: false,
      verificationId: '',
    );
    return HomeownerOtpResult(
      message: hybridRequest.message,
      navigation: HomeownerAuthNavigationTarget(
        routeName: '',
        arguments: <String, Object?>{
          'channel': 'whatsapp',
          'sessionId': hybridRequest.sessionId,
          'cooldownSeconds': hybridRequest.cooldownSeconds,
          'resendAttempt': hybridRequest.resendAttempt,
          'phoneFallbackUnlocked': false,
        },
      ),
    );
  }
}
