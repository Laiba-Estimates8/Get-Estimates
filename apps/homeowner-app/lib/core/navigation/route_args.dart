import 'package:flutter/widgets.dart';

/// Small helpers for safely reading named-route arguments.
class RouteArgs {
  const RouteArgs._();

  static Map<String, dynamic> fromObject(Object? rawArgs) {
    if (rawArgs is! Map) return const <String, dynamic>{};
    final parsed = <String, dynamic>{};
    for (final entry in rawArgs.entries) {
      final key = entry.key;
      if (key is String) {
        parsed[key] = entry.value;
      }
    }
    return parsed;
  }

  static Map<String, dynamic> fromContext(BuildContext context) {
    final rawArgs = ModalRoute.of(context)?.settings.arguments;
    return fromObject(rawArgs);
  }

  static String? string(Map<String, dynamic> args, String key) {
    final value = args[key];
    if (value == null) return null;
    return value is String ? value : value.toString();
  }

  static int? intValue(Map<String, dynamic> args, String key) {
    final value = args[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static double? doubleValue(Map<String, dynamic> args, String key) {
    final value = args[key];
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static bool? boolValue(Map<String, dynamic> args, String key) {
    final value = args[key];
    return value is bool ? value : null;
  }

  static List<dynamic>? list(Map<String, dynamic> args, String key) {
    final value = args[key];
    return value is List ? value : null;
  }

  /// Non-empty trimmed strings, or `null` if the key is missing or all blank.
  static List<String>? stringList(Map<String, dynamic> args, String key) {
    final raw = list(args, key);
    if (raw == null) return null;
    final o = <String>[];
    for (final e in raw) {
      final s = e?.toString().trim() ?? '';
      if (s.isNotEmpty) o.add(s);
    }
    return o.isEmpty ? null : o;
  }
}
