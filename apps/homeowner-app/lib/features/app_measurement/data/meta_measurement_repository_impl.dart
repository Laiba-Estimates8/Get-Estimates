import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/meta_measurement_repository.dart';

/// Meta receives only SDK activation/session events. No account/phone/user data
/// is passed, and native automatic initialization/logging is disabled.
class MetaMeasurementRepositoryImpl implements MetaMeasurementRepository {
  MetaMeasurementRepositoryImpl({FacebookAppEvents? events, bool? enabled})
    : _events = events ?? FacebookAppEvents(),
      _enabled =
          enabled ?? const bool.fromEnvironment('META_APP_EVENTS_ENABLED');

  static final instance = MetaMeasurementRepositoryImpl();
  static const _consentKey = 'meta.appMeasurementConsent.v1';
  final FacebookAppEvents _events;
  final bool _enabled;
  bool _initialized = false;
  bool _activationLogged = false;

  @override
  bool get configured =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) &&
      _enabled;

  @override
  Future<bool?> readConsent() async =>
      (await SharedPreferences.getInstance()).getBool(_consentKey);

  @override
  Future<void> setConsent(bool allowed) async {
    await (await SharedPreferences.getInstance()).setBool(_consentKey, allowed);
    if (allowed) {
      await activate(requestTrackingPermission: true);
    } else if (_initialized) {
      await _events.setAutoLogAppEventsEnabled(false);
      await _events.setAdvertiserIdCollectionEnabled(false);
      await _events.setLimitEventAndDataUsage(true);
    }
  }

  @override
  Future<void> activate({bool requestTrackingPermission = false}) async {
    if (!configured || await readConsent() != true) return;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      var status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (requestTrackingPermission && status == TrackingStatus.notDetermined) {
        status = await AppTrackingTransparency.requestTrackingAuthorization();
      }
      // Denied/restricted/not-determined users never initialize or send events.
      if (status != TrackingStatus.authorized) {
        if (_initialized) {
          await _events.setAdvertiserIdCollectionEnabled(false);
          await _events.setLimitEventAndDataUsage(true);
        }
        return;
      }
    }
    if (!_initialized) {
      await _events.initializeSdk();
      _initialized = true;
    }
    await _events.setAutoLogAppEventsEnabled(false);
    // Keep advertising identifiers disabled on Android as in the current app.
    await _events.setAdvertiserIdCollectionEnabled(
      defaultTargetPlatform == TargetPlatform.iOS,
    );
    await _events.setLimitEventAndDataUsage(false);
    if (_activationLogged) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Android's activateApp uses InternalAppEventsLogger, which suppresses
      // activation when automatic logging is disabled. Log only this standard
      // event explicitly, keeping automatic events and advertising IDs off.
      await _events.logEvent(name: 'fb_mobile_activate_app');
      await _events.flush();
    } else {
      await _events.activateApp();
    }
    _activationLogged = true;
  }
}
