import 'package:app/core/logging/homeowner_logger.dart';
import 'package:flutter/foundation.dart';

void appDebugLog(String message) {
  if (kDebugMode) {
    HomeownerLogger.dev(message);
  }
}

void appDebugStack({String? label, StackTrace? stackTrace, int? maxFrames}) {
  if (kDebugMode) {
    final frames = stackTrace?.toString().split('\n');
    final fields = <String, Object?>{};
    final trimmedLabel = label?.trim();
    if (trimmedLabel != null && trimmedLabel.isNotEmpty) {
      fields['label'] = label;
    }
    if (maxFrames != null) {
      fields['maxFrames'] = maxFrames;
    }
    final trimmedStackTrace = switch (frames) {
      null => stackTrace,
      final values when maxFrames == null || values.length <= maxFrames =>
        stackTrace,
      final values => StackTrace.fromString(values.take(maxFrames).join('\n')),
    };
    HomeownerLogger.dev(
      label ?? 'debug stack',
      event: 'debug_stack',
      stackTrace: trimmedStackTrace,
      fields: fields,
    );
  }
}
