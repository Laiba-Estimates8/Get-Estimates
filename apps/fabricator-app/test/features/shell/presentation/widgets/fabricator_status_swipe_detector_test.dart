import 'package:app/features/shell/presentation/widgets/fabricator_status_swipe_detector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildSubject(VoidCallback onSwipeRight) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 375,
          height: 812,
          child: FabricatorStatusSwipeDetector(
            activationTop: 120,
            activationBottom: 280,
            onSwipeRight: onSwipeRight,
            child: const ColoredBox(color: Colors.white),
          ),
        ),
      ),
    );
  }

  testWidgets('opens status camera for a deliberate right swipe', (
    tester,
  ) async {
    var swipeCount = 0;
    await tester.pumpWidget(buildSubject(() => swipeCount++));

    final gesture = await tester.startGesture(const Offset(100, 180));
    await gesture.moveTo(const Offset(220, 190));
    await gesture.up();

    expect(swipeCount, 1);
  });

  testWidgets('ignores swipes beginning at the system gesture edge', (
    tester,
  ) async {
    var swipeCount = 0;
    await tester.pumpWidget(buildSubject(() => swipeCount++));

    final gesture = await tester.startGesture(const Offset(12, 180));
    await gesture.moveTo(const Offset(150, 185));
    await gesture.up();

    expect(swipeCount, 0);
  });

  testWidgets('ignores vertical movement and swipes outside the header zone', (
    tester,
  ) async {
    var swipeCount = 0;
    await tester.pumpWidget(buildSubject(() => swipeCount++));

    final verticalGesture = await tester.startGesture(const Offset(100, 180));
    await verticalGesture.moveTo(const Offset(145, 250));
    await verticalGesture.moveTo(const Offset(240, 255));
    await verticalGesture.up();

    final galleryGesture = await tester.startGesture(const Offset(100, 420));
    await galleryGesture.moveTo(const Offset(240, 425));
    await galleryGesture.up();

    expect(swipeCount, 0);
  });
}
