import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_datasource.dart';
import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements InspirationGalleryRemoteDataSource {}

class _MockLocal extends Mock implements InspirationGalleryLocalDataSource {}

void main() {
  test('maps carousel page items, cursor, total and hasMore', () async {
    final remote = _MockRemote();
    final repository = InspirationGalleryRepositoryImpl(remote, _MockLocal());
    when(
      () => remote.loadCarouselPage(cursor: '', pageSize: 10),
    ).thenAnswer(
      (_) async => const InspirationFeedPageModel(
        items: <InspirationGalleryItemModel>[_item],
        totalCount: 400,
        nextCursor: 'next-page',
        hasMore: true,
      ),
    );

    final result = await repository.loadCarouselPage();

    result.when(
      success: (page) {
        expect(page.items.map((item) => item.id), <String>['design-1']);
        expect(page.totalCount, 400);
        expect(page.nextCursor, 'next-page');
        expect(page.hasMore, isTrue);
      },
      failure: (failure) => fail('Unexpected failure: ${failure.message}'),
    );
    verify(() => remote.loadCarouselPage(cursor: '', pageSize: 10)).called(1);
  });
}

const _item = InspirationGalleryItemModel(
  id: 'design-1',
  title: 'Design 1',
  tag: 'Modern',
  allTags: <String>['Modern'],
  displayTags: <String>['Modern'],
  description: '',
  descriptionHtml: '',
  category: 'Windows',
  categoryId: 'windows',
  subCategory: 'Sliding',
  subCategoryId: 'sliding_window',
  imageUrl: 'https://example.com/thumb.jpg',
  fallbackImageUrl: 'https://example.com/original.jpg',
  galleryImageUrls: <String>[],
  productId: 'product-1',
);
