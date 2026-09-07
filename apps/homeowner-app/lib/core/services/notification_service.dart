import 'dart:async';
import 'dart:convert';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/firebase_options.dart';
import 'package:app/features/notifications/domain/notification_permission_policy.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Android channel id (must match `AndroidManifest.xml`
/// `com.google.firebase.messaging.default_notification_channel_id`).
const String kHomeownerFcmAndroidChannelId = 'homeowner_fcm_high_priority';

const String _kHomeownerFcmAndroidChannelName = 'Alerts & updates';
const String _kHomeownerFcmAndroidChannelDescription =
    'Push alerts for estimates, projects, and account activity.';

typedef HomeownerNotificationPayloadRouter =
    Future<void> Function(Map<String, dynamic> data);

const String _kNotificationFeature = 'notifications';
const String _kNotificationRoute = 'notification_service';

Future<void> _reportMonitoringError(
  String message, {
  Object? error,
  StackTrace? stackTrace,
  String? errorType,
  Map<String, dynamic>? customData,
}) async {
  try {
    await ErrorMonitoringService().logError(
      message,
      error: error,
      stackTrace: stackTrace,
      severity: ErrorSeverity.medium,
      errorType: errorType,
      customData: customData,
    );
  } catch (monitoringError, monitoringStackTrace) {
    HomeownerLogger.error(
      'notification_monitoring_report_failed',
      {
        'feature': _kNotificationFeature,
        'route': _kNotificationRoute,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
        'errorType': monitoringError.runtimeType.toString(),
      },
      error: monitoringError,
      stackTrace: monitoringStackTrace,
    );
  }
}

/// FCM background entry point — must be a top-level function and registered
/// before `runApp` / early in `main.dart`.
@pragma('vm:entry-point')
Future<void> homeownerFirebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  HomeownerLogger.info('notification_background_message_received', {
    'feature': _kNotificationFeature,
    'route': _kNotificationRoute,
    'traceId': HomeownerLogger.ensureTraceId('notify'),
    'messageId': message.messageId ?? 'unknown',
    'dataKeys': message.data.keys.toList(),
  });
  try {
    // FCM already displays notification payloads while the app is backgrounded.
    // Only data-only messages need a local alert here.
    if (message.notification != null) return;
    final plugin = FlutterLocalNotificationsPlugin();
    await NotificationService.bootstrapLocalNotificationsForIsolate(plugin);
    await NotificationService.showRemoteMessageAsLocalNotification(
      plugin,
      message,
    );
  } catch (e, st) {
    HomeownerLogger.error(
      'notification_background_display_failed',
      {
        'feature': _kNotificationFeature,
        'route': _kNotificationRoute,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
        'messageId': message.messageId ?? 'unknown',
        'errorType': e.runtimeType.toString(),
      },
      error: e,
      stackTrace: st,
    );
    await _reportMonitoringError(
      'Background notification display failed',
      error: e,
      stackTrace: st,
      errorType: 'FcmBackgroundDisplayError',
      customData: {'messageId': message.messageId ?? 'unknown'},
    );
  }
}

/// Phase 1–2: FCM, local notifications, haptics, and deep-link taps.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<RemoteMessage>? _onMessageSubscription;
  StreamSubscription<RemoteMessage>? _onMessageOpenedSubscription;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;
  bool _initialized = false;
  Future<void>? _initialization;
  bool _requestPermissionsOnSignIn = false;
  bool _permissionRequestAttempted = false;
  HomeownerNotificationPayloadRouter? _routeFromPayload;
  VoidCallback? _ensureMessagingCenterStarted;

  /// Firestore field on `users/{uid}` — union of device tokens for FCM.
  static const String userFcmTokensField = 'fcmTokens';

  void configureHomeownerHooks({
    HomeownerNotificationPayloadRouter? routeFromPayload,
    VoidCallback? ensureMessagingCenterStarted,
  }) {
    _routeFromPayload = routeFromPayload;
    _ensureMessagingCenterStarted = ensureMessagingCenterStarted;
  }

  Future<void> _persistFcmTokenToFirestore(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final trimmed = token.trim();
    if (trimmed.isEmpty) return;
    final stopwatch = Stopwatch()..start();
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        userFcmTokensField: FieldValue.arrayUnion([trimmed]),
        'fcmTokenLastUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      HomeownerLogger.repositoryWriteSuccess(
        feature: _kNotificationFeature,
        route: _kNotificationRoute,
        operation: 'persistFcmTokenToFirestore',
        uid: user.uid,
        traceId: HomeownerLogger.ensureTraceId('notify'),
        durationMs: stopwatch.elapsedMilliseconds,
        fields: {'token': HomeownerLogger.redactToken(trimmed)},
      );
    } catch (e, st) {
      HomeownerLogger.repositoryWriteError(
        feature: _kNotificationFeature,
        route: _kNotificationRoute,
        operation: 'persistFcmTokenToFirestore',
        uid: user.uid,
        traceId: HomeownerLogger.ensureTraceId('notify'),
        durationMs: stopwatch.elapsedMilliseconds,
        error: e,
        stackTrace: st,
        fields: {'token': HomeownerLogger.redactToken(trimmed)},
      );
      await _reportMonitoringError(
        'FCM token Firestore write failed',
        error: e,
        stackTrace: st,
        errorType: 'FcmTokenPersistError',
      );
    }
  }

  Future<void> _syncFcmTokenForSignedInUser() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    final stopwatch = Stopwatch()..start();
    HomeownerLogger.repositoryLoadStart(
      feature: _kNotificationFeature,
      route: _kNotificationRoute,
      operation: 'syncFcmTokenForSignedInUser',
      uid: FirebaseAuth.instance.currentUser?.uid,
      traceId: HomeownerLogger.ensureTraceId('notify'),
    );
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.trim().isNotEmpty) {
        await _persistFcmTokenToFirestore(token.trim());
      }
      HomeownerLogger.repositoryLoadSuccess(
        feature: _kNotificationFeature,
        route: _kNotificationRoute,
        operation: 'syncFcmTokenForSignedInUser',
        uid: FirebaseAuth.instance.currentUser?.uid,
        traceId: HomeownerLogger.ensureTraceId('notify'),
        durationMs: stopwatch.elapsedMilliseconds,
        fields: {'hasToken': token != null && token.trim().isNotEmpty},
      );
    } catch (e, st) {
      HomeownerLogger.repositoryLoadError(
        feature: _kNotificationFeature,
        route: _kNotificationRoute,
        operation: 'syncFcmTokenForSignedInUser',
        uid: FirebaseAuth.instance.currentUser?.uid,
        traceId: HomeownerLogger.ensureTraceId('notify'),
        durationMs: stopwatch.elapsedMilliseconds,
        error: e,
        stackTrace: st,
      );
      await _reportMonitoringError(
        'FCM token fetch or persist failed',
        error: e,
        stackTrace: st,
        errorType: 'FcmTokenSyncError',
      );
    }
  }

  void _ensureFcmTokenRefreshListener() {
    _tokenRefreshSubscription ??= FirebaseMessaging.instance.onTokenRefresh
        .listen((newToken) {
          HomeownerLogger.info('notification_token_refresh_received', {
            'feature': _kNotificationFeature,
            'route': _kNotificationRoute,
            'traceId': HomeownerLogger.ensureTraceId('notify'),
            'uid': FirebaseAuth.instance.currentUser?.uid,
            'token': HomeownerLogger.redactToken(newToken.trim()),
          });
          unawaited(_persistFcmTokenToFirestore(newToken.trim()));
        });
  }

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Minimal init for the FCM background isolate (separate [FlutterLocalNotificationsPlugin]).
  static Future<void> bootstrapLocalNotificationsForIsolate(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    await _createAndroidChannel(plugin);
  }

  static Future<void> _createAndroidChannel(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;

    await android.createNotificationChannel(
      AndroidNotificationChannel(
        kHomeownerFcmAndroidChannelId,
        _kHomeownerFcmAndroidChannelName,
        description: _kHomeownerFcmAndroidChannelDescription,
        importance: Importance.high,
        enableVibration: true,
        vibrationPattern: Int64List.fromList(<int>[0, 200]),
      ),
    );
  }

  static String _titleForMessage(RemoteMessage message) {
    final n = message.notification;
    if (n?.title != null && n!.title!.trim().isNotEmpty) return n.title!.trim();
    final t = message.data['title']?.toString();
    if (t != null && t.trim().isNotEmpty) return t.trim();
    return 'Get Estimates';
  }

  static String _bodyForMessage(RemoteMessage message) {
    final n = message.notification;
    if (n?.body != null && n!.body!.trim().isNotEmpty) return n.body!.trim();
    final b = message.data['body']?.toString();
    if (b != null && b.trim().isNotEmpty) return b.trim();
    return 'You have a new notification.';
  }

  static String? _payloadForMessage(RemoteMessage message) {
    if (message.data.isNotEmpty) {
      try {
        return jsonEncode(message.data);
      } catch (_) {
        return message.messageId;
      }
    }
    return message.messageId;
  }

  static int _notificationIdForMessage(RemoteMessage message) {
    final mid = message.messageId;
    if (mid != null && mid.isNotEmpty) {
      return mid.hashCode & 0x7fffffff;
    }
    return DateTime.now().millisecondsSinceEpoch & 0x7fffffff;
  }

  /// Shows a system notification for [message] using [plugin].
  static Future<void> showRemoteMessageAsLocalNotification(
    FlutterLocalNotificationsPlugin plugin,
    RemoteMessage message,
  ) async {
    final title = _titleForMessage(message);
    final body = _bodyForMessage(message);
    final payload = _payloadForMessage(message);
    final id = _notificationIdForMessage(message);

    final androidDetails = AndroidNotificationDetails(
      kHomeownerFcmAndroidChannelId,
      _kHomeownerFcmAndroidChannelName,
      channelDescription: _kHomeownerFcmAndroidChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    HomeownerLogger.info('notification_local_display_attempt', {
      'feature': _kNotificationFeature,
      'route': _kNotificationRoute,
      'traceId': HomeownerLogger.ensureTraceId('notify'),
      'messageId': message.messageId ?? 'unknown',
      'notificationId': id,
      'dataKeys': message.data.keys.toList(),
    });
    await plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  /// Foreground/local alert for inbound support or fabricator chat messages.
  Future<void> showInboundChatNotification({
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    if (!_initialized || !_supported) return;
    final payload = jsonEncode(data);
    final id = DateTime.now().millisecondsSinceEpoch & 0x7fffffff;

    const androidDetails = AndroidNotificationDetails(
      kHomeownerFcmAndroidChannelId,
      _kHomeownerFcmAndroidChannelName,
      channelDescription: _kHomeownerFcmAndroidChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      await _local.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e, st) {
      HomeownerLogger.error(
        'notification_inbound_chat_display_failed',
        {
          'feature': _kNotificationFeature,
          'route': _kNotificationRoute,
          'traceId': HomeownerLogger.ensureTraceId('notify'),
          'notificationId': id,
          'errorType': e.runtimeType.toString(),
        },
        error: e,
        stackTrace: st,
      );
      await _reportMonitoringError(
        'Inbound chat notification display failed',
        error: e,
        stackTrace: st,
        errorType: 'InboundChatNotificationDisplayError',
      );
    }
  }

  Future<void> _onLocalNotificationResponse(
    NotificationResponse response,
  ) async {
    HomeownerLogger.info('notification_local_response_received', {
      'feature': _kNotificationFeature,
      'route': _kNotificationRoute,
      'traceId': HomeownerLogger.ensureTraceId('notify'),
      'notificationId': response.id,
      'actionId': response.actionId,
      'hasPayload': response.payload?.trim().isNotEmpty == true,
    });
    await _routeFromPayloadString(response.payload);
  }

  Future<void> _routeRemoteMessage(RemoteMessage message) async {
    if (message.data.isEmpty) {
      HomeownerLogger.info('notification_remote_route_skipped_empty_data', {
        'feature': _kNotificationFeature,
        'route': _kNotificationRoute,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
        'messageId': message.messageId ?? 'unknown',
      });
      return;
    }
    await _routePayload(Map<String, dynamic>.from(message.data));
  }

  Future<void> _routePayload(Map<String, dynamic> data) async {
    final routeFromPayload = _routeFromPayload;
    if (routeFromPayload == null) {
      HomeownerLogger.warning('notification_payload_route_skipped_no_hook', {
        'feature': _kNotificationFeature,
        'route': _kNotificationRoute,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
        'payloadKeys': data.keys.toList(),
      });
      return;
    }
    HomeownerLogger.info('notification_payload_route_start', {
      'feature': _kNotificationFeature,
      'route': _kNotificationRoute,
      'traceId': HomeownerLogger.ensureTraceId('notify'),
      'payloadKeys': data.keys.toList(),
      'action': data['action']?.toString(),
    });
    await routeFromPayload(data);
  }

  Future<void> _routeFromPayloadString(String? raw) async {
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        HomeownerLogger.warning('notification_payload_not_json_object', {
          'feature': _kNotificationFeature,
          'route': _kNotificationRoute,
          'traceId': HomeownerLogger.ensureTraceId('notify'),
        });
        return;
      }
      final map = Map<String, dynamic>.from(
        decoded.map((k, v) => MapEntry(k.toString(), v)),
      );
      await _routePayload(map);
    } catch (e, st) {
      HomeownerLogger.error(
        'notification_payload_parse_or_route_failed',
        {
          'feature': _kNotificationFeature,
          'route': _kNotificationRoute,
          'traceId': HomeownerLogger.ensureTraceId('notify'),
          'errorType': e.runtimeType.toString(),
        },
        error: e,
        stackTrace: st,
      );
      await _reportMonitoringError(
        'Notification payload parse or route failed',
        error: e,
        stackTrace: st,
        errorType: 'NotificationPayloadRouteError',
      );
    }
  }

  Future<void> _consumeInitialMessage() async {
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial == null) return;
    HomeownerLogger.info('notification_initial_message_received', {
      'feature': _kNotificationFeature,
      'route': _kNotificationRoute,
      'traceId': HomeownerLogger.ensureTraceId('notify'),
      'messageId': initial.messageId ?? 'unknown',
      'dataKeys': initial.data.keys.toList(),
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_routeRemoteMessage(initial));
    });
  }

  Future<NotificationSettings?> requestPermissionsIfNeeded() async {
    if (!_supported) return null;
    final currentSettings = await FirebaseMessaging.instance
        .getNotificationSettings();
    final currentStatus = currentSettings.authorizationStatus;
    if (!shouldRequestNotificationPermission(
      alreadyAllowed:
          currentStatus == AuthorizationStatus.authorized ||
          currentStatus == AuthorizationStatus.provisional,
      attemptedThisSession: _permissionRequestAttempted,
      isAndroid: defaultTargetPlatform == TargetPlatform.android,
      denied: currentStatus == AuthorizationStatus.denied,
    )) {
      return currentSettings;
    }

    _permissionRequestAttempted = true;

    // One permission owner avoids two prompts after an Android denial.
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    HomeownerLogger.info('notification_permission_result', {
      'feature': _kNotificationFeature,
      'route': _kNotificationRoute,
      'traceId': HomeownerLogger.ensureTraceId('notify'),
      'authorizationStatus': settings.authorizationStatus.name,
    });
    return settings;
  }

  Future<void> initialize({bool requestPermissions = false}) async {
    if (!_supported) return;
    _requestPermissionsOnSignIn |= requestPermissions;
    try {
      await (_initialization ??= _initializeService());
    } catch (_) {
      _initialization = null;
      rethrow;
    }
    if (requestPermissions) await _prepareSignedInDevice();
  }

  Future<void> _prepareSignedInDevice() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    try {
      if (_requestPermissionsOnSignIn) await requestPermissionsIfNeeded();
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'notification_permission_request_failed',
        {
          'feature': _kNotificationFeature,
          'route': _kNotificationRoute,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
    }
    await _syncFcmTokenForSignedInUser();
  }

  Future<void> _initializeService() async {
    if (!_supported) {
      HomeownerLogger.info('notification_init_skipped_unsupported_platform', {
        'feature': _kNotificationFeature,
        'route': _kNotificationRoute,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
      });
      return;
    }

    if (!_initialized) {
      HomeownerLogger.info('notification_init_start', {
        'feature': _kNotificationFeature,
        'route': _kNotificationRoute,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
      });
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          unawaited(_onLocalNotificationResponse(response));
        },
      );

      await _createAndroidChannel(_local);

      final launch = await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        final payload = launch?.notificationResponse?.payload;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_routeFromPayloadString(payload));
        });
      }

      await _syncFcmTokenForSignedInUser();
      _ensureFcmTokenRefreshListener();

      await _authSubscription?.cancel();
      _authSubscription = FirebaseAuth.instance.authStateChanges().listen((_) {
        unawaited(_prepareSignedInDevice());
      });

      await _onMessageSubscription?.cancel();
      _onMessageSubscription = FirebaseMessaging.onMessage.listen(
        _onForegroundMessage,
      );

      await _onMessageOpenedSubscription?.cancel();
      _onMessageOpenedSubscription = FirebaseMessaging.onMessageOpenedApp
          .listen((message) {
            HomeownerLogger.info('notification_message_opened_app', {
              'feature': _kNotificationFeature,
              'route': _kNotificationRoute,
              'traceId': HomeownerLogger.ensureTraceId('notify'),
              'messageId': message.messageId ?? 'unknown',
              'dataKeys': message.data.keys.toList(),
            });
            unawaited(_routeRemoteMessage(message));
          });

      unawaited(_consumeInitialMessage());

      _ensureMessagingCenterStarted?.call();

      _initialized = true;
      HomeownerLogger.info('notification_init_success', {
        'feature': _kNotificationFeature,
        'route': _kNotificationRoute,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
      });
    }
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (e, st) {
      HomeownerLogger.warning(
        'notification_haptic_failed',
        {
          'feature': _kNotificationFeature,
          'route': _kNotificationRoute,
          'traceId': HomeownerLogger.ensureTraceId('notify'),
          'messageId': message.messageId ?? 'unknown',
        },
        error: e,
        stackTrace: st,
      );
    }
    try {
      HomeownerLogger.info('notification_foreground_message_received', {
        'feature': _kNotificationFeature,
        'route': _kNotificationRoute,
        'traceId': HomeownerLogger.ensureTraceId('notify'),
        'messageId': message.messageId ?? 'unknown',
        'dataKeys': message.data.keys.toList(),
      });
      await showRemoteMessageAsLocalNotification(_local, message);
    } catch (e, st) {
      HomeownerLogger.error(
        'notification_foreground_display_failed',
        {
          'feature': _kNotificationFeature,
          'route': _kNotificationRoute,
          'traceId': HomeownerLogger.ensureTraceId('notify'),
          'messageId': message.messageId ?? 'unknown',
          'errorType': e.runtimeType.toString(),
        },
        error: e,
        stackTrace: st,
      );
      await _reportMonitoringError(
        'Foreground notification display failed',
        error: e,
        stackTrace: st,
        errorType: 'ForegroundNotificationDisplayError',
        customData: {'messageId': message.messageId ?? 'unknown'},
      );
    }
  }

  /// Call from tests or if you add explicit teardown.
  Future<void> dispose() async {
    await _onMessageSubscription?.cancel();
    await _onMessageOpenedSubscription?.cancel();
    await _authSubscription?.cancel();
    await _tokenRefreshSubscription?.cancel();
    _onMessageSubscription = null;
    _onMessageOpenedSubscription = null;
    _authSubscription = null;
    _tokenRefreshSubscription = null;
    _initialized = false;
    _initialization = null;
    _requestPermissionsOnSignIn = false;
  }
}
