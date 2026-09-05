import 'dart:convert';

import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_presentation_support.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'homepage carousel returns persisted metadata before Firebase',
    () async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues(<String, Object>{
        'inspiration.homeownerCarousel.v1': jsonEncode(<String, Object?>{
          'items': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'cached-design',
              'title': 'Cached design',
              'imageUrl': 'https://example.com/tile.webp',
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
        }),
      });

      final page = await fetchHomeownerInspirationCarouselPage();

      expect(page.items.single.id, 'cached-design');
      expect(page.items.single.imageUrl, 'https://example.com/tile.webp');
      expect(page.totalCount, 1);
    },
  );
}
