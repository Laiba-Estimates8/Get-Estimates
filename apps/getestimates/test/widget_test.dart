// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:app/app/app.dart';

void main() {
  testWidgets('Shows splash page', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    final logoFinder = find.byWidgetPredicate((widget) {
      if (widget is! Image) return false;
      final provider = widget.image;
      return provider is AssetImage &&
          provider.assetName == 'assets/images/logo_page1.png';
    });
    expect(logoFinder, findsOneWidget);
  });
}
