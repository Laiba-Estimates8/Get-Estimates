import 'package:app/core/auth/homeowner_otp_auth_flow.dart';
import 'package:app/core/auth/hybrid_otp_result.dart';
import 'package:app/core/auth/otp_auth_resolution.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

class AuthenticationRepository {
  AuthenticationRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  static final AuthenticationRepository instance = AuthenticationRepository();

  final FirebaseAuth _auth;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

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

  Future<HybridOtpVerificationResult> verifyHybridOtp({
    required String sessionId,
    required String otp,
  }) async {
    final callable = FirebaseFunctions.instance.httpsCallable(
      'verifyHybridOtp',
    );
    final response = await callable.call<Map<String, dynamic>>(
      <String, dynamic>{'sessionId': sessionId.trim(), 'otp': otp.trim()},
    );
    final data = Map<String, dynamic>.from(response.data);
    final customToken = (data['customToken'] as String? ?? '').trim();
    if (customToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'internal-error',
        message: 'The WhatsApp OTP response did not include a sign-in token.',
      );
    }
    return HybridOtpVerificationResult(
      customToken: customToken,
      phoneE164: (data['phoneE164'] as String? ?? '').trim(),
      message: (data['message'] as String?)?.trim().isNotEmpty == true
          ? (data['message'] as String).trim()
          : 'WhatsApp OTP verified successfully.',
    );
  }

  Future<UserCredential> signInWithCustomToken(String token) {
    return _auth.signInWithCustomToken(token);
  }

  PhoneAuthCredential createPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) {
    return PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
  }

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
    late final HttpsCallableResult<Map<String, dynamic>> response;
    try {
      response = await callable.call<Map<String, dynamic>>(request.toMap());
    } on FirebaseFunctionsException catch (error, stackTrace) {
      appDebugLog(
        '[PhoneAuth][finalizeOtpAuth] FirebaseFunctionsException '
        'code=${error.code} message=${error.message ?? "null"} details=${error.details}',
      );
      appDebugStack(
        label: '[PhoneAuth][finalizeOtpAuth] FirebaseFunctionsException',
        stackTrace: stackTrace,
        maxFrames: 12,
      );
      rethrow;
    } catch (error, stackTrace) {
      appDebugLog(
        '[PhoneAuth][finalizeOtpAuth] unexpected error '
        'type=${error.runtimeType} error=$error',
      );
      appDebugStack(
        label: '[PhoneAuth][finalizeOtpAuth] unexpected error',
        stackTrace: stackTrace,
        maxFrames: 12,
      );
      rethrow;
    }
    final data = Map<String, dynamic>.from(response.data);
    appDebugLog(
      '[PhoneAuth][finalizeOtpAuth] response '
      'status=${data['status']} uid=${data['uid']} '
      'hasCustomToken=${(data['customToken'] as String?)?.isNotEmpty == true} '
      'message=${data['message']}',
    );
    final resolution = OtpAuthResolution(
      status: parseOtpAuthResolutionStatus((data['status'] as String?) ?? ''),
      phoneE164: (data['phoneE164'] as String?) ?? request.phoneE164,
      uid: data['uid'] as String?,
      customToken: data['customToken'] as String?,
      message: data['message'] as String?,
    );

    if (resolution.requiresCustomToken) {
      appDebugLog(
        '[PhoneAuth][finalizeOtpAuth] signing in with custom token '
        'targetUid=${resolution.uid ?? "unknown"}',
      );
      await _auth.signInWithCustomToken(resolution.customToken!);
    }

    final shouldPreserveVerifiedPhoneSession =
        resolution.status == OtpAuthResolutionStatus.signinNoAccount &&
        request.allowProfileCompletion;
    if (!resolution.isSuccess && !shouldPreserveVerifiedPhoneSession) {
      await _cleanupOtpOnlySessionIfNeeded();
    }

    final resolvedUser = currentUser;
    if (resolution.isSuccess && resolvedUser == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Could not restore the authenticated account.',
      );
    }
    appDebugLog(
      '[PhoneAuth][finalizeOtpAuth] completed '
      'status=${resolution.status.name} resolvedUid=${resolvedUser?.uid ?? "null"}',
    );
    return resolution;
  }

  Future<void> _cleanupOtpOnlySessionIfNeeded() async {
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

  Future<void> discardCurrentPhoneAuthSession() {
    return _cleanupOtpOnlySessionIfNeeded();
  }

  Future<void> signOut() {
    return _signOutAndClearSession();
  }

  String _redactPhone(String phone) {
    final trimmed = phone.trim();
    if (trimmed.length <= 6) return trimmed;
    return '${trimmed.substring(0, 4)}***${trimmed.substring(trimmed.length - 2)}';
  }

  Future<void> _signOutAndClearSession() async {
    await LocalStorageService.instance.setHasCompletedHomeownerAuthSession(
      false,
    );
    await LocalStorageService.instance.setIsLoggedIn(false);
    await _auth.signOut();
  }
}
