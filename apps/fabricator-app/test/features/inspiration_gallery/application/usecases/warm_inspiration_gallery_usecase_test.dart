import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/application/usecases/warm_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements InspirationGalleryRepository {}

void main() {
  test(
    'loads local or preview items before refreshing the complete catalog',
    () async {
      final repository = _MockRepository();
      when(
        () => repository.loadGallery(),
      ).thenAnswer((_) async => const Success(<InspirationGalleryItem>[]));
      when(() => repository.refreshGalleryItems()).thenAnswer((_) async {});

      await WarmInspirationGalleryUseCase(repository)();

      verifyInOrder(<void Function()>[
        () => repository.loadGallery(),
        () => repository.refreshGalleryItems(),
      ]);
    },
  );

  test('background warm-up does not surface network failures', () async {
    final repository = _MockRepository();
    when(() => repository.loadGallery()).thenThrow(StateError('offline'));
    when(
      () => repository.refreshGalleryItems(),
    ).thenThrow(StateError('offline'));

    await expectLater(WarmInspirationGalleryUseCase(repository)(), completes);
    verify(() => repository.refreshGalleryItems()).called(1);
  });
}
