import 'package:app/features/auth/domain/models/hybrid_otp_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract class HomeownerAuthRepository {
  Stream<User?> get authStateChanges;

  User? get currentUser;

  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    Duration timeout,
    required PhoneVerificationCompleted verificationCompleted,
    required PhoneVerificationFailed verificationFailed,
    required PhoneCodeSent codeSent,
    required PhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
    int? forceResendingToken,
  });

  Future<HybridOtpRequestResult> requestHybridOtp({
    required String phoneNumber,
    required String flow,
    required String requestedRole,
    String? displayName,
    String preferredChannel,
  });

  Future<HybridOtpVerificationResult> verifyHybridOtp({
    required String sessionId,
    required String otp,
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
  });

  Future<UserCredential> signInWithCustomToken(String token);

  PhoneAuthCredential createPhoneCredential({
    required String verificationId,
    required String smsCode,
  });

  Future<User> signInWithPhoneCredential(PhoneAuthCredential credential);

  Future<OtpAuthResolution> finalizeOtpAuth(OtpAuthFinalizeRequest request);

  Future<void> discardCurrentPhoneAuthSession();

  Future<void> signOut();
}
