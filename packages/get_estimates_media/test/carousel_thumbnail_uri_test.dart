import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_media/get_estimates_media.dart';

void main() {
  test('carousel accepts only published generated thumbnail URLs', () {
    final path = 'carousel_thumbnails/v1/${'a' * 64}.webp';
    final url =
        'https://firebasestorage.googleapis.com/v0/b/get-estimates-pk.firebasestorage.app/o/${Uri.encodeComponent(path)}?alt=media&token=test';
    expect(isCarouselThumbnailUri(url), isTrue);
    for (final original in [
      '',
      'https://example.com/original.jpg',
      'gs://get-estimates-pk.firebasestorage.app/products/original.jpg',
      url.replaceFirst('carousel_thumbnails', 'product_drafts'),
      url.replaceFirst('firebasestorage.googleapis.com', 'attacker.test'),
    ]) {
      expect(isCarouselThumbnailUri(original), isFalse);
    }
  });
}
