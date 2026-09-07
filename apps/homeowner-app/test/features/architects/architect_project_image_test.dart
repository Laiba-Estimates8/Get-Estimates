import 'package:app/features/architects/data/architect_project_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'uses first uploaded Designer project photo despite empty legacy cover',
    () {
      expect(
        architectProjectImage({
          'imageUrl': '',
          'assetUrls': [
            null,
            ' ',
            'https://example.com/first.jpg',
            'https://example.com/second.jpg',
          ],
        }),
        'https://example.com/first.jpg',
      );
    },
  );

  test('preserves a selected legacy cover', () {
    expect(
      architectProjectImage({
        'coverImageUrl': 'https://example.com/cover.jpg',
        'assetUrls': ['https://example.com/first.jpg'],
      }),
      'https://example.com/cover.jpg',
    );
  });

  test('projects without uploaded photos retain the fallback', () {
    expect(
      architectProjectImage({
        'assetUrls': [null, '', 12],
      }),
      '',
    );
  });
}
