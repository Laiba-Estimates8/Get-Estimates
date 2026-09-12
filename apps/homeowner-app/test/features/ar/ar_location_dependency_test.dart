import 'dart:convert';
import 'dart:io';

import 'package:ar_flutter_plugin_2/widgets/ar_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('local AR placement callback only exposes placement managers', () {
    final ARViewCreatedCallback callback = (session, objects, anchors) {};
    expect(callback, isA<ARViewCreatedCallback>());
  });

  test('Homeowner native plugins do not register unused geolocation', () {
    final metadata = jsonDecode(
      File('.flutter-plugins-dependencies').readAsStringSync(),
    ) as Map<String, dynamic>;
    final plugins = metadata['plugins'] as Map<String, dynamic>;
    for (final platform in ['ios', 'android']) {
      final names = (plugins[platform] as List)
          .map((plugin) => (plugin as Map)['name'] as String);
      expect(names.where((name) => name.startsWith('geolocator')), isEmpty);
    }
  });
}
