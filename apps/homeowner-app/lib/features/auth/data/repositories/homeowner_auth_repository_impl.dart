import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/features/auth/domain/models/hybrid_otp_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeownerAuthRepositoryImpl implements HomeownerAuthRepository {
  HomeownerAuthRepositoryImpl({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  @override
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    Duration timeout = const Duration(seconds: 60),
    required PhoneVerificationCompleted verificationCompleted,
    required PhoneVerificationFailed verificationFailed,
    required PhoneCodeSent codeSent,
    required PhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
    int? forceResendingToken,
  }) {
    return _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: timeout,
      verificationCompleted: verificationCompleted,
      verificationFailed: verificationFailed,
      codeSent: codeSent,
      codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
      forceResendingToken: forceResendingToken,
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
    final callable = FirebaseFunctions.instance.httpsCallable(
      'requestHybridOtp',
    );
    final response = await callable
        .call<Map<String, dynamic>>(<String, dynamic>{
          'phoneE164': phoneNumber.trim(),
          'flow': flow.trim(),
          'requestedRole': requestedRole.trim(),
          'displayName': (displayName ?? '').trim(),
          'preferredChannel': preferredChannel.trim(),
        });
    final data = Map<String, dynamic>.from(response.data);
    return HybridOtpRequestResult(
      channel: (data['channel'] as String? ?? 'whatsapp').trim(),
      cooldownSeconds: (data['cooldownSeconds'] as num?)?.toInt() ?? 60,
      resendAttempt: (data['resendAttempt'] as num?)?.toInt() ?? 1,
      message: (data['message'] as String?)?.trim().isNotEmpty == true
          ? (data['message'] as String).trim()
          : 'OTP request started.',
      sessionId: (data['sessionId'] as String?)?.trim(),
    );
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
    final callable = FirebaseFunctions.instance.httpsCallable(
      'verifyHybridOtp',
    );
    final response = await callable.call<Map<String, dynamic>>(
      <String, dynamic>{
        'sessionId': sessionId.trim(),
        'otp': otp.trim(),
        'phoneE164': phoneNumber.trim(),
        'requestedRole': 'homeOwner',
        'flow': flow.value,
        if (allowProfileCompletion) 'allowProfileCompletion': true,
        'profileDraft': <String, dynamic>{
          'fullName': fullName.trim(),
          'city': city.trim(),
        },
      },
    );
    final data = Map<String, dynamic>.from(response.data);
    final customToken = (data['customToken'] as String?)?.trim();
    final statusRaw = (data['status'] as String? ?? '').trim();
    OtpAuthResolution? resolution;
    if (statusRaw.isNotEmpty) {
      resolution = OtpAuthResolution(
        status: parseOtpAuthResolutionStatus(statusRaw),
        phoneE164: (data['phoneE164'] as String? ?? phoneNumber).trim(),
        uid: (data['uid'] as String?)?.trim(),
        customToken: customToken,
        message: (data['message'] as String?)?.trim(),
      );
    }
    return HybridOtpVerificationResult(
      phoneE164: (data['phoneE164'] as String? ?? '').trim(),
      message: (data['message'] as String?)?.trim().isNotEmpty == true
          ? (data['message'] as String).trim()
          : 'WhatsApp OTP verified successfully.',
      customToken: customToken,
      resolution: resolution,
    );
  }

  @override
  Future<UserCredential> signInWithCustomToken(String token) {
    return _auth.signInWithCustomToken(token);
  }

  @override
  PhoneAuthCredential createPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) {
    return PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
  }

  @override
  Future<User> signInWithPhoneCredential(PhoneAuthCredential credential) async {
    appDebugLog(
      '[PhoneAuth][signInWithPhoneCredential] start '
      'verificationIdLen=${credential.verificationId?.length ?? 0} '
      'smsCodeLen=${credential.smsCode?.length ?? 0}',
    );
    final result = await _auth.signInWithCredential(credential);
    final user = result.user ?? currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Could not complete authentication.',
      );
    }
    appDebugLog(
      '[PhoneAuth][signInWithPhoneCredential] success '
      'uid=${user.uid} providers=${user.providerData.map((p) => p.providerId).join(",")}',
    );
    return user;
  }

  @override
  Future<OtpAuthResolution> finalizeOtpAuth(
    OtpAuthFinalizeRequest request,
  ) async {
    appDebugLog(
      '[PhoneAuth][finalizeOtpAuth] request '
      'flow=${request.flow.value} '
      'phone=${_redactPhone(request.phoneE164)} '
      'allowProfileCompletion=${request.allowProfileCompletion} '
      'hasSignupDraft=${request.signupDraft != null} '
      'currentUid=${currentUser?.uid ?? "null"}',
    );
    final callable = FirebaseFunctions.instance.httpsCallable(
      'resolveOtpAuthResult',
    );
    final response = await callable.call<Map<String, dynamic>>(request.toMap());
    final data = Map<String, dynamic>.from(response.data);
    final resolution = OtpAuthResolution(
      status: parseOtpAuthResolutionStatus((data['status'] as String?) ?? ''),
      phoneE164: (data['phoneE164'] as String?) ?? request.phoneE164,
      uid: data['uid'] as String?,
      customToken: data['customToken'] as String?,
      message: data['message'] as String?,
    );

    if (resolution.requiresCustomToken) {
      await _auth.signInWithCustomToken(resolution.customToken!);
    }

    final shouldPreserveVerifiedPhoneSession =
        resolution.status == OtpAuthResolutionStatus.signinNoAccount &&
        request.allowProfileCompletion;
    if (!resolution.isSuccess && !shouldPreserveVerifiedPhoneSession) {
      await discardCurrentPhoneAuthSession();
    }

    final resolvedUser = currentUser;
    if (resolution.isSuccess && resolvedUser == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Could not restore the authenticated account.',
      );
    }
    return resolution;
  }

  @override
  Future<void> discardCurrentPhoneAuthSession() async {
    await LocalStorageService.instance.setHasCompletedHomeownerAuthSession(
      false,
    );
    await LocalStorageService.instance.setIsLoggedIn(false);
    final user = currentUser;
    if (user == null) return;
    try {
      await user.reload();
    } catch (_) {}
    try {
      await user.delete();
    } catch (_) {}
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  @override
  Future<void> signOut() async {
    await LocalStorageService.instance.setHasCompletedHomeownerAuthSession(
      false,
    );
    await LocalStorageService.instance.setIsLoggedIn(false);
    await _auth.signOut();
  }

  String _redactPhone(String phone) {
    final trimmed = phone.trim();
    if (trimmed.length <= 6) return trimmed;
    return '${trimmed.substring(0, 4)}***${trimmed.substring(trimmed.length - 2)}';
  }
}
