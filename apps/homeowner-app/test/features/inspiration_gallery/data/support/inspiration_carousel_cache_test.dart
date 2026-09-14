import 'dart:convert';

import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_presentation_support.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final image =
    'https://firebasestorage.googleapis.com/v0/b/get-estimates-pk.firebasestorage.app/o/carousel_thumbnails%2Fv1%2F${'a' * 64}.webp?alt=media';
void seed(String url, {Duration age = Duration.zero}) {
  SharedPreferences.setMockInitialValues({
    'inspiration.homeownerCarousel.spaceDesigner.v2': jsonEncode({
      'items': [
        {'id': 'cached', 'title': 'Cached', 'imageUrl': url},
      ],
      'totalCount': 1,
      'nextCursor': '',
      'hasMore': false,
      'savedAtMs': DateTime.now().subtract(age).millisecondsSinceEpoch,
    }),
  });
}

const fresh = HomeownerInspirationCarouselPage(
  items: [],
  totalCount: 0,
  nextCursor: '',
  hasMore: false,
);

void main() {
  test('old mixed-category carousel cache is not reused', () async {
    SharedPreferences.setMockInitialValues({
      'inspiration.homeownerCarousel.v1': jsonEncode({
        'items': [
          {'id': 'old-window', 'imageUrl': image},
        ],
        'savedAtMs': DateTime.now().millisecondsSinceEpoch,
      }),
    });
    final result = await fetchHomeownerInspirationCarouselPage(
      loadRemote: ({required cursor, required pageSize}) async => fresh,
    );
    expect(result, same(fresh));
  });
  test('private image cache is rejected even when freshly saved', () async {
    seed(
      'https://storage.googleapis.com/get-estimates-pk.firebasestorage.app/product_drafts/private.jpg',
    );
    final result = await fetchHomeownerInspirationCarouselPage(
      loadRemote: ({required cursor, required pageSize}) async => fresh,
    );
    expect(result, same(fresh));
  });
  test('stale refresh result reaches current caller immediately', () async {
    seed(image, age: const Duration(minutes: 6));
    final result = await fetchHomeownerInspirationCarouselPage(
      loadRemote: ({required cursor, required pageSize}) async => fresh,
    );
    expect(result, same(fresh));
  });
  test('offline retains only valid stale cache', () async {
    seed(image, age: const Duration(minutes: 6));
    final result = await fetchHomeownerInspirationCarouselPage(
      loadRemote: ({required cursor, required pageSize}) async =>
          throw StateError('offline'),
    );
    expect(result.items.single.id, 'cached');
  });
  test(
    'homepage carousel returns persisted metadata before Firebase',
    () async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues(<String, Object>{
        'inspiration.homeownerCarousel.spaceDesigner.v2': jsonEncode(
          <String, Object?>{
            'items': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'cached-design',
                'title': 'Cached design',
                'imageUrl': image,
                'fallbackImageUrl': 'https://example.com/original.jpg',
                'galleryImageUrls': <String>[],
                'architectureImageKinds': <String>[],
                'architectureLayoutLocked': <bool>[],
                'displayTags': <String>['Modern'],
                'description': '',
                'productId': 'product-1',
              },
            ],
            'totalCount': 1,
            'nextCursor': '',
            'hasMore': false,
            'savedAtMs': now.millisecondsSinceEpoch,
          },
        ),
      });

      final page = await fetchHomeownerInspirationCarouselPage();

      expect(page.items.single.id, 'cached-design');
      expect(page.items.single.imageUrl, image);
      expect(page.totalCount, 1);
    },
  );
}
