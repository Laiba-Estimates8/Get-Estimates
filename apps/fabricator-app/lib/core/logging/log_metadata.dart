class LogMetadata {
  const LogMetadata({
    this.feature,
    this.route,
    this.uid,
    this.traceId,
    this.durationMs,
    this.values = const <String, Object?>{},
  });

  final String? feature;
  final String? route;
  final String? uid;
  final String? traceId;
  final int? durationMs;
  final Map<String, Object?> values;

  LogMetadata copyWith({
    String? feature,
    String? route,
    String? uid,
    String? traceId,
    int? durationMs,
    Map<String, Object?>? values,
  }) {
    return LogMetadata(
      feature: feature ?? this.feature,
      route: route ?? this.route,
      uid: uid ?? this.uid,
      traceId: traceId ?? this.traceId,
      durationMs: durationMs ?? this.durationMs,
      values: values ?? this.values,
    );
  }

  Map<String, Object?> toMap() {
    final result = <String, Object?>{
      ...values,
    };
    if (feature != null && feature!.isNotEmpty) {
      result['feature'] = feature;
    }
    if (route != null && route!.isNotEmpty) {
      result['route'] = route;
    }
    if (uid != null && uid!.isNotEmpty) {
      result['uid'] = uid;
    }
    if (traceId != null && traceId!.isNotEmpty) {
      result['traceId'] = traceId;
    }
    if (durationMs != null) {
      result['durationMs'] = durationMs;
    }
    return result;
  }
}
