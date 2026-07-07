import 'package:app/features/auth/domain/entities/phone_verification_completion.dart';
import 'package:app/features/auth/application/models/hybrid_otp_request_result.dart';
import 'package:app/features/auth/application/models/hybrid_otp_verification_result.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract class AuthSessionRepository {
  Stream<User?> get authStateChanges;

  User? get currentUser;

  Future<UserCredential> signInWithPhonePassword({
    required String tenDigitLocalPhone,
    required String password,
  });

  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    Duration timeout,
    required PhoneVerificationCompleted verificationCompleted,
    required PhoneVerificationFailed verificationFailed,
    required PhoneCodeSent codeSent,
    required PhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
    int? forceResendingToken,
  });

  PhoneAuthCredential createPhoneCredential({
    required String verificationId,
    required String smsCode,
  });

  Future<HybridOtpRequestResult> requestHybridOtp({
    required String phoneNumber,
    required String flow,
    required String requestedRole,
    String? displayName,
  });

  Future<HybridOtpVerificationResult> verifyHybridOtp({
    required String sessionId,
    required String otp,
    required String phoneNumber,
    required String flow,
    required bool allowProfileCompletion,
    String? fullName,
    String? city,
  });

  Future<UserCredential> signInWithCustomToken(String token);

  Future<PhoneVerificationCompletion> completePhoneVerification({
    required PhoneAuthCredential credential,
    required String phoneNumber,
    String? fullNameFromSignup,
    String? cityFromSignup,
    String? signUpPassword,
    bool linkCurrentUser,
    bool fallbackToSignInIfCurrentUserMissing,
  });

  Future<PhoneVerificationCompletion> finalizeVerifiedOtpSession({
    required String phoneNumber,
    String? fullNameFromSignup,
    String? cityFromSignup,
    String? signUpPassword,
  });

  Future<void> signOut();
}
