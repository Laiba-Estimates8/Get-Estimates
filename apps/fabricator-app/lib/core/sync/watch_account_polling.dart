import 'dart:async';

/// Polls only for the active account and discards responses from older sessions.
/// Errors are recoverable events; the next poll retries without a new sign-in.
Stream<T> watchAccountPolling<T>({
  required Stream<String?> accounts,
  required Future<T> Function(String uid) fetch,
  required T empty,
  Duration interval = const Duration(seconds: 10),
}) {
  late StreamController<T> controller;
  StreamSubscription<String?>? subscription;
  Timer? timer;
  var generation = 0;
  var stopped = false;
  String? current;

  Future<void> poll(String uid, int session) async {
    try {
      final result = await fetch(uid);
      if (!stopped && generation == session) controller.add(result);
    } catch (error, stack) {
      if (!stopped && generation == session) controller.addError(error, stack);
    } finally {
      if (!stopped && generation == session) {
        timer = Timer(interval, () => poll(uid, session));
      }
    }
  }

  controller = StreamController<T>(
    onListen: () {
      subscription = accounts.distinct().listen((uid) {
        generation++;
        timer?.cancel();
        if (current != null || uid == null) controller.add(empty);
        current = uid;
        if (uid != null) unawaited(poll(uid, generation));
      }, onError: controller.addError);
    },
    onCancel: () async {
      stopped = true;
      generation++;
      timer?.cancel();
      await subscription?.cancel();
    },
  );
  return controller.stream;
}
