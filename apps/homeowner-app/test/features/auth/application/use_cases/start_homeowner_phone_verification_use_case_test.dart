import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/use_cases/start_homeowner_phone_verification_use_case.dart';
import 'package:app/features/auth/application/use_cases/resend_homeowner_otp_use_case.dart';
import 'package:app/features/auth/application/use_cases/restore_pending_homeowner_auth_use_case.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_failure.dart';
import 'package:app/features/auth/domain/models/hybrid_otp_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStorageService storage;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    storage = LocalStorageService.instance;
    await storage.ensureInitialized();
  });

  setUp(() async {
    await storage.clearPendingPhoneAuth();
  });

  _FakeHomeownerAuthRepository smsRepository() => _FakeHomeownerAuthRepository(
    hybridOtpResult: const HybridOtpRequestResult(
      channel: 'whatsapp',
      cooldownSeconds: 60,
      resendAttempt: 0,
      message: 'Must not be called for SMS',
    ),
  );

  test(
    'SMS starts independently and persists a recoverable native session',
    () async {
      final repository = smsRepository();
      final result =
          await StartHomeownerPhoneVerificationUseCase(repository, storage)(
            phoneNumber: '+923001112233',
            flow: HomeownerOtpAuthFlow.signin,
            fullName: '',
            city: '',
            allowProfileCompletion: true,
            preferredChannel: 'phone',
          );
      expect(repository.verifyPhoneNumberCallCount, 1);
      expect(repository.hybridRequestCallCount, 0);
      expect(result.navigation?.arguments['channel'], 'phone');
      expect(result.navigation?.arguments['verificationId'], 'sms-session');
      expect(storage.getPendingPhoneAuth()?.channel, 'phone');
      final restored = await RestorePendingHomeownerAuthUseCase(storage)();
      expect(restored.navigation?.arguments['verificationId'], 'sms-session');
    },
  );

  test('SMS resend stays on SMS instead of requesting WhatsApp', () async {
    final repository = smsRepository();
    final result = await ResendHomeownerOtpUseCase(repository, storage)(
      phoneNumber: '+923001112233',
      flow: HomeownerOtpAuthFlow.signin,
      currentChannel: 'phone',
      fullName: '',
      city: '',
      allowProfileCompletion: true,
      phoneFallbackUnlocked: true,
    );
    expect(repository.verifyPhoneNumberCallCount, 1);
    expect(repository.hybridRequestCallCount, 0);
    expect(result.navigation?.arguments['channel'], 'phone');
  });

  test(
    'SMS failure clears pending state and exposes a typed network error',
    () async {
      final repository = smsRepository()
        ..phoneErrorCode = 'network-request-failed';
      await expectLater(
        StartHomeownerPhoneVerificationUseCase(repository, storage)(
          phoneNumber: '+923001112233',
          flow: HomeownerOtpAuthFlow.signin,
          fullName: '',
          city: '',
          preferredChannel: 'phone',
        ),
        throwsA(
          isA<HomeownerOtpException>().having(
            (e) => e.reason,
            'reason',
            HomeownerOtpFailureReason.network,
          ),
        ),
      );
      expect(storage.getPendingPhoneAuth(), isNull);
      expect(repository.hybridRequestCallCount, 0);
    },
  );

  test(
    'late automatic callback cannot replace an issued manual SMS session',
    () async {
      final repository = smsRepository()..emitLateAutomaticCallback = true;
      final result =
          await StartHomeownerPhoneVerificationUseCase(repository, storage)(
            phoneNumber: '+923001112233',
            flow: HomeownerOtpAuthFlow.signin,
            fullName: '',
            city: '',
            preferredChannel: 'phone',
          );
      expect(result.navigation?.arguments['verificationId'], 'sms-session');
      expect(repository.credentialSignInCount, 0);
    },
  );

  test(
    'instant native verification finalizes account access once without WhatsApp',
    () async {
      final repository = smsRepository()..completeAutomatically = true;
      final result =
          await StartHomeownerPhoneVerificationUseCase(repository, storage)(
            phoneNumber: '+923001112233',
            flow: HomeownerOtpAuthFlow.signin,
            fullName: '',
            city: '',
            preferredChannel: 'phone',
            allowProfileCompletion: true,
          );
      expect(result.resolution?.status, OtpAuthResolutionStatus.signinSuccess);
      expect(repository.credentialSignInCount, 1);
      expect(repository.finalizeRequests.single.allowProfileCompletion, isTrue);
      expect(repository.hybridRequestCallCount, 0);
      expect(storage.getPendingPhoneAuth(), isNull);
    },
  );

  test('rejects a backend phone fallback in the WhatsApp-only flow', () async {
    final repository = _FakeHomeownerAuthRepository(
      hybridOtpResult: const HybridOtpRequestResult(
        channel: 'phone',
        cooldownSeconds: 180,
        resendAttempt: 3,
        message: 'WhatsApp attempts are used.',
      ),
    );
    final useCase = StartHomeownerPhoneVerificationUseCase(repository, storage);

    await expectLater(
      useCase(
        phoneNumber: '+923001112233',
        flow: HomeownerOtpAuthFlow.signin,
        fullName: '',
        city: '',
        allowProfileCompletion: true,
        preferredChannel: 'whatsapp',
      ),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('WhatsApp attempts are used.'),
        ),
      ),
    );

    expect(repository.verifyPhoneNumberCallCount, 0);
    expect(storage.getPendingPhoneAuth(), isNull);
  });

  test(
    'navigates to WhatsApp OTP flow when backend keeps WhatsApp channel',
    () async {
      final repository = _FakeHomeownerAuthRepository(
        hybridOtpResult: const HybridOtpRequestResult(
          channel: 'whatsapp',
          cooldownSeconds: 60,
          resendAttempt: 1,
          message: 'OTP request started.',
          sessionId: 'wa-session-1',
        ),
      );
      final useCase = StartHomeownerPhoneVerificationUseCase(
        repository,
        storage,
      );

      final result = await useCase(
        phoneNumber: '+923001112233',
        flow: HomeownerOtpAuthFlow.signin,
        fullName: '',
        city: '',
        allowProfileCompletion: true,
        preferredChannel: 'whatsapp',
      );

      expect(result.navigation, isNotNull);
      expect(result.navigation?.arguments['channel'], 'whatsapp');
      expect(result.navigation?.arguments['sessionId'], 'wa-session-1');
      expect(repository.verifyPhoneNumberCallCount, 0);
      expect(storage.getPendingPhoneAuth()?.channel, 'whatsapp');
    },
  );
}

class _FakeHomeownerAuthRepository implements HomeownerAuthRepository {
  _FakeHomeownerAuthRepository({required this.hybridOtpResult});

  final HybridOtpRequestResult hybridOtpResult;
  int verifyPhoneNumberCallCount = 0;
  int hybridRequestCallCount = 0;
  int credentialSignInCount = 0;
  String? phoneErrorCode;
  bool emitLateAutomaticCallback = false;
  bool completeAutomatically = false;
  final finalizeRequests = <OtpAuthFinalizeRequest>[];

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  User? get currentUser => null;

  @override
  PhoneAuthCredential createPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> discardCurrentPhoneAuthSession() async {}

  @override
  Future<OtpAuthResolution> finalizeOtpAuth(OtpAuthFinalizeRequest request) {
    finalizeRequests.add(request);
    return Future.value(
      const OtpAuthResolution(
        status: OtpAuthResolutionStatus.signinSuccess,
        phoneE164: '+923001112233',
        uid: 'sms-homeowner',
      ),
    );
  }

  @override
  Future<HybridOtpRequestResult> requestHybridOtp({
    required String phoneNumber,
    required String flow,
    required String requestedRole,
    String? displayName,
    String preferredChannel = 'whatsapp',
  }) async {
    hybridRequestCallCount++;
    return hybridOtpResult;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<User> signInWithPhoneCredential(PhoneAuthCredential credential) {
    credentialSignInCount++;
    return Future.value(_SmsUser());
  }

  @override
  Future<UserCredential> signInWithCustomToken(String token) {
    throw UnimplementedError();
  }

  @override
  Future<HybridOtpVerificationResult> verifyHybridOtp({
    required String sessionId,
    required String otp,
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    Duration timeout = const Duration(seconds: 60),
    required PhoneVerificationCompleted verificationCompleted,
    required PhoneVerificationFailed verificationFailed,
    required PhoneCodeSent codeSent,
    required PhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
    int? forceResendingToken,
  }) async {
    verifyPhoneNumberCallCount += 1;
    if (phoneErrorCode != null) {
      verificationFailed(FirebaseAuthException(code: phoneErrorCode!));
      return;
    }
    final credential = PhoneAuthProvider.credential(
      verificationId: 'sms-session',
      smsCode: '123456',
    );
    if (completeAutomatically) {
      verificationCompleted(credential);
      return;
    }
    codeSent('sms-session', null);
    if (emitLateAutomaticCallback) verificationCompleted(credential);
  }
}

class _SmsUser extends Fake implements User {}
