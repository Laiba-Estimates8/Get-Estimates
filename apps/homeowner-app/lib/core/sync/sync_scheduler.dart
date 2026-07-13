import 'dart:async';

import 'package:app/core/sync/sync_manager.dart';
import 'package:flutter/widgets.dart';

class SyncScheduler with WidgetsBindingObserver {
  SyncScheduler({
    required this._syncManager,
    this.interval = const Duration(seconds: 30),
  });

  final SyncManager _syncManager;
  final Duration interval;

  Timer? _timer;
  bool _started = false;

  void start() {
    if (_started) {
      return;
    }

    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(interval, (_) {
      unawaited(_syncManager.processPendingTasks());
    });
    unawaited(_syncManager.processPendingTasks());
  }

  void triggerNow() {
    if (!_started) {
      start();
      return;
    }
    unawaited(_syncManager.processPendingTasks());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      triggerNow();
    }
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
  }
}
