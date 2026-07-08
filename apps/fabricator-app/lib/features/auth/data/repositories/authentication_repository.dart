import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/features/auth/data/datasources/phone_signup_profile_sync.dart';
import 'package:app/features/auth/data/mappers/synthetic_auth_email.dart';
import 'package:app/features/auth/application/models/hybrid_otp_request_result.dart';
import 'package:app/features/auth/application/models/hybrid_otp_verification_result.dart';
import 'package:app/features/auth/domain/entities/phone_verification_completion.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthenticationRepository implements AuthSessionRepository {
  AuthenticationRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  static final AuthenticationRepository instance = AuthenticationRepository();

  final FirebaseAuth _auth;

  Future<void> _discardCurrentPhoneAuthSession() async {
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

  Future<PhoneVerificationCompletion> _finalizeCanonicalPhoneIdentity({
    required String phoneNumber,
    String? fullNameFromSignup,
    String? cityFromSignup,
  }) async {
    final traceId = FabricatorLogger.traceId('auth');
    final stopwatch = Stopwatch()..start();
    final callable = FirebaseFunctions.instance.httpsCallable(
      'resolveOtpAuthResult',
    );
    FabricatorLogger.info('http_request_start', {
      'method': 'callable',
      'endpoint': 'resolveOtpAuthResult',
      'feature': 'auth',
      'route': 'otp_verification',
      'traceId': traceId,
      'phone': phoneNumber,
    });
    try {
      final response = await callable.call<Map<String, dynamic>>(
        <String, dynamic>{
          'flow': 'signin',
          'phoneE164': phoneNumber.trim(),
          'requestedRole': 'fabricator',
          'allowProfileCompletion': true,
          'profileDraft': <String, dynamic>{
            'fullName': (fullNameFromSignup ?? '').trim(),
            'city': (cityFromSignup ?? '').trim(),
          },
        },
      );
      FabricatorLogger.info('http_response_success', {
        'method': 'callable',
        'endpoint': 'resolveOtpAuthResult',
        'feature': 'auth',
        'route': 'otp_verification',
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      });
      final data = Map<String, dynamic>.from(response.data);
      final status = (data['status'] as String? ?? '').trim();
      final customToken = (data['customToken'] as String? ?? '').trim();

      switch (status) {
        case 'signup_created':
          return const PhoneVerificationCompletion(hadExistingAccount: false);
        case 'signin_success':
        case 'legacy_migration_completed':
          if (status == 'legacy_migration_completed' &&
              customToken.isNotEmpty) {
            await _auth.signInWithCustomToken(customToken);
          }
          return const PhoneVerificationCompletion(hadExistingAccount: true);
        case 'phone_conflict':
        case 'signup_phone_exists':
          await _discardCurrentPhoneAuthSession();
          throw FirebaseAuthException(
            code: 'phone-conflict',
            message:
                'This phone number is already linked to another GetEstimates account. Please use the original account or contact support.',
          );
        case 'signin_no_account':
          throw FirebaseAuthException(
            code: 'no-current-user',
            message:
                'This phone session could not be finalized. Please try again.',
          );
        default:
          throw FirebaseAuthException(
            code: 'internal-error',
            message:
                data['message'] as String? ??
                'Could not finalize this phone sign-in.',
          );
      }
    } catch (error) {
      FabricatorLogger.error('http_response_error', {
        'method': 'callable',
        'endpoint': 'resolveOtpAuthResult',
        'feature': 'auth',
        'route': 'otp_verification',
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
  }

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  @override
  Future<UserCredential> signInWithPhonePassword({
    required String tenDigitLocalPhone,
    required String password,
  }) async {
    final traceId = FabricatorLogger.traceId('auth');
    final stopwatch = Stopwatch()..start();
    final email = syntheticEmailFromTenDigits(tenDigitLocalPhone);
    if (email.isEmpty) {
      throw FirebaseAuthException(
        code: 'invalid-phone-number',
        message: 'Invalid phone number format.',
      );
    }
    FabricatorLogger.info('auth_repository_write_start', {
      'feature': 'auth',
      'route': 'sign_in',
      'endpoint': 'FirebaseAuth.signInWithEmailAndPassword',
      'phone': tenDigitLocalPhone,
      'traceId': traceId,
    });
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      FabricatorLogger.info('auth_repository_write_success', {
        'feature': 'auth',
        'route': 'sign_in',
        'endpoint': 'FirebaseAuth.signInWithEmailAndPassword',
        'uid': credential.user?.uid,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      });
      return credential;
    } catch (error) {
      FabricatorLogger.error('auth_repository_write_error', {
        'feature': 'auth',
        'route': 'sign_in',
        'endpoint': 'FirebaseAuth.signInWithEmailAndPassword',
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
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
  Future<HybridOtpRequestResult> requestHybridOtp({
    required String phoneNumber,
    required String flow,
    required String requestedRole,
    String? displayName,
  }) async {
    final traceId = FabricatorLogger.traceId('auth');
    final stopwatch = Stopwatch()..start();
    final callable = FirebaseFunctions.instance.httpsCallable(
      'requestHybridOtp',
    );
    FabricatorLogger.info('http_request_start', {
      'method': 'callable',
      'endpoint': 'requestHybridOtp',
      'feature': 'auth',
      'route': 'phone_entry',
      'traceId': traceId,
      'phone': phoneNumber,
      'flow': flow,
      'requestedRole': requestedRole,
    });
    try {
      final response = await callable
          .call<Map<String, dynamic>>(<String, dynamic>{
            'phoneE164': phoneNumber.trim(),
            'flow': flow.trim(),
            'requestedRole': requestedRole.trim(),
            'displayName': (displayName ?? '').trim(),
          });
      FabricatorLogger.info('http_response_success', {
        'method': 'callable',
        'endpoint': 'requestHybridOtp',
        'feature': 'auth',
        'route': 'phone_entry',
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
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
    } catch (error) {
      FabricatorLogger.error('http_response_error', {
        'method': 'callable',
        'endpoint': 'requestHybridOtp',
        'feature': 'auth',
        'route': 'phone_entry',
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
  }

  @override
  Future<HybridOtpVerificationResult> verifyHybridOtp({
    required String sessionId,
    required String otp,
    required String phoneNumber,
    required String flow,
    required bool allowProfileCompletion,
    String? fullName,
    String? city,
  }) async {
    final traceId = FabricatorLogger.traceId('auth');
    final stopwatch = Stopwatch()..start();
    final callable = FirebaseFunctions.instance.httpsCallable(
      'verifyHybridOtp',
    );
    FabricatorLogger.info('http_request_start', {
      'method': 'callable',
      'endpoint': 'verifyHybridOtp',
      'feature': 'auth',
      'route': 'otp_verification',
      'traceId': traceId,
      'sessionId': sessionId,
      'otp': otp,
      'phone': phoneNumber,
      'flow': flow,
    });
    try {
      final response = await callable.call<Map<String, dynamic>>(
        <String, dynamic>{
          'sessionId': sessionId.trim(),
          'otp': otp.trim(),
          'phoneE164': phoneNumber.trim(),
          'requestedRole': 'fabricator',
          'flow': flow.trim(),
          if (allowProfileCompletion) 'allowProfileCompletion': true,
          'profileDraft': <String, dynamic>{
            'fullName': (fullName ?? '').trim(),
            'city': (city ?? '').trim(),
          },
        },
      );
      FabricatorLogger.info('http_response_success', {
        'method': 'callable',
        'endpoint': 'verifyHybridOtp',
        'feature': 'auth',
        'route': 'otp_verification',
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      });
      final data = Map<String, dynamic>.from(response.data);
      final customToken = (data['customToken'] as String?)?.trim();
      return HybridOtpVerificationResult(
        phoneE164: (data['phoneE164'] as String? ?? '').trim(),
        message: (data['message'] as String?)?.trim().isNotEmpty == true
            ? (data['message'] as String).trim()
            : 'WhatsApp OTP verified successfully.',
        status: (data['status'] as String? ?? '').trim(),
        customToken: customToken,
        uid: (data['uid'] as String?)?.trim(),
      );
    } catch (error) {
      FabricatorLogger.error('http_response_error', {
        'method': 'callable',
        'endpoint': 'verifyHybridOtp',
        'feature': 'auth',
        'route': 'otp_verification',
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
  }

  @override
  Future<UserCredential> signInWithCustomToken(String token) async {
    final traceId = FabricatorLogger.traceId('auth');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.info('auth_repository_write_start', {
      'feature': 'auth',
      'route': 'otp_verification',
      'endpoint': 'FirebaseAuth.signInWithCustomToken',
      'customToken': token,
      'traceId': traceId,
    });
    try {
      final credential = await _auth.signInWithCustomToken(token);
      FabricatorLogger.info('auth_repository_write_success', {
        'feature': 'auth',
        'route': 'otp_verification',
        'endpoint': 'FirebaseAuth.signInWithCustomToken',
        'uid': credential.user?.uid,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      });
      return credential;
    } catch (error) {
      FabricatorLogger.error('auth_repository_write_error', {
        'feature': 'auth',
        'route': 'otp_verification',
        'endpoint': 'FirebaseAuth.signInWithCustomToken',
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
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

    final completion = await _finalizeCanonicalPhoneIdentity(
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullNameFromSignup,
      cityFromSignup: cityFromSignup,
    );
    final resolvedUser = currentUser ?? user;
    await mergeFabricatorUserDocAfterPhoneSignIn(
      user: resolvedUser,
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullNameFromSignup,
      cityFromSignup: cityFromSignup,
    );
    await _ensurePasswordCredentialForPhone(
      user: resolvedUser,
      phoneNumber: phoneNumber,
      signUpPassword: signUpPassword,
    );
    return completion;
  }

  @override
  Future<PhoneVerificationCompletion> finalizeVerifiedOtpSession({
    required String phoneNumber,
    String? fullNameFromSignup,
    String? cityFromSignup,
    String? signUpPassword,
  }) async {
    final completion = await _finalizeCanonicalPhoneIdentity(
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullNameFromSignup,
      cityFromSignup: cityFromSignup,
    );
    final resolvedUser = currentUser;
    if (resolvedUser == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Could not restore the authenticated account.',
      );
    }
    await mergeFabricatorUserDocAfterPhoneSignIn(
      user: resolvedUser,
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullNameFromSignup,
      cityFromSignup: cityFromSignup,
    );
    await _ensurePasswordCredentialForPhone(
      user: resolvedUser,
      phoneNumber: phoneNumber,
      signUpPassword: signUpPassword,
    );
    return completion;
  }

  @override
  Future<void> signOut() async {
    final traceId = FabricatorLogger.traceId('auth');
    final stopwatch = Stopwatch()..start();
    final uid = currentUser?.uid;
    FabricatorLogger.info('auth_repository_write_start', {
      'feature': 'auth',
      'route': 'profile',
      'endpoint': 'FirebaseAuth.signOut',
      'uid': uid,
      'traceId': traceId,
    });
    try {
      await _auth.signOut();
      FabricatorLogger.info('auth_repository_write_success', {
        'feature': 'auth',
        'route': 'profile',
        'endpoint': 'FirebaseAuth.signOut',
        'uid': uid,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      });
    } catch (error) {
      FabricatorLogger.error('auth_repository_write_error', {
        'feature': 'auth',
        'route': 'profile',
        'endpoint': 'FirebaseAuth.signOut',
        'uid': uid,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
  }
}
