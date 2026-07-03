import 'dart:async' show unawaited;
import 'dart:ui';

import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

class ErrorMonitoringBootstrap {
  const ErrorMonitoringBootstrap._();

  static Future<void> initialize({required String appName}) async {
    final packageInfo = await PackageInfo.fromPlatform();
    final version = packageInfo.buildNumber.isEmpty
        ? packageInfo.version
        : '${packageInfo.version}+${packageInfo.buildNumber}';

    await ErrorMonitoringService().init(
      apiUrl: 'https://monitoring-backend-420021739984.us-central1.run.app',
      apiKey: 'monitoring-sdk-default-key-change-in-production',
      appName: appName,
      appVersion: version,
    );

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
      return false;
    };
  }
}
