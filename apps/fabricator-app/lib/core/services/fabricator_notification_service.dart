import 'dart:async';
import 'dart:convert';

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

const String kFabricatorNotificationChannelId = 'fabricator_fcm_high_priority';

typedef FabricatorNotificationRouter =
    FutureOr<void> Function(Map<String, dynamic> payload);

@pragma('vm:entry-point')
Future<void> fabricatorFirebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final plugin = FlutterLocalNotificationsPlugin();
  await FabricatorNotificationService.initializeLocalPlugin(plugin);
  await FabricatorNotificationService.showMessage(plugin, message);
}

class FabricatorNotificationService {
  FabricatorNotificationService._();

  static final instance = FabricatorNotificationService._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _refreshSubscription;
  StreamSubscription<User?>? _authSubscription;
  FabricatorNotificationRouter? _router;
  bool _initialized = false;

  static bool get _isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize({FabricatorNotificationRouter? router}) async {
    _router = router ?? _router;
    if (!_isSupported || _initialized) return;

    await initializeLocalPlugin(
      _local,
      onResponse: (response) => _routeEncodedPayload(response.payload),
    );
    await _requestPermission();

    _refreshSubscription = FirebaseMessaging.instance.onTokenRefresh.listen(
      (token) => unawaited(_persistToken(token)),
    );
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      (_) => unawaited(_syncCurrentToken()),
    );
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      (message) => unawaited(showMessage(_local, message)),
    );
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => unawaited(_routePayload(message.data)),
    );
    _initialized = true;
    unawaited(_syncCurrentToken());

    final initialMessage = await FirebaseMessaging.instance
        .getInitialMessage()
        .timeout(const Duration(seconds: 3), onTimeout: () => null);
    if (initialMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_routePayload(initialMessage.data));
      });
    }
  }

  static Future<void> initializeLocalPlugin(
    FlutterLocalNotificationsPlugin plugin, {
    DidReceiveNotificationResponseCallback? onResponse,
  }) async {
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: onResponse,
    );
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        kFabricatorNotificationChannelId,
        'Alerts and updates',
        description: 'Project, bid, message, and account notifications.',
        importance: Importance.high,
      ),
    );
  }

  static Future<void> showMessage(
    FlutterLocalNotificationsPlugin plugin,
    RemoteMessage message,
  ) async {
    final title = message.notification?.title ?? message.data['title'];
    final body = message.notification?.body ?? message.data['body'];
    if ((title ?? '').toString().trim().isEmpty &&
        (body ?? '').toString().trim().isEmpty) {
      return;
    }
    await plugin.show(
      id: message.messageId.hashCode,
      title: title?.toString(),
      body: body?.toString(),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          kFabricatorNotificationChannelId,
          'Alerts and updates',
          channelDescription:
              'Project, bid, message, and account notifications.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: jsonEncode(message.data),
    );
  }

  Future<void> _requestPermission() async {
    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> _syncCurrentToken() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    try {
      final token = await FirebaseMessaging.instance.getToken().timeout(
        const Duration(seconds: 3),
      );
      if (token != null) await _persistToken(token);
    } on TimeoutException {
      FabricatorLogger.warning('notification_token_lookup_timeout', {
        'feature': 'notifications',
        'route': 'notification_service',
        'errorCode': 'timeout',
      });
    } on FirebaseException catch (error) {
      FabricatorLogger.warning('notification_token_lookup_failed', {
        'feature': 'notifications',
        'route': 'notification_service',
        'errorCode': error.code,
      });
    }
  }

  Future<void> _persistToken(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    final normalized = token.trim();
    if (user == null || normalized.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
            'fcmTokens': FieldValue.arrayUnion([normalized]),
            'fcmTokenLastUpdatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 3));
    } on TimeoutException {
      FabricatorLogger.warning('notification_token_sync_timeout', {
        'feature': 'notifications',
        'route': 'notification_service',
        'uid': user.uid,
        'errorCode': 'timeout',
      });
    } on FirebaseException catch (error) {
      FabricatorLogger.error('notification_token_sync_failed', {
        'feature': 'notifications',
        'route': 'notification_service',
        'uid': user.uid,
        'errorCode': error.code,
      });
    }
  }

  Future<void> removeCurrentDeviceToken() async {
    if (!_isSupported) return;
    final user = FirebaseAuth.instance.currentUser;
    final token = await FirebaseMessaging.instance.getToken().timeout(
      const Duration(seconds: 3),
    );
    if (user == null || token == null || token.trim().isEmpty) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set({
          'fcmTokens': FieldValue.arrayRemove([token.trim()]),
          'fcmTokenLastUpdatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true))
        .timeout(const Duration(seconds: 3));
  }

  Future<void> _routeEncodedPayload(String? encoded) async {
    if (encoded == null || encoded.trim().isEmpty) return;
    final decoded = jsonDecode(encoded);
    if (decoded is Map) {
      await _routePayload(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
    }
  }

  Future<void> _routePayload(Map<String, dynamic> payload) async {
    await _router?.call(payload);
  }

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _refreshSubscription?.cancel();
    await _authSubscription?.cancel();
    _initialized = false;
  }
}
