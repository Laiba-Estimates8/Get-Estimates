import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/auth/data/mappers/homeowner_otp_exception_mapper.dart';
import 'package:app/features/auth/domain/models/hybrid_otp_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_failure.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeownerAuthRepositoryImpl implements HomeownerAuthRepository {
  HomeownerAuthRepositoryImpl({FirebaseAuth? auth, FirebaseAppCheck? appCheck})
    : _auth = auth ?? FirebaseAuth.instance,
      _appCheck = appCheck ?? FirebaseAppCheck.instance;

  static const String _feature = 'auth';
  static const String _route = 'homeowner_auth_repository';
  final FirebaseAuth _auth;
  final FirebaseAppCheck _appCheck;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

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
    String preferredChannel = 'whatsapp',
  }) async {
    final traceId = HomeownerLogger.ensureTraceId('auth');
    final stopwatch = Stopwatch()..start();
    HomeownerLogger.httpRequestStart(
      feature: _feature,
      route: _route,
      endpoint: 'requestHybridOtp',
      uid: currentUser?.uid,
      traceId: traceId,
      fields: {
        'flow': flow.trim(),
        'requestedRole': requestedRole.trim(),
        'preferredChannel': preferredChannel.trim(),
        'phone': HomeownerLogger.redactPhone(phoneNumber),
      },
    );
    final callable = FirebaseFunctions.instance.httpsCallable(
      'requestHybridOtp',
    );
    try {
      final response = await _callOtpCallable(
        endpoint: 'requestHybridOtp',
        call: () => callable.call<Map<String, dynamic>>(<String, dynamic>{
          'phoneE164': phoneNumber.trim(),
          'flow': flow.trim(),
          'requestedRole': requestedRole.trim(),
          'displayName': (displayName ?? '').trim(),
          'preferredChannel': preferredChannel.trim(),
        }),
      );
      final data = Map<String, dynamic>.from(response.data);
      final result = HybridOtpRequestResult(
        channel: (data['channel'] as String? ?? 'whatsapp').trim(),
        cooldownSeconds: (data['cooldownSeconds'] as num?)?.toInt() ?? 60,
        resendAttempt: (data['resendAttempt'] as num?)?.toInt() ?? 1,
        message: (data['message'] as String?)?.trim().isNotEmpty == true
            ? (data['message'] as String).trim()
            : 'OTP request started.',
        sessionId: (data['sessionId'] as String?)?.trim(),
      );
      HomeownerLogger.httpResponseSuccess(
        feature: _feature,
        route: _route,
        endpoint: 'requestHybridOtp',
        uid: currentUser?.uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        fields: {
          'channel': result.channel,
          'cooldownSeconds': result.cooldownSeconds,
          'resendAttempt': result.resendAttempt,
        },
      );
      return result;
    } catch (error, stackTrace) {
      final mapped = mapHomeownerOtpException(
        error,
        endpoint: 'requestHybridOtp',
      );
      HomeownerLogger.httpResponseError(
        feature: _feature,
        route: _route,
        endpoint: 'requestHybridOtp',
        uid: currentUser?.uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        error: mapped,
        errorCode: mapped.code,
        stackTrace: stackTrace,
        fields: {
          'flow': flow.trim(),
          'requestedRole': requestedRole.trim(),
          'preferredChannel': preferredChannel.trim(),
          'phone': HomeownerLogger.redactPhone(phoneNumber),
        },
      );
      throw mapped;
    }
  }

  @override
  Future<HybridOtpVerificationResult> verifyHybridOtp({
    required String sessionId,
    required String otp,
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
  }) async {
    final traceId = HomeownerLogger.ensureTraceId('auth');
    final stopwatch = Stopwatch()..start();
    HomeownerLogger.httpRequestStart(
      feature: _feature,
      route: _route,
      endpoint: 'verifyHybridOtp',
      uid: currentUser?.uid,
      traceId: traceId,
      fields: {
        'flow': flow.value,
        'allowProfileCompletion': allowProfileCompletion,
        'channel': 'whatsapp',
        'phone': HomeownerLogger.redactPhone(phoneNumber),
        'otpLength': otp.trim().length,
      },
    );
    final callable = FirebaseFunctions.instance.httpsCallable(
      'verifyHybridOtp',
    );
    try {
      final response = await _callOtpCallable(
        endpoint: 'verifyHybridOtp',
        call: () => callable.call<Map<String, dynamic>>(<String, dynamic>{
          'sessionId': sessionId.trim(),
          'otp': otp.trim(),
          'phoneE164': phoneNumber.trim(),
          'requestedRole': 'homeOwner',
          'flow': flow.value,
          if (allowProfileCompletion) 'allowProfileCompletion': true,
          'profileDraft': <String, dynamic>{
            'fullName': fullName.trim(),
            'city': city.trim(),
          },
        }),
      );
      final data = Map<String, dynamic>.from(response.data);
      final customToken = (data['customToken'] as String?)?.trim();
      final statusRaw = (data['status'] as String? ?? '').trim();
      OtpAuthResolution? resolution;
      if (statusRaw.isNotEmpty) {
        resolution = OtpAuthResolution(
          status: parseOtpAuthResolutionStatus(statusRaw),
          phoneE164: (data['phoneE164'] as String? ?? phoneNumber).trim(),
          uid: (data['uid'] as String?)?.trim(),
          customToken: customToken,
          message: (data['message'] as String?)?.trim(),
        );
      }
      final result = HybridOtpVerificationResult(
        phoneE164: (data['phoneE164'] as String? ?? '').trim(),
        message: (data['message'] as String?)?.trim().isNotEmpty == true
            ? (data['message'] as String).trim()
            : 'WhatsApp OTP verified successfully.',
        customToken: customToken,
        resolution: resolution,
      );
      HomeownerLogger.httpResponseSuccess(
        feature: _feature,
        route: _route,
        endpoint: 'verifyHybridOtp',
        uid: currentUser?.uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        fields: {
          'status': resolution?.status.name,
          'hasCustomToken': customToken != null && customToken.isNotEmpty,
        },
      );
      return result;
    } catch (error, stackTrace) {
      final mapped = mapHomeownerOtpException(
        error,
        endpoint: 'verifyHybridOtp',
      );
      HomeownerLogger.httpResponseError(
        feature: _feature,
        route: _route,
        endpoint: 'verifyHybridOtp',
        uid: currentUser?.uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        error: mapped,
        errorCode: mapped.code,
        stackTrace: stackTrace,
        fields: {
          'flow': flow.value,
          'allowProfileCompletion': allowProfileCompletion,
          'phone': HomeownerLogger.redactPhone(phoneNumber),
        },
      );
      throw mapped;
    }
  }

  Future<HttpsCallableResult<Map<String, dynamic>>> _callOtpCallable({
    required String endpoint,
    required Future<HttpsCallableResult<Map<String, dynamic>>> Function() call,
  }) async {
    try {
      return await call();
    } catch (error) {
      final mapped = mapHomeownerOtpException(error, endpoint: endpoint);
      if (mapped.reason != HomeownerOtpFailureReason.appCheckRejected) {
        throw mapped;
      }

      // App Check installations can rotate tokens after reinstall or emulator
      // reset. Refresh once, then retry exactly once to avoid request loops.
      try {
        await _appCheck.getToken(true);
      } catch (_) {
        // The retried callable remains the source of the user-facing result.
      }
      try {
        return await call();
      } catch (retryError) {
        throw mapHomeownerOtpException(retryError, endpoint: endpoint);
      }
    }
  }

  @override
  Future<UserCredential> signInWithCustomToken(String token) {
    return _auth.signInWithCustomToken(token);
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

  @override
  Future<User> signInWithPhoneCredential(PhoneAuthCredential credential) async {
    final traceId = HomeownerLogger.ensureTraceId('auth');
    final stopwatch = Stopwatch()..start();
    HomeownerLogger.repositoryWriteStart(
      feature: _feature,
      route: _route,
      operation: 'signInWithPhoneCredential',
      uid: currentUser?.uid,
      traceId: traceId,
      fields: {
        'verificationIdLength': credential.verificationId?.length ?? 0,
        'smsCodeLength': credential.smsCode?.length ?? 0,
      },
    );
    try {
      final result = await _auth.signInWithCredential(credential);
      final user = result.user ?? currentUser;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Could not complete authentication.',
        );
      }
      HomeownerLogger.repositoryWriteSuccess(
        feature: _feature,
        route: _route,
        operation: 'signInWithPhoneCredential',
        uid: user.uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        fields: {
          'providers': user.providerData.map((p) => p.providerId).toList(),
        },
      );
      return user;
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: _feature,
        route: _route,
        operation: 'signInWithPhoneCredential',
        uid: currentUser?.uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        error: error,
        stackTrace: stackTrace,
        fields: {'errorCode': _errorCodeOf(error)},
      );
      throw mapHomeownerOtpException(
        error,
        endpoint: 'signInWithPhoneCredential',
      );
    }
  }

  @override
  Future<OtpAuthResolution> finalizeOtpAuth(
    OtpAuthFinalizeRequest request,
  ) async {
    final traceId = HomeownerLogger.ensureTraceId('auth');
    final stopwatch = Stopwatch()..start();
    HomeownerLogger.httpRequestStart(
      feature: _feature,
      route: _route,
      endpoint: 'resolveOtpAuthResult',
      uid: currentUser?.uid,
      traceId: traceId,
      fields: {
        'flow': request.flow.value,
        'phone': _redactPhone(request.phoneE164),
        'allowProfileCompletion': request.allowProfileCompletion,
        'hasSignupDraft': request.signupDraft != null,
      },
    );
    final callable = FirebaseFunctions.instance.httpsCallable(
      'resolveOtpAuthResult',
    );
    try {
      final response = await callable.call<Map<String, dynamic>>(
        request.toMap(),
      );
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
        await discardCurrentPhoneAuthSession();
      }

      final resolvedUser = currentUser;
      if (resolution.isSuccess && resolvedUser == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Could not restore the authenticated account.',
        );
      }

      if (resolvedUser != null) {
        final fullName = request.signupDraft?.fullName.trim() ?? '';
        final city = request.signupDraft?.city.trim() ?? '';
        if (fullName.isNotEmpty) {
          await resolvedUser.updateDisplayName(fullName);
        }
        await _firestore.collection('users').doc(resolvedUser.uid).set({
          if (fullName.isNotEmpty) ...{'fullName': fullName, 'name': fullName},
          if (city.isNotEmpty) 'city': city,
          'phoneE164': request.phoneE164,
          'phoneNumber': request.phoneE164,
          'phone': request.phoneE164,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        await HomeownerAuthSessionUseCase.instance.synchronizeWithCurrentUser();
      }
      HomeownerLogger.httpResponseSuccess(
        feature: _feature,
        route: _route,
        endpoint: 'resolveOtpAuthResult',
        uid: resolvedUser?.uid ?? currentUser?.uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        fields: {
          'status': resolution.status.name,
          'resolvedUid': resolution.uid,
          'requiresCustomToken': resolution.requiresCustomToken,
          'preservedVerifiedPhoneSession': shouldPreserveVerifiedPhoneSession,
        },
      );
      return resolution;
    } catch (error, stackTrace) {
      HomeownerLogger.httpResponseError(
        feature: _feature,
        route: _route,
        endpoint: 'resolveOtpAuthResult',
        uid: currentUser?.uid,
        traceId: traceId,
        durationMs: stopwatch.elapsedMilliseconds,
        error: error,
        errorCode: _errorCodeOf(error),
        stackTrace: stackTrace,
        fields: {
          'flow': request.flow.value,
          'phone': _redactPhone(request.phoneE164),
          'allowProfileCompletion': request.allowProfileCompletion,
          'hasSignupDraft': request.signupDraft != null,
        },
      );
      rethrow;
    }
  }

  @override
  Future<void> discardCurrentPhoneAuthSession() async {
    final traceId = HomeownerLogger.ensureTraceId('auth');
    final stopwatch = Stopwatch()..start();
    final previousUid = currentUser?.uid;
    HomeownerLogger.repositoryWriteStart(
      feature: _feature,
      route: _route,
      operation: 'discardCurrentPhoneAuthSession',
      uid: previousUid,
      traceId: traceId,
    );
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
    HomeownerLogger.repositoryWriteSuccess(
      feature: _feature,
      route: _route,
      operation: 'discardCurrentPhoneAuthSession',
      uid: previousUid,
      traceId: traceId,
      durationMs: stopwatch.elapsedMilliseconds,
      fields: {'hadCurrentUser': true},
    );
  }

  @override
  Future<void> signOut() async {
    final traceId = HomeownerLogger.ensureTraceId('auth');
    final stopwatch = Stopwatch()..start();
    final previousUid = currentUser?.uid;
    HomeownerLogger.repositoryWriteStart(
      feature: _feature,
      route: _route,
      operation: 'signOut',
      uid: previousUid,
      traceId: traceId,
    );
    await LocalStorageService.instance.setHasCompletedHomeownerAuthSession(
      false,
    );
    await LocalStorageService.instance.setIsLoggedIn(false);
    await _auth.signOut();
    HomeownerLogger.repositoryWriteSuccess(
      feature: _feature,
      route: _route,
      operation: 'signOut',
      uid: previousUid,
      traceId: traceId,
      durationMs: stopwatch.elapsedMilliseconds,
    );
  }

  String _redactPhone(String phone) {
    final trimmed = phone.trim();
    if (trimmed.length <= 6) return trimmed;
    return '${trimmed.substring(0, 4)}***${trimmed.substring(trimmed.length - 2)}';
  }

  String? _errorCodeOf(Object error) {
    final dynamic value = error;
    try {
      return value.code?.toString();
    } catch (_) {
      return null;
    }
  }
}
