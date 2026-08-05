import 'dart:async';

import 'package:app/core/logging/homeowner_logger.dart';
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
  String? _activeUserId;

  Future<void> load(String userId) async {
    _activeUserId = userId;
    await _subscription?.cancel();
    HomeownerLogger.info('cubit_watch_start', <String, Object?>{
      'owner': 'HomeownerNotificationsCubit',
      'feature': 'notifications',
      'route': 'homeowner_notifications',
      'uid': userId,
      'traceId': HomeownerLogger.ensureTraceId('notify'),
      'operation': 'load',
    });
    emit(state.copyWith(loading: true, clearError: true));

    try {
      final initialItems = await _repository.fetchNotifications(userId);
      HomeownerLogger.info('cubit_watch_result', <String, Object?>{
        'owner': 'HomeownerNotificationsCubit',
        'feature': 'notifications',
        'route': 'homeowner_notifications',
        'uid': userId,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
        'operation': 'initialFetch',
        'itemCount': initialItems.length,
        'unreadCount': initialItems.where((item) => !item.isRead).length,
      });
      emit(
        state.copyWith(loading: false, items: initialItems, clearError: true),
      );
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'cubit_watch_error',
        <String, Object?>{
          'owner': 'HomeownerNotificationsCubit',
          'feature': 'notifications',
          'route': 'homeowner_notifications',
          'uid': userId,
          'traceId': HomeownerLogger.ensureTraceId('notify'),
          'operation': 'initialFetch',
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(loading: false, error: '$error'));
    }

    _subscription = _repository
        .watchNotifications(userId)
        .listen(
          (items) {
            HomeownerLogger.info('cubit_watch_result', <String, Object?>{
              'owner': 'HomeownerNotificationsCubit',
              'feature': 'notifications',
              'route': 'homeowner_notifications',
              'uid': userId,
              'traceId': HomeownerLogger.ensureTraceId('notify'),
              'operation': 'streamUpdate',
              'itemCount': items.length,
              'unreadCount': items.where((item) => !item.isRead).length,
            });
            emit(
              state.copyWith(loading: false, items: items, clearError: true),
            );
          },
          onError: (Object error, StackTrace stackTrace) {
            HomeownerLogger.error(
              'cubit_watch_error',
              <String, Object?>{
                'owner': 'HomeownerNotificationsCubit',
                'feature': 'notifications',
                'route': 'homeowner_notifications',
                'uid': userId,
                'traceId': HomeownerLogger.ensureTraceId('notify'),
                'operation': 'streamUpdate',
                'errorType': error.runtimeType.toString(),
              },
              error: error,
              stackTrace: stackTrace,
            );
            emit(state.copyWith(loading: false, error: '$error'));
          },
        );
  }

  Future<void> markNotificationRead(String notificationId) async {
    try {
      HomeownerLogger.uiAction('notification_mark_read', <String, Object?>{
        'feature': 'notifications',
        'route': 'homeowner_notifications',
        'uid': _activeUserId,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
        'notificationId': notificationId,
      });
      await _repository.markNotificationRead(notificationId);
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'cubit_watch_error',
        <String, Object?>{
          'owner': 'HomeownerNotificationsCubit',
          'feature': 'notifications',
          'route': 'homeowner_notifications',
          'uid': _activeUserId,
          'traceId': HomeownerLogger.ensureTraceId('notify'),
          'operation': 'markNotificationRead',
          'notificationId': notificationId,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(error: '$error'));
    }
  }

  Future<void> markAllRead() async {
    final unreadIds = state.unreadItems.map((item) => item.id).toList();
    if (unreadIds.isEmpty || state.markingRead) return;
    emit(state.copyWith(markingRead: true, clearError: true));
    try {
      HomeownerLogger.uiAction('notification_mark_all_read', <String, Object?>{
        'feature': 'notifications',
        'route': 'homeowner_notifications',
        'uid': _activeUserId,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
        'notificationCount': unreadIds.length,
      });
      await _repository.markAllRead(unreadIds, userId: _activeUserId);
      emit(state.copyWith(markingRead: false, clearError: true));
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'cubit_watch_error',
        <String, Object?>{
          'owner': 'HomeownerNotificationsCubit',
          'feature': 'notifications',
          'route': 'homeowner_notifications',
          'uid': _activeUserId,
          'traceId': HomeownerLogger.ensureTraceId('notify'),
          'operation': 'markAllRead',
          'notificationCount': unreadIds.length,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(markingRead: false, error: '$error'));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
