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
    required String requestedRole,
    required bool allowProfileCompletion,
    String? fullName,
    String? city,
  });

  Future<void> signInWithCustomToken(String token);

  Future<void> signOut();
}
