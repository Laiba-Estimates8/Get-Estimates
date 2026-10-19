import 'dart:convert';
import 'dart:io';

/// Run from apps/homeowner-app. Never prints the token.
void main() {
  final input = File('config/meta-app-events.local.json');
  final values = input.existsSync()
      ? jsonDecode(input.readAsStringSync()) as Map<String, dynamic>
      : <String, dynamic>{};
  final appId =
      (Platform.environment['META_APP_ID'] ??
              values['META_APP_ID'] ??
              '28612880348299663')
          .toString()
          .trim();
  final token =
      (Platform.environment['META_CLIENT_TOKEN'] ??
              values['META_CLIENT_TOKEN'] ??
              '')
          .toString()
          .trim();
  if (!RegExp(r'^\d+$').hasMatch(appId) ||
      !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(token)) {
    stderr.writeln(
      'Set the numeric Meta App ID and Client Token in '
      'config/meta-app-events.local.json or environment variables. '
      'No configuration files were generated.',
    );
    exitCode = 1;
    return;
  }
  File(
    'android/meta-app-events.properties',
  ).writeAsStringSync('appId=$appId\nclientToken=$token\n');
  File(
    'ios/Flutter/MetaAppEvents.local.xcconfig',
  ).writeAsStringSync('META_APP_ID = $appId\nMETA_CLIENT_TOKEN = $token\n');
  final output = File('config/meta-app-events.build.json');
  output.parent.createSync(recursive: true);
  output.writeAsStringSync(
    jsonEncode({
      'META_APP_EVENTS_ENABLED': values['META_APP_EVENTS_ENABLED'] != false,
    }),
  );
  stdout.writeln(
    'Meta native configuration and Dart build flag generated. '
    'Build with --dart-define-from-file=config/meta-app-events.build.json',
  );
}
