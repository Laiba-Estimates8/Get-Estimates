import 'package:app/features/auth/data/datasources/phone_signup_profile_sync.dart';
import 'package:app/features/auth/data/mappers/synthetic_auth_email.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthenticationRepository {
  AuthenticationRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  static final AuthenticationRepository instance = AuthenticationRepository();

  final FirebaseAuth _auth;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInWithPhonePassword({
    required String tenDigitLocalPhone,
    required String password,
  }) {
    final email = syntheticEmailFromTenDigits(tenDigitLocalPhone);
    if (email.isEmpty) {
      throw FirebaseAuthException(
        code: 'invalid-phone-number',
        message: 'Invalid phone number format.',
      );
    }
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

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

  Future<void> _ensurePasswordCredentialForPhone({
    required User user,
    required String phoneNumber,
    String? signUpPassword,
  }) async {
    final password = (signUpPassword ?? '').trim();
    if (password.isEmpty) return;
    final hasPasswordProvider = user.providerData.any(
      (provider) => provider.providerId == 'password',
    );
    if (hasPasswordProvider) return;

    var digits = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('92') && digits.length >= 12) {
      digits = digits.substring(2);
    }
    if (digits.length > 10) {
      digits = digits.substring(digits.length - 10);
    }
    final email = syntheticEmailFromTenDigits(digits);
    if (email.isEmpty) return;

    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );
    await user.linkWithCredential(credential);
  }

  Future<User> completePhoneVerification({
    required PhoneAuthCredential credential,
    required String phoneNumber,
    String? fullNameFromSignup,
    String? signUpPassword,
    bool linkCurrentUser = false,
    bool fallbackToSignInIfCurrentUserMissing = false,
  }) async {
    User? user = currentUser;
    if (linkCurrentUser) {
      if (user != null) {
        await user.linkWithCredential(credential);
        user = currentUser ?? user;
      } else if (fallbackToSignInIfCurrentUserMissing) {
        final result = await _auth.signInWithCredential(credential);
        user = result.user;
      } else {
        throw FirebaseAuthException(
          code: 'no-current-user',
          message: 'Session expired.',
        );
      }
    } else {
      final result = await _auth.signInWithCredential(credential);
      user = result.user;
    }

    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Could not complete authentication.',
      );
    }

    await mergeFabricatorUserDocAfterPhoneSignIn(
      user: user,
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullNameFromSignup,
    );
    await _ensurePasswordCredentialForPhone(
      user: currentUser ?? user,
      phoneNumber: phoneNumber,
      signUpPassword: signUpPassword,
    );
    return currentUser ?? user;
  }

  Future<void> signOut() {
    return _auth.signOut();
  }
}

