// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeviceInfo _$DeviceInfoFromJson(Map<String, dynamic> json) => DeviceInfo(
      deviceId: json['deviceId'] as String,
      model: json['model'] as String,
      manufacturer: json['manufacturer'] as String,
      osName: json['osName'] as String,
      osVersion: json['osVersion'] as String,
      appVersion: json['appVersion'] as String,
      appBuildNumber: json['appBuildNumber'] as String,
      locale: json['locale'] as String?,
      isPhysicalDevice: json['isPhysicalDevice'] as bool,
      collectedAt: DateTime.parse(json['collectedAt'] as String),
    );

Map<String, dynamic> _$DeviceInfoToJson(DeviceInfo instance) =>
    <String, dynamic>{
      'deviceId': instance.deviceId,
      'model': instance.model,
      'manufacturer': instance.manufacturer,
      'osName': instance.osName,
      'osVersion': instance.osVersion,
      'appVersion': instance.appVersion,
      'appBuildNumber': instance.appBuildNumber,
      'locale': instance.locale,
      'isPhysicalDevice': instance.isPhysicalDevice,
      'collectedAt': instance.collectedAt.toIso8601String(),
    };
