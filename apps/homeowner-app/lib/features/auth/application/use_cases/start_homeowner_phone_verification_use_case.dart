import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/models/homeowner_auth_navigation_target.dart';
import 'package:app/features/auth/application/models/homeowner_phone_entry_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';
import 'request_homeowner_sms_otp_use_case.dart';

class StartHomeownerPhoneVerificationUseCase {
  StartHomeownerPhoneVerificationUseCase(
    this._repository, [
    LocalStorageService? storage,
  ]) : _storage = storage ?? LocalStorageService.instance;

  final HomeownerAuthRepository _repository;
  final LocalStorageService _storage;

  Future<HomeownerPhoneEntryResult> call({
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    bool allowProfileCompletion = false,
    String preferredChannel = 'whatsapp',
  }) async {
    if (preferredChannel != 'whatsapp' && preferredChannel != 'phone') {
      throw ArgumentError.value(preferredChannel, 'preferredChannel');
    }
    await _storage.savePendingPhoneAuth(
      phoneNumber: phoneNumber,
      flow: flow.value,
      fullName: fullName,
      city: city,
      allowProfileCompletion: allowProfileCompletion,
    );

    if (preferredChannel == 'phone') {
      return RequestHomeownerSmsOtpUseCase(_repository, _storage)(
        phoneNumber: phoneNumber,
        flow: flow,
        fullName: fullName,
        city: city,
        allowProfileCompletion: allowProfileCompletion,
      );
    }

    final result = await _repository.requestHybridOtp(
      phoneNumber: phoneNumber,
      flow: flow.value,
      requestedRole: 'homeowner',
      displayName: fullName,
      preferredChannel: preferredChannel,
    );

    if (result.channel == 'whatsapp') {
      await _storage.updatePendingPhoneAuthHybridState(
        channel: 'whatsapp',
        sessionId: result.sessionId,
        cooldownSeconds: result.cooldownSeconds,
        resendAttempt: result.resendAttempt,
        phoneFallbackUnlocked: false,
        verificationId: '',
      );
      return HomeownerPhoneEntryResult(
        message: result.message,
        navigation: HomeownerAuthNavigationTarget(
          routeName: '',
          arguments: <String, Object?>{
            'phoneNumber': phoneNumber,
            'flow': flow.value,
            'fullName': fullName,
            'city': city,
            'channel': 'whatsapp',
            'sessionId': result.sessionId,
            'cooldownSeconds': result.cooldownSeconds,
            'resendAttempt': result.resendAttempt,
            if (allowProfileCompletion) 'allowProfileCompletion': true,
          },
        ),
      );
    }

    await _storage.clearPendingPhoneAuth();
    throw Exception(
      result.message.trim().isNotEmpty
          ? result.message.trim()
          : 'We could not send WhatsApp OTP right now. Please try again.',
    );
  }
}
