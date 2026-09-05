enum MediaLoadStage {
  dnsLookup,
  connectionAndTls,
  responseBody,
  diskCacheHit,
  diskCacheMiss,
  storageUrlResolution,
  decode,
  firstFrame,
}

class MediaLoadMetric {
  const MediaLoadMetric({
    required this.stage,
    required this.duration,
    required this.host,
    required this.redactedKey,
    this.byteCount,
    this.statusCode,
    this.cacheHit,
  });

  final MediaLoadStage stage;
  final Duration duration;
  final String host;
  final String redactedKey;
  final int? byteCount;
  final int? statusCode;
  final bool? cacheHit;
}

typedef MediaMetricCallback = void Function(MediaLoadMetric metric);

class GetEstimatesMediaTelemetry {
  GetEstimatesMediaTelemetry._();

  static MediaMetricCallback? onMetric;

  static void emit(MediaLoadMetric metric) {
    try {
      onMetric?.call(metric);
    } catch (_) {
      // Telemetry must never interfere with image rendering.
    }
  }
}
