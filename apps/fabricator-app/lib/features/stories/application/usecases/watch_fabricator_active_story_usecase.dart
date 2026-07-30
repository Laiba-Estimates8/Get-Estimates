import 'dart:async';

import 'package:app/features/auth/application/usecases/fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';

class WatchFabricatorActiveStoryUseCase {
  const WatchFabricatorActiveStoryUseCase(
    this._authSession,
    this._storiesRepository,
  );

  final FabricatorAuthSessionUseCase _authSession;
  final StoriesRepository _storiesRepository;

  Stream<StoryGroup?> call() {
    StreamSubscription<AuthSessionUser?>? authSubscription;
    StreamSubscription<List<StoryGroup>>? storySubscription;
    Timer? expiryTimer;
    var generation = 0;

    late final StreamController<StoryGroup?> controller;

    void emitStoryState(List<StoryGroup> groups, String userId) {
      expiryTimer?.cancel();
      final now = DateTime.now();
      StoryGroup? activeGroup;
      for (final group in groups) {
        if (group.ownerId != userId) {
          continue;
        }
        final activeStories = group.items
            .where(
              (story) =>
                  story.expiresAt == null || story.expiresAt!.isAfter(now),
            )
            .toList(growable: false);
        if (activeStories.isNotEmpty) {
          activeGroup = StoryGroup(
            ownerId: group.ownerId,
            ownerType: group.ownerType,
            ownerName: group.ownerName,
            ownerAvatarUrl: group.ownerAvatarUrl,
            items: activeStories,
          );
          break;
        }
      }
      controller.add(activeGroup);
      if (activeGroup == null) {
        return;
      }

      final latestExpiry = activeGroup.items
          .map((story) => story.expiresAt)
          .whereType<DateTime>()
          .fold<DateTime?>(
            null,
            (latest, expiry) =>
                latest == null || expiry.isAfter(latest) ? expiry : latest,
          );
      if (latestExpiry == null) {
        return;
      }
      expiryTimer = Timer(latestExpiry.difference(now), () {
        if (!controller.isClosed) {
          controller.add(null);
        }
      });
    }

    Future<void> followUser(AuthSessionUser? user) async {
      final currentGeneration = ++generation;
      expiryTimer?.cancel();
      await storySubscription?.cancel();
      storySubscription = null;
      if (controller.isClosed || currentGeneration != generation) {
        return;
      }
      if (user == null || user.uid.trim().isEmpty) {
        controller.add(null);
        return;
      }
      try {
        storySubscription = _storiesRepository.watchStoryFeed().listen(
          (groups) => emitStoryState(groups, user.uid),
          onError: (_, _) {
            expiryTimer?.cancel();
            if (!controller.isClosed) {
              controller.add(null);
            }
          },
        );
      } catch (_) {
        controller.add(null);
      }
    }

    controller = StreamController<StoryGroup?>(
      onListen: () {
        authSubscription = _authSession.authenticatedUserChanges.listen(
          (user) => unawaited(followUser(user)),
          onError: (_, _) {
            unawaited(followUser(null));
          },
        );
      },
      onCancel: () async {
        generation++;
        expiryTimer?.cancel();
        await storySubscription?.cancel();
        await authSubscription?.cancel();
      },
    );
    return controller.stream.distinct();
  }
}
