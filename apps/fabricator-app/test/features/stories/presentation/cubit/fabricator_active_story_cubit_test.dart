import 'package:app/features/stories/application/usecases/watch_fabricator_active_story_usecase.dart';
import 'package:app/features/stories/presentation/cubit/fabricator_active_story_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchFabricatorActiveStoryUseCase extends Mock
    implements WatchFabricatorActiveStoryUseCase {}

void main() {
  late _MockWatchFabricatorActiveStoryUseCase watchActiveStory;

  setUp(() {
    watchActiveStory = _MockWatchFabricatorActiveStoryUseCase();
  });

  blocTest<FabricatorActiveStoryCubit, FabricatorActiveStoryState>(
    'shows and clears the ring as active story state changes',
    build: () {
      final activeGroup = StoryGroup(
        ownerId: 'fabricator-1',
        ownerType: StoryOwnerType.fabricator,
        ownerName: 'Fabricator',
        ownerAvatarUrl: '',
        items: [
          StoryItem(
            id: 'story-1',
            ownerId: 'fabricator-1',
            ownerType: StoryOwnerType.fabricator,
            ownerName: 'Fabricator',
            ownerAvatarUrl: '',
            mediaUrl: 'https://example.com/story.jpg',
            mediaPath: 'stories/fabricator-1/story.jpg',
            mediaType: StoryMediaType.image,
            caption: '',
            createdAt: DateTime(2026, 7, 30),
            expiresAt: DateTime(2026, 7, 31),
            durationMs: 0,
            viewCount: 0,
            reactionCount: 0,
            isSeen: false,
          ),
        ],
      );
      when(() => watchActiveStory()).thenAnswer(
        (_) => Stream<StoryGroup?>.fromIterable([activeGroup, null]),
      );
      return FabricatorActiveStoryCubit(watchActiveStory);
    },
    act: (cubit) => cubit.start(),
    expect: () => [
      isA<FabricatorActiveStoryState>()
          .having((state) => state.hasActiveStory, 'hasActiveStory', true)
          .having(
            (state) => state.activeGroup?.ownerId,
            'active owner',
            'fabricator-1',
          ),
      const FabricatorActiveStoryState(),
    ],
  );

  blocTest<FabricatorActiveStoryCubit, FabricatorActiveStoryState>(
    'keeps the ring hidden when the story feed fails',
    build: () {
      when(
        () => watchActiveStory(),
      ).thenAnswer((_) => Stream<StoryGroup?>.error(StateError('feed failed')));
      return FabricatorActiveStoryCubit(watchActiveStory);
    },
    act: (cubit) => cubit.start(),
    expect: () => const [FabricatorActiveStoryState()],
  );
}
