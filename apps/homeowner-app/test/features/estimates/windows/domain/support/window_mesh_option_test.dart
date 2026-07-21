import 'package:app/features/estimates/windows/domain/support/window_mesh_option.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WindowMeshOption', () {
    test('uses Mesh for Sliding windows', () {
      expect(WindowMeshOption.labelForType('sliding_window'), 'Mesh');
    });

    test('uses Zigzag Fly Mesh for Open Hinged windows', () {
      expect(
        WindowMeshOption.labelForType('open_hinged_window'),
        'Zigzag Fly Mesh',
      );
    });

    test('does not offer mesh for Fixed windows', () {
      expect(WindowMeshOption.labelForType('fixed_window'), isNull);
    });
  });
}
