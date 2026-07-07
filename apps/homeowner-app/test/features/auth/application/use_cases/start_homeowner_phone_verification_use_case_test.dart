import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/use_cases/start_homeowner_phone_verification_use_case.dart';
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

  test(
    'keeps WhatsApp send on explicit channel selection when backend suggests phone fallback',
    () async {
      final repository = _FakeHomeownerAuthRepository(
        hybridOtpResult: const HybridOtpRequestResult(
          channel: 'phone',
          cooldownSeconds: 180,
          resendAttempt: 3,
          message: 'WhatsApp attempts are used.',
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

      expect(result.navigation, isNull);
      expect(result.resolution, isNull);
      expect(
        result.message,
        'WhatsApp attempts are used. Use Phone OTP to continue.',
      );
      expect(repository.verifyPhoneNumberCallCount, 0);
      expect(storage.getPendingPhoneAuth(), isNull);
    },
  );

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
    throw UnimplementedError();
  }

  @override
  Future<HybridOtpRequestResult> requestHybridOtp({
    required String phoneNumber,
    required String flow,
    required String requestedRole,
    String? displayName,
    String preferredChannel = 'whatsapp',
  }) async {
    return hybridOtpResult;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<User> signInWithPhoneCredential(PhoneAuthCredential credential) {
    throw UnimplementedError();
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
  }
}
