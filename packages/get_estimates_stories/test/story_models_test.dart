import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';

void main() {
  test('story playback uses image default when media is image', () {
    const story = StoryItem(
      id: '1',
      ownerId: 'owner',
      ownerType: StoryOwnerType.homeowner,
      ownerName: 'Ali',
      ownerAvatarUrl: '',
      mediaUrl: 'https://example.com/a.jpg',
      mediaPath: 'stories/a.jpg',
      mediaType: StoryMediaType.image,
      caption: '',
      createdAt: null,
      expiresAt: null,
      durationMs: 0,
      viewCount: 0,
      reactionCount: 0,
      isSeen: false,
    );

    expect(story.playbackDuration, kStoryImagePlayback);
  });

  test('story playback uses explicit duration for videos', () {
    const story = StoryItem(
      id: '1',
      ownerId: 'owner',
      ownerType: StoryOwnerType.fabricator,
      ownerName: 'Ali',
      ownerAvatarUrl: '',
      mediaUrl: 'https://example.com/a.mp4',
      mediaPath: 'stories/a.mp4',
      mediaType: StoryMediaType.video,
      caption: '',
      createdAt: null,
      expiresAt: null,
      durationMs: 12000,
      viewCount: 0,
      reactionCount: 0,
      isSeen: false,
    );

    expect(story.playbackDuration.inMilliseconds, 12000);
  });

  test('story group seen state requires all items seen', () {
    const group = StoryGroup(
      ownerId: 'owner',
      ownerType: StoryOwnerType.homeowner,
      ownerName: 'Ali',
      ownerAvatarUrl: '',
      items: [
        StoryItem(
          id: '1',
          ownerId: 'owner',
          ownerType: StoryOwnerType.homeowner,
          ownerName: 'Ali',
          ownerAvatarUrl: '',
          mediaUrl: '',
          mediaPath: '',
          mediaType: StoryMediaType.image,
          caption: '',
          createdAt: null,
          expiresAt: null,
          durationMs: 0,
          viewCount: 0,
          reactionCount: 0,
          isSeen: true,
        ),
        StoryItem(
          id: '2',
          ownerId: 'owner',
          ownerType: StoryOwnerType.homeowner,
          ownerName: 'Ali',
          ownerAvatarUrl: '',
          mediaUrl: '',
          mediaPath: '',
          mediaType: StoryMediaType.image,
          caption: '',
          createdAt: null,
          expiresAt: null,
          durationMs: 0,
          viewCount: 0,
          reactionCount: 0,
          isSeen: false,
        ),
      ],
    );

    expect(group.isSeen, isFalse);
  });

  test('expired stories are detected from expiresAt', () {
    final story = StoryItem(
      id: '1',
      ownerId: 'owner',
      ownerType: StoryOwnerType.homeowner,
      ownerName: 'Ali',
      ownerAvatarUrl: '',
      mediaUrl: '',
      mediaPath: '',
      mediaType: StoryMediaType.image,
      caption: '',
      createdAt: DateTime.now().subtract(const Duration(hours: 25)),
      expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      durationMs: 0,
      viewCount: 0,
      reactionCount: 0,
      isSeen: false,
    );

    expect(story.isExpired, isTrue);
  });
}
