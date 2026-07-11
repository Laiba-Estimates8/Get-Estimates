class SyncBackoffWindow {
  const SyncBackoffWindow({
    required this.delay,
  });

  final Duration delay;
}

abstract class SyncBackoffPolicy {
  const SyncBackoffPolicy();

  SyncBackoffWindow nextWindow(int retryCount);
}

class ExponentialSyncBackoffPolicy extends SyncBackoffPolicy {
  const ExponentialSyncBackoffPolicy({
    this.baseDelay = const Duration(seconds: 5),
    this.maxDelay = const Duration(minutes: 15),
  });

  final Duration baseDelay;
  final Duration maxDelay;

  @override
  SyncBackoffWindow nextWindow(int retryCount) {
    final multiplier = 1 << retryCount.clamp(0, 10);
    final computedDelay = Duration(
      milliseconds: baseDelay.inMilliseconds * multiplier,
    );
    if (computedDelay > maxDelay) {
      return SyncBackoffWindow(delay: maxDelay);
    }
    return SyncBackoffWindow(delay: computedDelay);
  }
}
