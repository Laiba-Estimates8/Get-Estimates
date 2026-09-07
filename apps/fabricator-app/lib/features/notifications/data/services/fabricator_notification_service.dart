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
  // FCM already displays notification payloads in the background.
  if (message.notification != null) return;
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final plugin = FlutterLocalNotificationsPlugin();
  await FabricatorNotificationService.initializeLocalPlugin(plugin);
  await FabricatorNotificationService.showMessage(plugin, message);
}

class FabricatorNotificationService with WidgetsBindingObserver {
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
  Timer? _tokenRetry;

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
    WidgetsBinding.instance.addObserver(this);
    _tokenRetry = Timer.periodic(
      const Duration(minutes: 5),
      (_) => unawaited(_syncCurrentToken()),
    );
    unawaited(_syncCurrentToken());
    unawaited(
      _requestPermission().catchError((Object error) {
        FabricatorLogger.warning('notification_permission_failed', {
          'errorCode': error.runtimeType.toString(),
        });
      }),
    );
    final localLaunch = await _local.getNotificationAppLaunchDetails();
    if (localLaunch?.didNotificationLaunchApp == true) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(
          _routeEncodedPayload(localLaunch?.notificationResponse?.payload),
        ),
      );
    }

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
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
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
    final body =
        message.notification?.body ??
        message.data['body'] ??
        message.data['message'];
    if ((title ?? '').toString().trim().isEmpty &&
        (body ?? '').toString().trim().isEmpty) {
      return;
    }
    await plugin.show(
      id: message.messageId.hashCode,
      title: title?.toString(),
      body: body?.toString(),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          kFabricatorNotificationChannelId,
          'Alerts and updates',
          channelDescription:
              'Project, bid, message, and account notifications.',
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(body?.toString() ?? ''),
        ),
        iOS: const DarwinNotificationDetails(),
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
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final token = await FirebaseMessaging.instance.getToken().timeout(
        const Duration(seconds: 3),
      );
      if (token != null) await _persistToken(token, expectedUid: uid);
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

  Future<void> _persistToken(String token, {String? expectedUid}) async {
    final user = FirebaseAuth.instance.currentUser;
    final normalized = token.trim();
    if (user == null ||
        normalized.isEmpty ||
        (expectedUid != null && user.uid != expectedUid)) {
      return;
    }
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
    Object? decoded;
    try {
      decoded = jsonDecode(encoded);
    } on FormatException {
      return;
    }
    if (decoded is Map) {
      await _routePayload(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
    }
  }

  Future<void> _routePayload(Map<String, dynamic> payload) async {
    await _router?.call(payload);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_syncCurrentToken());
  }

  Future<void> dispose() async {
    _tokenRetry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _refreshSubscription?.cancel();
    await _authSubscription?.cancel();
    _initialized = false;
  }
}
