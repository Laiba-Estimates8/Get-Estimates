import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_media/get_estimates_media.dart';

void main() {
  test('Firebase token changes keep one stable cache key', () {
    const first =
        'https://firebasestorage.googleapis.com/v0/b/demo/o/products%2Fa.jpg?alt=media&token=one';
    const second =
        'https://firebasestorage.googleapis.com/v0/b/demo/o/products%2Fa.jpg?alt=media&token=two';
    expect(stableMediaCacheKey(first), stableMediaCacheKey(second));
  });

  test('content version invalidates a stable media key', () {
    const uri = 'gs://demo/products/a.jpg';
    expect(
      stableMediaCacheKey(uri, contentVersion: '2'),
      isNot(stableMediaCacheKey(uri, contentVersion: '1')),
    );
  });

  test('thumbnail detection accepts generated variants', () {
    expect(
      isFirestoreResizedThumbnailUri(
        'https://storage.googleapis.com/demo/products/thumbnails/a_400x400.jpeg',
      ),
      isTrue,
    );
  });
}
