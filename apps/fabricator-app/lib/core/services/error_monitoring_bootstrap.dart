import 'dart:async' show unawaited;
import 'dart:ui';

import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

class ErrorMonitoringBootstrap {
  const ErrorMonitoringBootstrap._();

  static const _defaultApiUrl =
      'https://monitoring-backend-420021739984.us-central1.run.app';
  static const _defaultPlaceholderKey =
      'monitoring-sdk-default-key-change-in-production';
  static const _apiUrl = String.fromEnvironment(
    'ERROR_MONITORING_API_URL',
    defaultValue: _defaultApiUrl,
  );
  static const _apiKey = String.fromEnvironment('ERROR_MONITORING_API_KEY');

  static Future<void> initialize({required String appName}) async {
    if (_apiKey.isEmpty || _apiKey == _defaultPlaceholderKey) {
      debugPrint(
        '[ErrorMonitoringBootstrap] skipped: configure '
        'ERROR_MONITORING_API_KEY to enable reporting.',
      );
      return;
    }

    final packageInfo = await PackageInfo.fromPlatform();
    final version = packageInfo.buildNumber.isEmpty
        ? packageInfo.version
        : '${packageInfo.version}+${packageInfo.buildNumber}';

    await ErrorMonitoringService().init(
      apiUrl: _apiUrl,
      apiKey: _apiKey,
      appName: appName,
      appVersion: version,
    );

    final previousFlutterErrorHandler = FlutterError.onError;
    final previousPlatformErrorHandler = PlatformDispatcher.instance.onError;

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      unawaited(
        ErrorMonitoringService().logError(
          details.exceptionAsString(),
          error: details.exception,
          stackTrace: details.stack,
          severity: ErrorSeverity.high,
          errorType: 'FlutterError',
        ),
      );
      previousFlutterErrorHandler?.call(details);
    };

    PlatformDispatcher.instance.onError = (error, stackTrace) {
      unawaited(
        ErrorMonitoringService().logError(
          error.toString(),
          error: error,
          stackTrace: stackTrace,
          severity: ErrorSeverity.critical,
          errorType: 'UncaughtPlatformError',
        ),
      );
      return previousPlatformErrorHandler?.call(error, stackTrace) ?? false;
    };
  }
}
