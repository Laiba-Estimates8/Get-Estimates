import 'package:app/core/logging/fabricator_logger.dart';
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
  RouteLoggingCoordinator._({FirebaseAuth? auth}) : _auth = auth;

  static final RouteLoggingCoordinator instance = RouteLoggingCoordinator._(
    auth: FirebaseAuth.instance,
  );

  factory RouteLoggingCoordinator.forTest() {
    return RouteLoggingCoordinator._();
  }

  final FirebaseAuth? _auth;
  final Map<String, RouteLogPageState> _pendingStarts =
      <String, RouteLogPageState>{};

  String? _currentRoute;

  void debugResetState() {
    _pendingStarts.clear();
    _currentRoute = null;
  }

  NavigatorObserver buildObserver() {
    return _RouteLoggingObserver(this);
  }

  RouteLogPageState ensureNavigationStart(GoRouterState state) {
    final pageKey = state.pageKey.value;
    final existing = _pendingStarts[pageKey];
    if (existing != null) {
      return existing;
    }

    final path = _pathForState(state);
    final routeName = _routeNameForState(state);
    final fromRoute = _currentRoute;
    final traceId = _traceIdForState(state);
    final snapshot = RouteLogPageState(
      pageKey: pageKey,
      routeName: routeName,
      path: path,
      feature: inferFeatureFromPath(path),
      traceId: traceId,
      startedAtMicros: DateTime.now().microsecondsSinceEpoch,
      fromRoute: fromRoute,
      uid: _auth?.currentUser?.uid,
    );
    FabricatorLogger.activateTrace(traceId);
    _pendingStarts[pageKey] = snapshot;
    FabricatorLogger.info(
      'route_navigate_start',
      _routeFields(
        snapshot,
        fromRoute: snapshot.fromRoute,
        toRoute: snapshot.path,
      ),
    );
    return snapshot;
  }

  void logRedirect(GoRouterState state, String targetLocation) {
    final path = _pathForState(state);
    final traceId = _traceIdForState(state);
    FabricatorLogger.activateTrace(traceId);
    final snapshot = RouteLogPageState(
      pageKey: state.pageKey.value,
      routeName: _routeNameForState(state),
      path: path,
      feature: inferFeatureFromPath(path),
      traceId: traceId,
      startedAtMicros: DateTime.now().microsecondsSinceEpoch,
      fromRoute: _currentRoute,
      uid: _auth?.currentUser?.uid,
    );
    final fields = _routeFields(
      snapshot,
      fromRoute: snapshot.fromRoute,
      toRoute: targetLocation,
    );
    FabricatorLogger.info('route_redirect', fields);
    FabricatorLogger.warning('route_blocked', fields);
  }

  void onPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final payload = _routePayload(route);
    if (payload == null) return;
    final durationMs = _durationMs(payload.startedAtMicros);
    _currentRoute = payload.path;
    _pendingStarts.remove(payload.pageKey);
    FabricatorLogger.info(
      'route_navigate_complete',
      _routeFields(
        payload,
        uid: payload.uid ?? _auth?.currentUser?.uid,
        durationMs: durationMs,
        fromRoute: _routeName(previousRoute) ?? payload.fromRoute,
        toRoute: payload.path,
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
    FabricatorLogger.info(
      'route_pop',
      _routeFields(
        payload,
        uid: payload.uid ?? _auth?.currentUser?.uid,
        fromRoute: payload.path,
        toRoute: _routeName(previousRoute),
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

  Map<String, Object?> _routeFields(
    RouteLogPageState payload, {
    String? uid,
    int? durationMs,
    String? fromRoute,
    String? toRoute,
  }) {
    return <String, Object?>{
      'feature': payload.feature,
      'route': payload.path,
      'uid': uid ?? payload.uid,
      'traceId': payload.traceId,
      'durationMs': durationMs,
      'routeName': payload.routeName,
      'path': payload.path,
      'fromRoute': fromRoute,
      'toRoute': toRoute,
    };
  }

  String _pathForState(GoRouterState state) {
    final uri = state.uri.toString();
    return uri.isEmpty ? state.matchedLocation : uri;
  }

  String _routeNameForState(GoRouterState state) {
    return state.name ?? state.topRoute?.name ?? state.matchedLocation;
  }

  String _traceIdForState(GoRouterState state) {
    final incomingTraceId = _traceIdFromExtra(state.extra);
    final traceId = incomingTraceId ?? FabricatorLogger.traceId('route');
    return traceId;
  }

  String? _traceIdFromExtra(Object? extra) {
    if (extra == null) return null;
    if (extra is Map) {
      return _stringValue(extra['traceId']);
    }
    try {
      final Object? value = (extra as dynamic).toArgumentsMap();
      if (value is Map) {
        return _stringValue(value['traceId']);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  String? _stringValue(Object? value) {
    final normalized = value?.toString().trim();
    if (normalized == null || normalized.isEmpty) return null;
    return normalized;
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
