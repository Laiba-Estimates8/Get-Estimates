import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/services/fabricator_notification_service.dart';
import 'package:app/features/auth/data/datasources/phone_signup_profile_sync.dart';
import 'package:app/features/auth/data/mappers/synthetic_auth_email.dart';
import 'package:app/features/auth/application/models/hybrid_otp_request_result.dart';
import 'package:app/features/auth/application/models/hybrid_otp_verification_result.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/phone_verification_completion.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthenticationRepository implements AuthSessionRepository {
  AuthenticationRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  static final AuthenticationRepository instance = AuthenticationRepository();

  final FirebaseAuth _auth;

  Future<void> _discardCurrentPhoneAuthSession() async {
    final user = _auth.currentUser;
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
    FabricatorLogger.httpRequestStart(
      feature: 'auth',
      route: 'otp_verification',
      endpoint: 'resolveOtpAuthResult',
      traceId: traceId,
      fields: {'phone': phoneNumber},
    );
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
      FabricatorLogger.httpResponseSuccess(
        feature: 'auth',
        route: 'otp_verification',
        endpoint: 'resolveOtpAuthResult',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
      );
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
      FabricatorLogger.httpResponseError(
        feature: 'auth',
        route: 'otp_verification',
        endpoint: 'resolveOtpAuthResult',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
      rethrow;
    }
  }

  @override
  Stream<AuthSessionUser?> get authStateChanges => _auth.authStateChanges().map(
    (user) => user == null ? null : _mapSessionUser(user),
  );

  @override
  AuthSessionUser? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : _mapSessionUser(user);
  }

  static AuthSessionUser _mapSessionUser(User user) => AuthSessionUser(
    uid: user.uid,
    providerIds: user.providerData
        .map((provider) => provider.providerId)
        .toList(growable: false),
  );

  @override
  Future<void> signInWithPhonePassword({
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
    FabricatorLogger.repositoryWriteStart(
      feature: 'auth',
      route: 'sign_in',
      operation: 'signInWithPhonePassword',
      traceId: traceId,
      fields: {
        'endpoint': 'FirebaseAuth.signInWithEmailAndPassword',
        'phone': tenDigitLocalPhone,
      },
    );
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      FabricatorLogger.repositoryWriteSuccess(
        feature: 'auth',
        route: 'sign_in',
        operation: 'signInWithPhonePassword',
        uid: credential.user?.uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        fields: {'endpoint': 'FirebaseAuth.signInWithEmailAndPassword'},
      );
      return;
    } catch (error) {
      FabricatorLogger.repositoryWriteError(
        feature: 'auth',
        route: 'sign_in',
        operation: 'signInWithPhonePassword',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
        fields: {'endpoint': 'FirebaseAuth.signInWithEmailAndPassword'},
      );
      rethrow;
    }
  }

  @override
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    Duration timeout = const Duration(seconds: 60),
    required AuthPhoneVerificationCompleted verificationCompleted,
    required AuthPhoneVerificationFailed verificationFailed,
    required AuthPhoneCodeSent codeSent,
    required AuthPhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
    int? forceResendingToken,
  }) {
    return _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: timeout,
      verificationCompleted: (credential) =>
          verificationCompleted(AuthPhoneCredential(credential)),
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
    FabricatorLogger.httpRequestStart(
      feature: 'auth',
      route: 'phone_entry',
      endpoint: 'requestHybridOtp',
      traceId: traceId,
      fields: {
        'phone': phoneNumber,
        'flow': flow,
        'requestedRole': requestedRole,
      },
    );
    try {
      final response = await callable
          .call<Map<String, dynamic>>(<String, dynamic>{
            'phoneE164': phoneNumber.trim(),
            'flow': flow.trim(),
            'requestedRole': requestedRole.trim(),
            'displayName': (displayName ?? '').trim(),
          });
      FabricatorLogger.httpResponseSuccess(
        feature: 'auth',
        route: 'phone_entry',
        endpoint: 'requestHybridOtp',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
      );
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
      FabricatorLogger.httpResponseError(
        feature: 'auth',
        route: 'phone_entry',
        endpoint: 'requestHybridOtp',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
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
    FabricatorLogger.httpRequestStart(
      feature: 'auth',
      route: 'otp_verification',
      endpoint: 'verifyHybridOtp',
      traceId: traceId,
      fields: {
        'sessionId': sessionId,
        'otp': otp,
        'phone': phoneNumber,
        'flow': flow,
      },
    );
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
      FabricatorLogger.httpResponseSuccess(
        feature: 'auth',
        route: 'otp_verification',
        endpoint: 'verifyHybridOtp',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
      );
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
      FabricatorLogger.httpResponseError(
        feature: 'auth',
        route: 'otp_verification',
        endpoint: 'verifyHybridOtp',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
      rethrow;
    }
  }

  @override
  Future<void> signInWithCustomToken(String token) async {
    final traceId = FabricatorLogger.traceId('auth');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryWriteStart(
      feature: 'auth',
      route: 'otp_verification',
      operation: 'signInWithCustomToken',
      traceId: traceId,
      fields: {
        'endpoint': 'FirebaseAuth.signInWithCustomToken',
        'customToken': token,
      },
    );
    try {
      final credential = await _auth.signInWithCustomToken(token);
      FabricatorLogger.repositoryWriteSuccess(
        feature: 'auth',
        route: 'otp_verification',
        operation: 'signInWithCustomToken',
        uid: credential.user?.uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        fields: {'endpoint': 'FirebaseAuth.signInWithCustomToken'},
      );
      return;
    } catch (error) {
      FabricatorLogger.repositoryWriteError(
        feature: 'auth',
        route: 'otp_verification',
        operation: 'signInWithCustomToken',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
        fields: {'endpoint': 'FirebaseAuth.signInWithCustomToken'},
      );
      rethrow;
    }
  }

  @override
  AuthPhoneCredential createPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) {
    return AuthPhoneCredential(
      PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      ),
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
    required AuthPhoneCredential credential,
    required String phoneNumber,
    String? fullNameFromSignup,
    String? cityFromSignup,
    String? signUpPassword,
    bool linkCurrentUser = false,
    bool fallbackToSignInIfCurrentUserMissing = false,
  }) async {
    final firebaseCredential = credential.nativeCredential;
    if (firebaseCredential is! PhoneAuthCredential) {
      throw StateError('Unsupported phone credential.');
    }
    User? user = _auth.currentUser;
    if (linkCurrentUser) {
      if (user != null) {
        await user.linkWithCredential(firebaseCredential);
        user = _auth.currentUser ?? user;
      } else if (fallbackToSignInIfCurrentUserMissing) {
        final result = await _auth.signInWithCredential(firebaseCredential);
        user = result.user;
      } else {
        throw FirebaseAuthException(
          code: 'no-current-user',
          message: 'Session expired.',
        );
      }
    } else {
      final result = await _auth.signInWithCredential(firebaseCredential);
      user = result.user;
    }

    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Could not complete authentication.',
      );
    }

    // Architect authentication is intentionally Firebase-native. The shared
    // canonical resolver is Fabricator-specific and can reject an Architect
    // test OTP after Firebase has already accepted the credential. The UID
    // created by signInWithCredential is sufficient; the profile sync below
    // creates/updates users/{uid} with role=architect and the router handles
    // verification or the approved Architect workspace.
    final isArchitect =
        LocalStorageService.instance.selectedAuthRole == 'architect';
    final completion = isArchitect
        ? const PhoneVerificationCompletion(hadExistingAccount: false)
        : await _finalizeCanonicalPhoneIdentity(
            phoneNumber: phoneNumber,
            fullNameFromSignup: fullNameFromSignup,
            cityFromSignup: cityFromSignup,
          );
    final resolvedUser = _auth.currentUser ?? user;
    await mergeFabricatorUserDocAfterPhoneSignIn(
      user: resolvedUser,
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullNameFromSignup,
      cityFromSignup: cityFromSignup,
    );
    // Architect accounts are authenticated by Firebase Phone Auth only. The
    // synthetic email/password link is a legacy Fabricator compatibility
    // step and can fail for Firebase test-phone users, even after the phone
    // credential has been accepted successfully.
    if (!isArchitect) {
      await _ensurePasswordCredentialForPhone(
        user: resolvedUser,
        phoneNumber: phoneNumber,
        signUpPassword: signUpPassword,
      );
    }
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
    final resolvedUser = _auth.currentUser;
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
    final uid = _auth.currentUser?.uid;
    FabricatorLogger.repositoryWriteStart(
      feature: 'auth',
      route: 'profile',
      operation: 'signOut',
      uid: uid,
      traceId: traceId,
      fields: {'endpoint': 'FirebaseAuth.signOut'},
    );
    try {
      await FabricatorNotificationService.instance.removeCurrentDeviceToken();
      await _auth.signOut();
      FabricatorLogger.repositoryWriteSuccess(
        feature: 'auth',
        route: 'profile',
        operation: 'signOut',
        uid: uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        fields: {'endpoint': 'FirebaseAuth.signOut'},
      );
    } catch (error) {
      FabricatorLogger.repositoryWriteError(
        feature: 'auth',
        route: 'profile',
        operation: 'signOut',
        uid: uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
        fields: {'endpoint': 'FirebaseAuth.signOut'},
      );
      rethrow;
    }
  }
}
