import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Utilities for device information
class DeviceUtils {
  static final DeviceUtils _instance = DeviceUtils._();

  factory DeviceUtils() {
    return _instance;
  }

  DeviceUtils._();

  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  final _secureStorage = const FlutterSecureStorage();

  static const String _deviceIdKey = 'device_id_unique';
  String? _cachedDeviceId;

  /// Get unique device ID (persisted across app sessions)
  Future<String> getDeviceId() async {
    if (_cachedDeviceId != null) {
      return _cachedDeviceId!;
    }

    try {
      // Try to retrieve from secure storage
      var deviceId = await _secureStorage.read(key: _deviceIdKey);

      if (deviceId == null) {
        // Generate new device ID
        deviceId = const Uuid().v4();

        // Store in secure storage
        await _secureStorage.write(
          key: _deviceIdKey,
          value: deviceId,
        );
      }

      _cachedDeviceId = deviceId;
      return deviceId;
    } catch (e) {
      // Fallback: generate temporary device ID
      return const Uuid().v4();
    }
  }

  /// Get device model
  Future<String> getDeviceModel() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        return iosInfo.model;
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        final androidInfo = await _deviceInfo.androidInfo;
        return androidInfo.model ?? 'Unknown';
      }
      return 'Unknown';
    } catch (e) {
      return 'Unknown';
    }
  }

  /// Get OS name
  String getOsName() {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'iOS';
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      return 'Android';
    }
    return 'Unknown';
  }

  /// Get OS version
  Future<String> getOsVersion() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        return iosInfo.systemVersion;
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        final androidInfo = await _deviceInfo.androidInfo;
        return androidInfo.version.release ?? 'Unknown';
      }
      return 'Unknown';
    } catch (e) {
      return 'Unknown';
    }
  }

  /// Check if device is physical (not emulator)
  Future<bool> isPhysicalDevice() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        return iosInfo.isPhysicalDevice;
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        final androidInfo = await _deviceInfo.androidInfo;
        return androidInfo.isPhysicalDevice;
      }
      return true; // Default to physical
    } catch (e) {
      return true;
    }
  }

  /// Get total device memory (MB)
  Future<int?> getDeviceMemory() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidInfo = await _deviceInfo.androidInfo;
        return androidInfo.totalMemory as int?;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Check if device is jailbroken/rooted
  Future<bool> isDeviceTampered() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return await _checkIOSJailbreak();
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        return await _checkAndroidRoot();
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Check for iOS jailbreak
  Future<bool> _checkIOSJailbreak() async {
    // Basic checks for jailbreak indicators
    // In production, you would use native checks via platform channels
    return false; // Placeholder
  }

  /// Check for Android root
  Future<bool> _checkAndroidRoot() async {
    // Basic checks for root indicators
    // In production, you would use native checks via platform channels
    return false; // Placeholder
  }

  /// Clear cached device ID (for testing)
  Future<void> resetDeviceId() async {
    _cachedDeviceId = null;
    await _secureStorage.delete(key: _deviceIdKey);
  }
}
