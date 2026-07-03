import 'package:app/features/auth/data/datasources/phone_signup_profile_sync.dart';
import 'package:app/features/auth/data/mappers/synthetic_auth_email.dart';
import 'package:app/features/auth/domain/entities/phone_verification_completion.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthenticationRepository implements AuthSessionRepository {
  AuthenticationRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  static final AuthenticationRepository instance = AuthenticationRepository();

  final FirebaseAuth _auth;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  @override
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

  @override
  Future<PhoneVerificationCompletion> completePhoneVerification({
    required PhoneAuthCredential credential,
    required String phoneNumber,
    String? fullNameFromSignup,
    String? cityFromSignup,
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

    final existingDoc = await _didExistingUserDocExist(user.uid);
    await mergeFabricatorUserDocAfterPhoneSignIn(
      user: user,
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullNameFromSignup,
      cityFromSignup: cityFromSignup,
    );
    await _ensurePasswordCredentialForPhone(
      user: currentUser ?? user,
      phoneNumber: phoneNumber,
      signUpPassword: signUpPassword,
    );
    return PhoneVerificationCompletion(hadExistingAccount: existingDoc);
  }

  Future<bool> _didExistingUserDocExist(String uid) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    return snapshot.exists;
  }

  @override
  Future<void> signOut() {
    return _auth.signOut();
  }
}
