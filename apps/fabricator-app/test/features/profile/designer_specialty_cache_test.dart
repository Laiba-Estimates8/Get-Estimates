import 'package:app/features/profile/data/models/fabricator_profile_local_model.dart';
import 'package:app/features/profile/data/mappers/fabricator_profile_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Designer specialty survives local cache and entity mapping', () {
    final model = FabricatorProfileLocalModel.decode(
      '{"userId":"designer","designerSpecialty":"Interior & landscape"}',
    )!;
    expect(model.toEntity().designerSpecialty, 'Interior & landscape');
    expect(
      FabricatorProfileLocalModel.decode(model.encode())!.designerSpecialty,
      'Interior & landscape',
    );
    expect(
      FabricatorProfileLocalModel.decode(
        '{"userId":"legacy"}',
      )!.designerSpecialty,
      '',
    );
  });
}
