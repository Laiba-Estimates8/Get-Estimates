import 'package:app/core/auth/otp_auth_resolution.dart';
import 'package:app/core/storage/local_storage_service.dart';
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
    final result = await _auth.signInWithCredential(credential);
    final user = result.user ?? currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Could not complete authentication.',
      );
    }
    return user;
  }

  Future<OtpAuthResolution> finalizeOtpAuth(
    OtpAuthFinalizeRequest request,
  ) async {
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
      await _cleanupOtpOnlySessionIfNeeded();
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

  Future<void> _signOutAndClearSession() async {
    await LocalStorageService.instance.setHasCompletedHomeownerAuthSession(
      false,
    );
    await LocalStorageService.instance.setIsLoggedIn(false);
    await _auth.signOut();
  }
}
