import 'dart:async';

import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';

class FirebaseAppCheckService {
  FirebaseAppCheckService({FirebaseAppCheck? appCheck})
    : _appCheck = appCheck ?? FirebaseAppCheck.instance;

  static final FirebaseAppCheckService instance = FirebaseAppCheckService();

  final FirebaseAppCheck _appCheck;

  Future<void> ensureToken({bool forceRefresh = false}) async {
    if (Firebase.apps.isEmpty) {
      throw const OtpAuthException(
        reason: OtpAuthFailureReason.appCheckRejected,
        code: 'firebase-not-initialized',
      );
    }

    try {
      final token = await _appCheck
          .getToken(forceRefresh)
          .timeout(const Duration(seconds: 8));
      if (token == null || token.isEmpty) {
        throw const OtpAuthException(
          reason: OtpAuthFailureReason.appCheckRejected,
          code: 'app-check-token-unavailable',
        );
      }
    } on OtpAuthException {
      rethrow;
    } on TimeoutException catch (error) {
      throw OtpAuthException(
        reason: OtpAuthFailureReason.network,
        code: 'app-check-timeout',
        cause: error,
      );
    } catch (error) {
      throw OtpAuthException(
        reason: OtpAuthFailureReason.appCheckRejected,
        code: 'app-check-unavailable',
        cause: error,
      );
    }
  }
}
