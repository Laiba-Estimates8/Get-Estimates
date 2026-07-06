import 'dart:async';

import 'package:app/features/notifications/data/repositories/homeowner_notifications_repository.dart';
import 'package:app/features/notifications/domain/entities/homeowner_notification_item.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class HomeownerNotificationsState {
  const HomeownerNotificationsState({
    required this.loading,
    required this.markingRead,
    required this.items,
    this.error,
  });

  const HomeownerNotificationsState.initial()
    : loading = true,
      markingRead = false,
      items = const <HomeownerNotificationItem>[],
      error = null;

  final bool loading;
  final bool markingRead;
  final List<HomeownerNotificationItem> items;
  final String? error;

  List<HomeownerNotificationItem> get unreadItems =>
      items.where((item) => !item.isRead).toList(growable: false);

  HomeownerNotificationsState copyWith({
    bool? loading,
    bool? markingRead,
    List<HomeownerNotificationItem>? items,
    String? error,
    bool clearError = false,
  }) {
    return HomeownerNotificationsState(
      loading: loading ?? this.loading,
      markingRead: markingRead ?? this.markingRead,
      items: items ?? this.items,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class HomeownerNotificationsCubit extends Cubit<HomeownerNotificationsState> {
  HomeownerNotificationsCubit(this._repository)
    : super(const HomeownerNotificationsState.initial());

  final HomeownerNotificationsRepository _repository;
  StreamSubscription<List<HomeownerNotificationItem>>? _subscription;

  Future<void> load(String userId) async {
    await _subscription?.cancel();
    emit(state.copyWith(loading: true, clearError: true));

    try {
      final initialItems = await _repository.fetchNotifications(userId);
      emit(
        state.copyWith(
          loading: false,
          items: initialItems,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(loading: false, error: '$error'));
    }

    _subscription = _repository.watchNotifications(userId).listen(
      (items) {
        emit(
          state.copyWith(
            loading: false,
            items: items,
            clearError: true,
          ),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        emit(state.copyWith(loading: false, error: '$error'));
      },
    );
  }

  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _repository.markNotificationRead(notificationId);
    } catch (error) {
      emit(state.copyWith(error: '$error'));
    }
  }

  Future<void> markAllRead() async {
    final unreadIds = state.unreadItems.map((item) => item.id).toList();
    if (unreadIds.isEmpty || state.markingRead) return;
    emit(state.copyWith(markingRead: true, clearError: true));
    try {
      await _repository.markAllRead(unreadIds);
      emit(state.copyWith(markingRead: false, clearError: true));
    } catch (error) {
      emit(state.copyWith(markingRead: false, error: '$error'));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
