import 'package:flutter_test/flutter_test.dart';
import 'package:app/shared/presentation/feet_inches_converter.dart';

void main() {
  group('FeetInchesConverter', () {
    test('keeps decimal feet values intact', () {
      expect(FeetInchesConverter.parseFeet('6.5ft'), 6.5);
    });

    test('parses feet and inches without concatenating their digits', () {
      expect(
        FeetInchesConverter.parseFeet('6ft 1in'),
        closeTo(6 + 1 / 12, 0.0001),
      );
      expect(
        FeetInchesConverter.parseFeet("5' 1\""),
        closeTo(5 + 1 / 12, 0.0001),
      );
    });

    test('restores split controllers from legacy feet and inches text', () {
      final width = FeetInchesConverter.splitFromFeetText('6ft 1in');
      final height = FeetInchesConverter.splitFromFeetText('5ft 1in');

      expect((width.feet, width.inches), (6, 1));
      expect((height.feet, height.inches), (5, 1));
    });
  });
}
