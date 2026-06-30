import 'package:flutter/foundation.dart';

void appDebugLog(String message) {
  if (kDebugMode) {
    debugPrint(message);
  }
}

void appDebugStack({
  String? label,
  StackTrace? stackTrace,
  int? maxFrames,
}) {
  if (kDebugMode) {
    debugPrintStack(
      label: label,
      stackTrace: stackTrace,
      maxFrames: maxFrames,
    );
  }
}
