import 'dart:math';

import 'package:app/core/logging/app_logger.dart';
import 'package:app/core/logging/log_metadata.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class RouteLogPageState {
  const RouteLogPageState({
    required this.pageKey,
    required this.routeName,
    required this.path,
    required this.feature,
    required this.traceId,
    required this.startedAtMicros,
    required this.fromRoute,
    required this.uid,
  });

  final String pageKey;
  final String routeName;
  final String path;
  final String feature;
  final String traceId;
  final int startedAtMicros;
  final String? fromRoute;
  final String? uid;
}

class RouteLoggingCoordinator {
  RouteLoggingCoordinator._({
    required AppLogger logger,
    required FirebaseAuth auth,
  }) : _logger = logger,
       _auth = auth;

  static final RouteLoggingCoordinator instance = RouteLoggingCoordinator._(
    logger: FabricatorAppLogger.instance,
    auth: FirebaseAuth.instance,
  );

  final AppLogger _logger;
  final FirebaseAuth _auth;
  final Map<String, RouteLogPageState> _pendingStarts =
      <String, RouteLogPageState>{};
  final Random _random = Random();

  String? _currentRoute;

  NavigatorObserver buildObserver() {
    return _RouteLoggingObserver(this);
  }

  RouteLogPageState ensureNavigationStart(GoRouterState state) {
    final pageKey = state.pageKey.value;
    final existing = _pendingStarts[pageKey];
    if (existing != null) {
      return existing;
    }

    final path = state.uri.toString().isEmpty ? state.matchedLocation : state.uri.toString();
    final routeName = state.name ?? state.topRoute?.name ?? state.matchedLocation;
    final fromRoute = _currentRoute;
    final snapshot = RouteLogPageState(
      pageKey: pageKey,
      routeName: routeName,
      path: path,
      feature: inferFeatureFromPath(path),
      traceId: _nextTraceId(),
      startedAtMicros: DateTime.now().microsecondsSinceEpoch,
      fromRoute: fromRoute,
      uid: _auth.currentUser?.uid,
    );
    _pendingStarts[pageKey] = snapshot;
    _logger.info(
      'route_navigate_start',
      metadata: LogMetadata(
        feature: snapshot.feature,
        route: snapshot.path,
        uid: snapshot.uid,
        traceId: snapshot.traceId,
        values: <String, Object?>{
          'routeName': snapshot.routeName,
          'path': snapshot.path,
          'fromRoute': snapshot.fromRoute,
          'toRoute': snapshot.path,
        },
      ),
    );
    return snapshot;
  }

  void logRedirect(GoRouterState state, String targetLocation) {
    final path = state.uri.toString().isEmpty ? state.matchedLocation : state.uri.toString();
    final routeName = state.name ?? state.topRoute?.name ?? state.matchedLocation;
    final traceId = _nextTraceId();
    final uid = _auth.currentUser?.uid;
    final feature = inferFeatureFromPath(path);
    final metadata = LogMetadata(
      feature: feature,
      route: path,
      uid: uid,
      traceId: traceId,
      values: <String, Object?>{
        'routeName': routeName,
        'path': path,
        'fromRoute': _currentRoute,
        'toRoute': targetLocation,
      },
    );
    _logger.info('route_redirect', metadata: metadata);
    _logger.warn('route_blocked', metadata: metadata);
  }

  void onPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final payload = _routePayload(route);
    if (payload == null) return;
    final durationMs = _durationMs(payload.startedAtMicros);
    _currentRoute = payload.path;
    _pendingStarts.remove(payload.pageKey);
    _logger.info(
      'route_navigate_complete',
      metadata: LogMetadata(
        feature: payload.feature,
        route: payload.path,
        uid: payload.uid ?? _auth.currentUser?.uid,
        traceId: payload.traceId,
        durationMs: durationMs,
        values: <String, Object?>{
          'routeName': payload.routeName,
          'path': payload.path,
          'fromRoute': _routeName(previousRoute) ?? payload.fromRoute,
          'toRoute': payload.path,
        },
      ),
    );
  }

  void onReplace(Route<dynamic>? newRoute, Route<dynamic>? oldRoute) {
    if (newRoute == null) return;
    onPush(newRoute, oldRoute);
  }

  void onPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final payload = _routePayload(route);
    if (payload == null) return;
    _currentRoute = _routeName(previousRoute);
    _pendingStarts.remove(payload.pageKey);
    _logger.info(
      'route_pop',
      metadata: LogMetadata(
        feature: payload.feature,
        route: payload.path,
        uid: payload.uid ?? _auth.currentUser?.uid,
        traceId: payload.traceId,
        values: <String, Object?>{
          'routeName': payload.routeName,
          'path': payload.path,
          'fromRoute': payload.path,
          'toRoute': _routeName(previousRoute),
        },
      ),
    );
  }

  String inferFeatureFromPath(String path) {
    final normalized = path.toLowerCase();
    if (normalized == '/' ||
        normalized.contains('login') ||
        normalized.contains('otp') ||
        normalized.contains('password') ||
        normalized.contains('verification') ||
        normalized.contains('approval') ||
        normalized.contains('onboarding')) {
      return 'auth';
    }
    if (normalized.contains('projects') || normalized.contains('bids')) {
      return 'projects';
    }
    if (normalized.contains('messages') ||
        normalized.contains('chat') ||
        normalized.contains('help')) {
      return 'messaging';
    }
    if (normalized.contains('profile')) {
      return 'profile';
    }
    if (normalized.contains('notification')) {
      return 'notifications';
    }
    if (normalized.contains('gallery') || normalized.contains('inspiration')) {
      return 'gallery';
    }
    if (normalized.contains('estimate') ||
        normalized.contains('calculate') ||
        normalized.contains('windows') ||
        normalized.contains('aluminum') ||
        normalized.contains('safety-grills') ||
        normalized.contains('main-gate') ||
        normalized.contains('wardrobe-panels')) {
      return 'estimates';
    }
    if (normalized.contains('/role/fabricator')) {
      return 'shell';
    }
    return 'router';
  }

  String _nextTraceId() {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final random = _random.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return 'rt-$timestamp-$random';
  }

  int _durationMs(int startedAtMicros) {
    final elapsed = DateTime.now().microsecondsSinceEpoch - startedAtMicros;
    return (elapsed / Duration.microsecondsPerMillisecond).round();
  }

  RouteLogPageState? _routePayload(Route<dynamic> route) {
    final arguments = route.settings.arguments;
    if (arguments is RouteLogPageState) {
      return arguments;
    }
    return null;
  }

  String? _routeName(Route<dynamic>? route) {
    if (route == null) return null;
    final arguments = route.settings.arguments;
    if (arguments is RouteLogPageState) {
      return arguments.path;
    }
    final name = route.settings.name;
    if (name == null || name.isEmpty) return null;
    return name;
  }
}

class _RouteLoggingObserver extends NavigatorObserver {
  _RouteLoggingObserver(this._coordinator);

  final RouteLoggingCoordinator _coordinator;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _coordinator.onPush(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _coordinator.onReplace(newRoute, oldRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _coordinator.onPop(route, previousRoute);
  }
}
