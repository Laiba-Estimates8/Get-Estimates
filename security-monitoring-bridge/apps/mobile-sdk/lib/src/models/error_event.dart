import 'package:json_annotation/json_annotation.dart';

part 'error_event.g.dart';

/// Error event model
@JsonSerializable()
class ErrorEvent {
  final String id;
  final String message;
  final dynamic severity;
  final String errorType;
  final String stackTrace;
  final DateTime timestamp;
  final String? userId;
  final Map<String, dynamic> customData;
  final Map<String, dynamic>? context;

  /// Sync status
  @JsonKey(includeFromJson: false, includeToJson: false)
  bool isSynced;

  ErrorEvent({
    required this.id,
    required this.message,
    required this.severity,
    required this.errorType,
    required this.stackTrace,
    required this.timestamp,
    this.userId,
    this.customData = const {},
    this.context,
    this.isSynced = false,
  });

  /// Convert to JSON
  Map<String, dynamic> toJson() => _$ErrorEventToJson(this);

  /// Create from JSON
  factory ErrorEvent.fromJson(Map<String, dynamic> json) =>
      _$ErrorEventFromJson(json);

  /// Create a copy with modifications
  ErrorEvent copyWith({
    String? id,
    String? message,
    dynamic severity,
    String? errorType,
    String? stackTrace,
    DateTime? timestamp,
    String? userId,
    Map<String, dynamic>? customData,
    Map<String, dynamic>? context,
    bool? isSynced,
  }) {
    return ErrorEvent(
      id: id ?? this.id,
      message: message ?? this.message,
      severity: severity ?? this.severity,
      errorType: errorType ?? this.errorType,
      stackTrace: stackTrace ?? this.stackTrace,
      timestamp: timestamp ?? this.timestamp,
      userId: userId ?? this.userId,
      customData: customData ?? this.customData,
      context: context ?? this.context,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  @override
  String toString() => 'ErrorEvent('
      'id: $id, '
      'message: $message, '
      'severity: $severity, '
      'errorType: $errorType, '
      'timestamp: $timestamp'
      ')';
}
