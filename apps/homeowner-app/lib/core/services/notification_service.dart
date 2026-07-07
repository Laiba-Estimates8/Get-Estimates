import 'dart:async';
import 'dart:convert';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/firebase_options.dart';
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
    appDebugLog(
      '[NotificationService] Monitoring report failed: $monitoringError',
    );
    appDebugStack(stackTrace: monitoringStackTrace);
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
  appDebugLog(
    '[FCM background] received messageId=${message.messageId ?? 'unknown'}',
  );
  try {
    final plugin = FlutterLocalNotificationsPlugin();
    await NotificationService.bootstrapLocalNotificationsForIsolate(plugin);
    await NotificationService.showRemoteMessageAsLocalNotification(
      plugin,
      message,
    );
  } catch (e, st) {
    appDebugLog('[FCM background] display failed: $e');
    appDebugStack(stackTrace: st);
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
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        userFcmTokensField: FieldValue.arrayUnion([trimmed]),
        'fcmTokenLastUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      appDebugLog('[NotificationService] FCM token stored for signed-in user');
    } catch (e, st) {
      appDebugLog('[NotificationService] FCM token Firestore write failed: $e');
      appDebugStack(stackTrace: st);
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
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.trim().isNotEmpty) {
        await _persistFcmTokenToFirestore(token.trim());
      }
    } catch (e, st) {
      appDebugLog('[NotificationService] getToken / persist failed: $e');
      appDebugStack(stackTrace: st);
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
          appDebugLog('[NotificationService] FCM onTokenRefresh');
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
        iOS: DarwinInitializationSettings(),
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

    const androidDetails = AndroidNotificationDetails(
      kHomeownerFcmAndroidChannelId,
      _kHomeownerFcmAndroidChannelName,
      channelDescription: _kHomeownerFcmAndroidChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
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
      appDebugLog('[NotificationService] inbound chat show failed: $e');
      appDebugStack(stackTrace: st);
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
    appDebugLog(
      '[NotificationService] onDidReceiveNotificationResponse '
      'id=${response.id} actionId=${response.actionId}',
    );
    await _routeFromPayloadString(response.payload);
  }

  Future<void> _routeRemoteMessage(RemoteMessage message) async {
    if (message.data.isEmpty) {
      appDebugLog('[NotificationService] remote open: empty data, skip route');
      return;
    }
    await _routePayload(Map<String, dynamic>.from(message.data));
  }

  Future<void> _routePayload(Map<String, dynamic> data) async {
    final routeFromPayload = _routeFromPayload;
    if (routeFromPayload == null) {
      appDebugLog('[NotificationService] payload route skipped: no hook');
      return;
    }
    await routeFromPayload(data);
  }

  Future<void> _routeFromPayloadString(String? raw) async {
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        appDebugLog('[NotificationService] payload not a JSON object');
        return;
      }
      final map = Map<String, dynamic>.from(
        decoded.map((k, v) => MapEntry(k.toString(), v)),
      );
      await _routePayload(map);
    } catch (e, st) {
      appDebugLog('[NotificationService] payload parse/route failed: $e');
      appDebugStack(stackTrace: st);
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
    appDebugLog(
      '[NotificationService] getInitialMessage received: ${initial.messageId ?? 'unknown'}',
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_routeRemoteMessage(initial));
    });
  }

  Future<NotificationSettings?> requestPermissionsIfNeeded() async {
    if (!_supported) return null;
    final currentSettings = await FirebaseMessaging.instance
        .getNotificationSettings();
    final currentStatus = currentSettings.authorizationStatus;
    if (currentStatus == AuthorizationStatus.authorized ||
        currentStatus == AuthorizationStatus.provisional) {
      return currentSettings;
    }
    if (_permissionRequestAttempted ||
        currentStatus == AuthorizationStatus.denied) {
      return currentSettings;
    }

    _permissionRequestAttempted = true;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();
    }

    final iosPlugin = _local
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    await iosPlugin?.requestPermissions(alert: true, badge: true, sound: true);

    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    appDebugLog(
      '[NotificationService] FCM requestPermission: ${settings.authorizationStatus}',
    );
    return settings;
  }

  Future<void> initialize({bool requestPermissions = false}) async {
    if (!_supported) {
      appDebugLog('[NotificationService] skip init (unsupported platform)');
      return;
    }

    if (!_initialized) {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (response) {
          unawaited(_onLocalNotificationResponse(response));
        },
      );

      await _createAndroidChannel(_local);

      await _syncFcmTokenForSignedInUser();
      _ensureFcmTokenRefreshListener();

      await _authSubscription?.cancel();
      _authSubscription = FirebaseAuth.instance.authStateChanges().listen((_) {
        unawaited(_syncFcmTokenForSignedInUser());
      });

      await _onMessageSubscription?.cancel();
      _onMessageSubscription = FirebaseMessaging.onMessage.listen(
        _onForegroundMessage,
      );

      await _onMessageOpenedSubscription?.cancel();
      _onMessageOpenedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((
        message,
      ) {
        appDebugLog(
          '[NotificationService] onMessageOpenedApp: ${message.messageId ?? 'unknown'}',
        );
        unawaited(_routeRemoteMessage(message));
      });

      unawaited(_consumeInitialMessage());

      _ensureMessagingCenterStarted?.call();

      _initialized = true;
      appDebugLog('[NotificationService] initialized');
    }

    if (requestPermissions) {
      await requestPermissionsIfNeeded();
    }
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (e, st) {
      appDebugLog('[NotificationService] haptic failed: $e');
      appDebugStack(stackTrace: st);
    }
    try {
      await showRemoteMessageAsLocalNotification(_local, message);
    } catch (e, st) {
      appDebugLog('[NotificationService] foreground show failed: $e');
      appDebugStack(stackTrace: st);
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
  }
}
