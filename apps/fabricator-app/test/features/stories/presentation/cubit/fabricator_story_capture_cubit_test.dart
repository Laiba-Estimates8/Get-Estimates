import 'dart:typed_data';

import 'package:app/features/stories/application/usecases/publish_fabricator_story_usecase.dart';
import 'package:app/features/stories/data/services/fabricator_recent_gallery_service.dart';
import 'package:app/features/stories/presentation/cubit/fabricator_story_capture_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';
import 'package:mocktail/mocktail.dart';

class _MockPublishFabricatorStoryUseCase extends Mock
    implements PublishFabricatorStoryUseCase {}

class _MockFabricatorRecentGalleryService extends Mock
    implements FabricatorRecentGalleryService {}

void main() {
  late _MockPublishFabricatorStoryUseCase publishStory;
  late _MockFabricatorRecentGalleryService recentGallery;

  setUp(() {
    publishStory = _MockPublishFabricatorStoryUseCase();
    recentGallery = _MockFabricatorRecentGalleryService();
  });

  blocTest<FabricatorStoryCaptureCubit, FabricatorStoryCaptureState>(
    'previews a captured photo before sharing it',
    build: () => FabricatorStoryCaptureCubit(publishStory, recentGallery),
    act: (cubit) =>
        cubit.previewCapturedMedia('/tmp/camera.jpg', StoryMediaType.image),
    expect: () => const [
      FabricatorStoryCaptureState(
        status: FabricatorStoryCaptureStatus.previewing,
        previewPath: '/tmp/camera.jpg',
        previewMediaType: StoryMediaType.image,
      ),
    ],
  );

  blocTest<FabricatorStoryCaptureCubit, FabricatorStoryCaptureState>(
    'shares the media only after preview confirmation',
    build: () {
      when(
        () => publishStory.publishMediaFile(
          path: '/tmp/camera.mp4',
          mediaType: StoryMediaType.video,
        ),
      ).thenAnswer((_) async => true);
      return FabricatorStoryCaptureCubit(publishStory, recentGallery);
    },
    seed: () => const FabricatorStoryCaptureState(
      status: FabricatorStoryCaptureStatus.previewing,
      previewPath: '/tmp/camera.mp4',
      previewMediaType: StoryMediaType.video,
    ),
    act: (cubit) => cubit.sharePreview(),
    expect: () => const [
      FabricatorStoryCaptureState(
        status: FabricatorStoryCaptureStatus.publishing,
        previewPath: '/tmp/camera.mp4',
        previewMediaType: StoryMediaType.video,
      ),
      FabricatorStoryCaptureState(
        status: FabricatorStoryCaptureStatus.published,
        previewPath: '/tmp/camera.mp4',
        previewMediaType: StoryMediaType.video,
      ),
    ],
  );

  blocTest<FabricatorStoryCaptureCubit, FabricatorStoryCaptureState>(
    'loads recent gallery thumbnails',
    build: () {
      when(() => recentGallery.loadRecentMedia()).thenAnswer(
        (_) async => FabricatorRecentGalleryResult(
          access: FabricatorGalleryAccess.granted,
          images: [
            FabricatorGalleryThumbnail(
              id: 'recent-1',
              bytes: Uint8List.fromList([1, 2, 3]),
            ),
          ],
        ),
      );
      return FabricatorStoryCaptureCubit(publishStory, recentGallery);
    },
    act: (cubit) => cubit.loadRecentGallery(),
    expect: () => [
      const FabricatorStoryCaptureState(
        galleryStatus: FabricatorStoryGalleryStatus.loading,
      ),
      FabricatorStoryCaptureState(
        galleryStatus: FabricatorStoryGalleryStatus.loaded,
        galleryImages: [
          FabricatorGalleryThumbnail(
            id: 'recent-1',
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        ],
      ),
    ],
  );

  blocTest<FabricatorStoryCaptureCubit, FabricatorStoryCaptureState>(
    'previews a selected recent gallery video',
    build: () {
      when(() => recentGallery.resolveMedia('recent-1')).thenAnswer(
        (_) async => const FabricatorGalleryMedia(
          path: '/tmp/recent-1.mp4',
          mediaType: FabricatorGalleryMediaType.video,
        ),
      );
      return FabricatorStoryCaptureCubit(publishStory, recentGallery);
    },
    act: (cubit) => cubit.previewGalleryMedia('recent-1'),
    expect: () => const [
      FabricatorStoryCaptureState(
        status: FabricatorStoryCaptureStatus.resolving,
      ),
      FabricatorStoryCaptureState(
        status: FabricatorStoryCaptureStatus.previewing,
        previewPath: '/tmp/recent-1.mp4',
        previewMediaType: StoryMediaType.video,
      ),
    ],
  );

  blocTest<FabricatorStoryCaptureCubit, FabricatorStoryCaptureState>(
    'discards a preview and returns to the camera',
    build: () => FabricatorStoryCaptureCubit(publishStory, recentGallery),
    seed: () => const FabricatorStoryCaptureState(
      status: FabricatorStoryCaptureStatus.previewing,
      previewPath: '/tmp/camera.jpg',
      previewMediaType: StoryMediaType.image,
    ),
    act: (cubit) => cubit.discardPreview(),
    expect: () => const [FabricatorStoryCaptureState()],
  );
}
