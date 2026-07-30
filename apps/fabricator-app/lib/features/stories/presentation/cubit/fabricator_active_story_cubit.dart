import 'dart:async';

import 'package:app/features/stories/application/usecases/watch_fabricator_active_story_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';

@immutable
class FabricatorActiveStoryState {
  const FabricatorActiveStoryState({this.activeGroup});

  final StoryGroup? activeGroup;
  bool get hasActiveStory => activeGroup != null;

  @override
  bool operator ==(Object other) {
    return other is FabricatorActiveStoryState &&
        other.activeGroup == activeGroup;
  }

  @override
  int get hashCode => activeGroup.hashCode;
}

class FabricatorActiveStoryCubit extends Cubit<FabricatorActiveStoryState> {
  FabricatorActiveStoryCubit(this._watchActiveStory)
    : super(const FabricatorActiveStoryState());

  final WatchFabricatorActiveStoryUseCase _watchActiveStory;
  StreamSubscription<StoryGroup?>? _subscription;

  Future<void> start() async {
    await _subscription?.cancel();
    _subscription = _watchActiveStory().listen(
      (activeGroup) {
        if (!isClosed) {
          emit(FabricatorActiveStoryState(activeGroup: activeGroup));
        }
      },
      onError: (_, _) {
        if (!isClosed) {
          emit(const FabricatorActiveStoryState());
        }
      },
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
