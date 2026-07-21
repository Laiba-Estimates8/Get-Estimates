import 'package:app/features/auth/domain/entities/phone_verification_completion.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:app/features/auth/application/models/hybrid_otp_request_result.dart';
import 'package:app/features/auth/application/models/hybrid_otp_verification_result.dart';

abstract class AuthSessionRepository {
  Stream<AuthSessionUser?> get authStateChanges;

  AuthSessionUser? get currentUser;

  Future<void> signInWithPhonePassword({
    required String tenDigitLocalPhone,
    required String password,
  });

  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    Duration timeout,
    required AuthPhoneVerificationCompleted verificationCompleted,
    required AuthPhoneVerificationFailed verificationFailed,
    required AuthPhoneCodeSent codeSent,
    required AuthPhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
    int? forceResendingToken,
  });

  AuthPhoneCredential createPhoneCredential({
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

  Future<void> signInWithCustomToken(String token);

  Future<PhoneVerificationCompletion> completePhoneVerification({
    required AuthPhoneCredential credential,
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
