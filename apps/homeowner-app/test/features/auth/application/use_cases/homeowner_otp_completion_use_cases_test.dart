import 'package:app/features/auth/application/use_cases/complete_homeowner_guest_profile_use_case.dart';
import 'package:app/features/auth/application/use_cases/submit_homeowner_otp_verification_use_case.dart';
import 'package:app/features/auth/domain/models/hybrid_otp_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const successfulResolution = OtpAuthResolution(
    status: OtpAuthResolutionStatus.signinSuccess,
    phoneE164: '+923001112233',
    uid: 'homeowner-1',
  );

  test(
    'manual SMS code signs in natively and finalizes exactly once',
    () async {
      final repository = _RecordingAuthRepository(
        finalizeResolution: successfulResolution,
      );
      final result = await SubmitHomeownerOtpVerificationUseCase(repository)(
        otp: '123456',
        channel: 'phone',
        phoneNumber: '+923001112233',
        flow: HomeownerOtpAuthFlow.signin,
        fullName: '',
        city: '',
        allowProfileCompletion: true,
        verificationId: 'native-sms-id',
      );
      expect(repository.credentialRequests, [('native-sms-id', '123456')]);
      expect(repository.phoneSignIns, 1);
      expect(repository.finalizeRequests, hasLength(1));
      expect(repository.customTokens, isEmpty);
      expect(result.resolution, same(successfulResolution));
    },
  );

  test('WhatsApp server resolution is not finalized a second time', () async {
    final repository = _RecordingAuthRepository(
      hybridVerificationResult: const HybridOtpVerificationResult(
        phoneE164: '+923001112233',
        message: 'Verified.',
        customToken: 'custom-token',
        resolution: successfulResolution,
      ),
    );

    final result = await SubmitHomeownerOtpVerificationUseCase(repository)(
      otp: '123456',
      channel: 'whatsapp',
      phoneNumber: '+923001112233',
      flow: HomeownerOtpAuthFlow.signin,
      fullName: '',
      city: '',
      allowProfileCompletion: true,
      sessionId: 'wa-session',
    );

    expect(repository.customTokens, ['custom-token']);
    expect(repository.finalizeRequests, isEmpty);
    expect(result.resolution, same(successfulResolution));
  });

  test('WhatsApp response without resolution is finalized once', () async {
    final repository = _RecordingAuthRepository(
      hybridVerificationResult: const HybridOtpVerificationResult(
        phoneE164: '+923001112233',
        message: 'Verified.',
      ),
      finalizeResolution: successfulResolution,
    );

    await SubmitHomeownerOtpVerificationUseCase(repository)(
      otp: '123456',
      channel: 'whatsapp',
      phoneNumber: '+923001112233',
      flow: HomeownerOtpAuthFlow.signin,
      fullName: '',
      city: '',
      allowProfileCompletion: true,
      sessionId: 'wa-session',
    );

    expect(repository.finalizeRequests, hasLength(1));
    expect(repository.finalizeRequests.single.allowProfileCompletion, isTrue);
  });

  test('guest completion creates a homeowner signup draft', () async {
    final repository = _RecordingAuthRepository(
      finalizeResolution: const OtpAuthResolution(
        status: OtpAuthResolutionStatus.signupCreated,
        phoneE164: '+923001112233',
        uid: 'homeowner-1',
      ),
    );

    await CompleteHomeownerGuestProfileUseCase(repository)(
      phoneNumber: '+923001112233',
      fullName: 'Home Owner',
      city: 'Lahore',
    );

    final request = repository.finalizeRequests.single;
    expect(request.flow, HomeownerOtpAuthFlow.signup);
    expect(request.signupDraft?.toMap(), {
      'fullName': 'Home Owner',
      'city': 'Lahore',
    });
    expect(request.toMap()['requestedRole'], 'homeOwner');
  });
}

class _RecordingAuthRepository implements HomeownerAuthRepository {
  _RecordingAuthRepository({
    this.hybridVerificationResult,
    this.finalizeResolution = const OtpAuthResolution(
      status: OtpAuthResolutionStatus.signinSuccess,
      phoneE164: '+923001112233',
      uid: 'homeowner-1',
    ),
  });

  final HybridOtpVerificationResult? hybridVerificationResult;
  final OtpAuthResolution finalizeResolution;
  final List<String> customTokens = [];
  final List<OtpAuthFinalizeRequest> finalizeRequests = [];
  final credentialRequests = <(String, String)>[];
  int phoneSignIns = 0;

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  User? get currentUser => null;

  @override
  PhoneAuthCredential createPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) {
    credentialRequests.add((verificationId, smsCode));
    return PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
  }

  @override
  Future<void> discardCurrentPhoneAuthSession() async {}

  @override
  Future<OtpAuthResolution> finalizeOtpAuth(
    OtpAuthFinalizeRequest request,
  ) async {
    finalizeRequests.add(request);
    return finalizeResolution;
  }

  @override
  Future<HybridOtpRequestResult> requestHybridOtp({
    required String phoneNumber,
    required String flow,
    required String requestedRole,
    String? displayName,
    String preferredChannel = 'whatsapp',
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<User> signInWithPhoneCredential(PhoneAuthCredential credential) {
    phoneSignIns++;
    return Future.value(_PhoneUser());
  }

  @override
  Future<UserCredential> signInWithCustomToken(String token) async {
    customTokens.add(token);
    return _FakeUserCredential();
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
  }) async {
    return hybridVerificationResult!;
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
  }) async {}
}

class _PhoneUser extends Fake implements User {}

class _FakeUserCredential implements UserCredential {
  @override
  AdditionalUserInfo? get additionalUserInfo => null;

  @override
  AuthCredential? get credential => null;

  @override
  User? get user => null;
}
