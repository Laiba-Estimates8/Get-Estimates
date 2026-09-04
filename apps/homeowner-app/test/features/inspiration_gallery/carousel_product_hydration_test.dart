import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_carousel_product_usecase.dart';
import 'package:app/features/inspiration_gallery/data/repositories/carousel_product_repository_impl.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/carousel_product_cubit.dart';
import 'package:app/features/inspiration_gallery/presentation/support/carousel_product_route_data.dart';

void main() {
  test(
    'detail hydration replaces feed identity and media without altering route context',
    () async {
      final cubit = CarouselProductCubit(
        LoadCarouselProductUseCase(
          CarouselProductRepositoryImpl(
            read: (_, _) async => {
              'title': 'Original',
              'description': 'Full details',
              'originalImageUrl': 'https://example.com/original.jpg',
            },
          ),
        ),
      );
      await cubit.load('gallery_real');
      final args = {
        'hideProductActions': true,
        'galleryExitRoute': '/home',
        ...carouselProductRouteData(cubit.state.product!),
      };
      expect(args['designId'], 'real');
      expect(args['description'], 'Full details');
      expect(args['galleryImageUrls'], ['https://example.com/original.jpg']);
      expect(args['galleryExitRoute'], '/home');
      expect(cubit.state.failed, isFalse);
      await cubit.close();
    },
  );

  test('failed loads can retry and do not emit after disposal', () async {
    var fail = true;
    final cubit = CarouselProductCubit(
      LoadCarouselProductUseCase(
        CarouselProductRepositoryImpl(
          read: (_, _) async =>
              fail ? null : {'imageUrl': 'https://example.com/original.jpg'},
        ),
      ),
    );
    await cubit.load('gallery_real');
    expect(cubit.state.failed, isTrue);
    fail = false;
    await cubit.load('gallery_real');
    expect(cubit.state.product?.designId, 'real');
    await cubit.close();
    final pending = Completer<Map<String, dynamic>?>();
    final closing = CarouselProductCubit(
      LoadCarouselProductUseCase(
        CarouselProductRepositoryImpl(read: (_, _) => pending.future),
      ),
    );
    final load = closing.load('gallery_real');
    await closing.close();
    pending.complete({'imageUrl': 'https://example.com/original.jpg'});
    await load;
  });
}
