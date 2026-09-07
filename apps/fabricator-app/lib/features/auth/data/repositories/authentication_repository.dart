import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/services/firebase_app_check_service.dart';
import 'package:app/features/notifications/data/services/fabricator_notification_service.dart';
import 'package:app/features/auth/data/mappers/synthetic_auth_email.dart';
import 'package:app/features/auth/application/models/hybrid_otp_request_result.dart';
import 'package:app/features/auth/application/models/hybrid_otp_verification_result.dart';
import 'package:app/features/auth/data/mappers/otp_auth_exception_mapper.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthenticationRepository implements AuthSessionRepository {
  AuthenticationRepository({
    FirebaseAuth? auth,
    FirebaseAppCheckService? appCheckService,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _appCheckService = appCheckService ?? FirebaseAppCheckService.instance;

  static final AuthenticationRepository instance = AuthenticationRepository();

  final FirebaseAuth _auth;
  final FirebaseAppCheckService _appCheckService;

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
      final response = await _callWithAppCheckRetry(
        endpoint: 'requestHybridOtp',
        call: () => callable.call<Map<String, dynamic>>(<String, dynamic>{
          'phoneE164': phoneNumber.trim(),
          'flow': flow.trim(),
          'requestedRole': requestedRole.trim(),
          'displayName': (displayName ?? '').trim(),
        }),
      );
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
      final mapped = mapOtpAuthException(error, endpoint: 'requestHybridOtp');
      FabricatorLogger.httpResponseError(
        feature: 'auth',
        route: 'phone_entry',
        endpoint: 'requestHybridOtp',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: mapped,
      );
      throw mapped;
    }
  }

  @override
  Future<HybridOtpVerificationResult> verifyHybridOtp({
    required String sessionId,
    required String otp,
    required String phoneNumber,
    required String flow,
    required String requestedRole,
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
        'requestedRole': requestedRole,
      },
    );
    try {
      final response = await _callWithAppCheckRetry(
        endpoint: 'verifyHybridOtp',
        call: () => callable.call<Map<String, dynamic>>(<String, dynamic>{
          'sessionId': sessionId.trim(),
          'otp': otp.trim(),
          'phoneE164': phoneNumber.trim(),
          'requestedRole': requestedRole.trim(),
          'flow': flow.trim(),
          if (allowProfileCompletion) 'allowProfileCompletion': true,
          'profileDraft': <String, dynamic>{
            'fullName': (fullName ?? '').trim(),
            'city': (city ?? '').trim(),
          },
        }),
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
      final mapped = mapOtpAuthException(error, endpoint: 'verifyHybridOtp');
      FabricatorLogger.httpResponseError(
        feature: 'auth',
        route: 'otp_verification',
        endpoint: 'verifyHybridOtp',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: mapped,
      );
      throw mapped;
    }
  }

  Future<T> _callWithAppCheckRetry<T>({
    required String endpoint,
    required Future<T> Function() call,
  }) async {
    var forceRefresh = false;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await _appCheckService.ensureToken(forceRefresh: forceRefresh);
        return await call();
      } catch (error) {
        final mapped = mapOtpAuthException(error, endpoint: endpoint);
        if (attempt == 0 &&
            mapped.reason == OtpAuthFailureReason.appCheckRejected) {
          forceRefresh = true;
          continue;
        }
        throw mapped;
      }
    }
    throw const OtpAuthException(
      reason: OtpAuthFailureReason.appCheckRejected,
      code: 'app-check-retry-exhausted',
    );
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
