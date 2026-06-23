// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'error_event.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ErrorEvent _$ErrorEventFromJson(Map<String, dynamic> json) => ErrorEvent(
      id: json['id'] as String,
      message: json['message'] as String,
      severity: json['severity'] as String,
      errorType: json['errorType'] as String,
      stackTrace: json['stackTrace'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      userId: json['userId'] as String?,
      customData: json['customData'] as Map<String, dynamic>? ?? const {},
      context: json['context'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$ErrorEventToJson(ErrorEvent instance) =>
    <String, dynamic>{
      'id': instance.id,
      'message': instance.message,
      'severity': instance.severity,
      'errorType': instance.errorType,
      'stackTrace': instance.stackTrace,
      'timestamp': instance.timestamp.toIso8601String(),
      'userId': instance.userId,
      'customData': instance.customData,
      'context': instance.context,
    };
