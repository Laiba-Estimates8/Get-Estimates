import 'package:app/features/architects/domain/entities/designer_project.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('retains identity and every uploaded project photo in order', () {
    final project = DesignerProject.fromMap({
      'id': 'project-one',
      'name': 'Residence',
      'detail': 'Full description',
      'coverImageUrl': 'https://example.com/cover.png',
      'assetUrls': [
        'https://example.com/cover.png',
        'https://example.com/plan.png',
        null,
        '',
      ],
      'imageUrls': ['https://example.com/interior.png'],
    });
    expect(project.id, 'project-one');
    expect(project.title, 'Residence');
    expect(project.description, 'Full description');
    expect(project.images, [
      'https://example.com/cover.png',
      'https://example.com/plan.png',
      'https://example.com/interior.png',
    ]);
    expect(() => project.images.add('another'), throwsUnsupportedError);
  });
}
