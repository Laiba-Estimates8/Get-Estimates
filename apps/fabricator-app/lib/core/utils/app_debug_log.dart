import 'package:app/core/logging/fabricator_logger.dart';

void appDebugLog(String message) {
  FabricatorLogger.dev(message, event: 'legacy_debug_log');
}

void appDebugStack({String? label, StackTrace? stackTrace, int? maxFrames}) {
  final trimmedLabel = label?.trim();
  final fields = <String, Object?>{};
  if (trimmedLabel != null && trimmedLabel.isNotEmpty) {
    fields['label'] = trimmedLabel;
  }
  if (maxFrames != null) {
    fields['maxFrames'] = maxFrames;
  }
  FabricatorLogger.warning(
    'legacy_debug_stack',
    fields,
    stackTrace: stackTrace,
  );
}
