import 'package:json_annotation/json_annotation.dart';
import 'package:device_info_plus/device_info_plus.dart';

part 'device_info.g.dart';

/// Device information model
@JsonSerializable()
class DeviceInfo {
  final String deviceId;
  final String model;
  final String manufacturer;
  final String osName;
  final String osVersion;
  final String appVersion;
  final String appBuildNumber;
  final String? locale;
  final bool isPhysicalDevice;
  final DateTime collectedAt;

  const DeviceInfo({
    required this.deviceId,
    required this.model,
    required this.manufacturer,
    required this.osName,
    required this.osVersion,
    required this.appVersion,
    required this.appBuildNumber,
    this.locale,
    required this.isPhysicalDevice,
    required this.collectedAt,
  });

  /// Convert to JSON
  Map<String, dynamic> toJson() => _$DeviceInfoToJson(this);

  /// Create from JSON
  factory DeviceInfo.fromJson(Map<String, dynamic> json) =>
      _$DeviceInfoFromJson(json);

  @override
  String toString() => 'DeviceInfo('
      'deviceId: $deviceId, '
      'model: $model, '
      'osName: $osName, '
      'osVersion: $osVersion'
      ')';
}

/// Device info collector
class DeviceInfoCollector {
  static final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  /// Collect iOS device info
  static Future<DeviceInfo?> collectIOSInfo(String appVersion, String appBuildNumber) async {
    try {
      final iosInfo = await _deviceInfo.iosInfo;
      return DeviceInfo(
        deviceId: iosInfo.identifierForVendor ?? 'unknown',
        model: iosInfo.model,
        manufacturer: 'Apple',
        osName: 'iOS',
        osVersion: iosInfo.systemVersion,
        appVersion: appVersion,
        appBuildNumber: appBuildNumber,
        locale: null,
        isPhysicalDevice: iosInfo.isPhysicalDevice,
        collectedAt: DateTime.now(),
      );
    } catch (e) {
      return null;
    }
  }

  /// Collect Android device info
  static Future<DeviceInfo?> collectAndroidInfo(
      String appVersion, String appBuildNumber) async {
    try {
      final androidInfo = await _deviceInfo.androidInfo;
      return DeviceInfo(
        deviceId: androidInfo.id,
        model: androidInfo.model ?? 'unknown',
        manufacturer: androidInfo.manufacturer ?? 'unknown',
        osName: 'Android',
        osVersion: androidInfo.version.release ?? 'unknown',
        appVersion: appVersion,
        appBuildNumber: appBuildNumber,
        locale: null,
        isPhysicalDevice: androidInfo.isPhysicalDevice,
        collectedAt: DateTime.now(),
      );
    } catch (e) {
      return null;
    }
  }
}
