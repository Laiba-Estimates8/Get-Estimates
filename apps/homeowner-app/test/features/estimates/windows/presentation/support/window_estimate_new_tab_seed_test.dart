import 'package:app/features/estimates/windows/presentation/support/window_estimate_new_tab_seed.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty Window rows start with a valid 6mm glass thickness', () {
    final row = defaultEmptyWindowEstimateRow();

    expect(row['glass_thickness'], '6mm');
    expect(row.containsKey('frame_width'), isFalse);
  });
}
