import 'package:app/features/app_measurement/data/meta_measurement_repository_impl.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const meta = MethodChannel('flutter.oddbit.id/facebook_app_events');
  const att = MethodChannel('app_tracking_transparency');
  final calls = <MethodCall>[];
  var trackingStatus = 2; // denied
  final attCalls = <String>[];

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    calls.clear();
    attCalls.clear();
    trackingStatus = 2;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(meta, (call) async {
          calls.add(call);
          return null;
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(att, (call) async {
          attCalls.add(call.method);
          return trackingStatus;
        });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(meta, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(att, null);
  });

  test('disabled build never initializes even with saved consent', () async {
    final repository = MetaMeasurementRepositoryImpl(enabled: false);
    await repository.setConsent(true);
    await repository.activate();
    expect(calls, isEmpty);
    expect(repository.configured, false);
  });

  test(
    'unknown or declined consent never initializes or logs to Meta',
    () async {
      final repository = MetaMeasurementRepositoryImpl(enabled: true);
      await repository.activate();
      await repository.setConsent(false);
      await repository.activate();
      expect(calls, isEmpty);
      expect(await repository.readConsent(), false);
    },
  );

  test(
    'Android consent activates once without enabling advertising IDs',
    () async {
      final repository = MetaMeasurementRepositoryImpl(enabled: true);
      await repository.setConsent(true);
      expect(calls.first.method, 'initializeSdk');
      expect(calls.last.method, 'flush');
      final activation = calls.singleWhere((c) => c.method == 'logEvent');
      expect(activation.arguments['name'], 'fb_mobile_activate_app');
      expect(calls.any((c) => c.method == 'activateApp'), isFalse);
      calls.clear();
      await repository.activate();
      expect(calls.any((c) => c.method == 'logEvent'), isFalse);
      expect(
        calls
            .where((c) => c.method == 'setAdvertiserIdCollectionEnabled')
            .every((c) => c.arguments == false),
        isTrue,
      );
      expect(calls.any((c) => c.method == 'setAdvertiserTracking'), isFalse);
      calls.clear();
      await repository.setConsent(false);
      await repository.activate();
      expect(calls.any((c) => c.method == 'activateApp'), isFalse);
      expect(calls.any((c) => c.method == 'logEvent'), isFalse);
      expect(calls.last.method, 'setLimitEventAndDataUsage');
      expect(calls.last.arguments, true);
    },
  );

  test('iOS ATT denial blocks SDK despite app consent', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final repository = MetaMeasurementRepositoryImpl(enabled: true);
    await repository.setConsent(true);
    expect(calls, isEmpty);
    expect(attCalls, ['getTrackingAuthorizationStatus']);
  });

  test(
    'iOS undetermined status is requested only on explicit choice',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      trackingStatus = 0;
      final repository = MetaMeasurementRepositoryImpl(enabled: true);
      await repository.setConsent(true);
      expect(attCalls, [
        'getTrackingAuthorizationStatus',
        'requestTrackingAuthorization',
      ]);
      expect(calls, isEmpty);
      attCalls.clear();
      await repository.activate();
      expect(attCalls, ['getTrackingAuthorizationStatus']);
      expect(calls, isEmpty);
    },
  );

  test(
    'iOS authorization allows activation; revoked ATT blocks next session',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      trackingStatus = 3;
      final repository = MetaMeasurementRepositoryImpl(enabled: true);
      await repository.setConsent(true);
      expect(calls.first.method, 'initializeSdk');
      expect(calls.last.method, 'activateApp');
      calls.clear();
      trackingStatus = 2;
      await repository.activate();
      expect(calls.any((c) => c.method == 'activateApp'), isFalse);
      expect(calls.first.method, 'setAdvertiserIdCollectionEnabled');
      expect(calls.first.arguments, false);
    },
  );

  test('unsupported platforms do not contact Meta', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final repository = MetaMeasurementRepositoryImpl(enabled: true);
    await repository.setConsent(true);
    expect(calls, isEmpty);
  });
}
