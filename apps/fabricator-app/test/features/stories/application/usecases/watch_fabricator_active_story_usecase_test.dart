import 'package:app/features/auth/application/usecases/fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:app/features/stories/application/usecases/watch_fabricator_active_story_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthSession extends Mock implements FabricatorAuthSessionUseCase {}

class _MockStoriesRepository extends Mock implements StoriesRepository {}

void main() {
  test('loads only the signed-in owner status stream', () async {
    final auth = _MockAuthSession();
    final repository = _MockStoriesRepository();
    const user = AuthSessionUser(uid: 'fabricator-1');
    final group = StoryGroup(
      ownerId: user.uid,
      ownerType: StoryOwnerType.fabricator,
      ownerName: 'Fabricator',
      ownerAvatarUrl: '',
      items: <StoryItem>[
        StoryItem(
          id: 'story-1',
          ownerId: user.uid,
          ownerType: StoryOwnerType.fabricator,
          ownerName: 'Fabricator',
          ownerAvatarUrl: '',
          mediaUrl: 'https://example.com/story.jpg',
          mediaPath: 'stories/fabricator/fabricator-1/story-1.jpg',
          mediaType: StoryMediaType.image,
          caption: '',
          createdAt: DateTime.now(),
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
          durationMs: 0,
          viewCount: 0,
          reactionCount: 0,
          isSeen: false,
        ),
      ],
    );
    when(
      () => auth.authenticatedUserChanges,
    ).thenAnswer((_) => Stream<AuthSessionUser?>.value(user));
    when(
      () => repository.watchOwnerStories(user.uid),
    ).thenAnswer((_) => Stream<StoryGroup?>.value(group));

    final result = await WatchFabricatorActiveStoryUseCase(
      auth,
      repository,
    )().firstWhere((value) => value != null);

    expect(result?.items.single.id, 'story-1');
    verify(() => repository.watchOwnerStories(user.uid)).called(1);
    verifyNever(repository.watchStoryFeed);
  });
}
