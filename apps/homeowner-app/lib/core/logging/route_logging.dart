import 'package:app/core/logging/homeowner_logger.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

class HomeownerRouteLogState {
  const HomeownerRouteLogState({
    required this.routeName,
    required this.path,
    required this.feature,
    required this.traceId,
    required this.startedAtMicros,
    required this.fromRoute,
    required this.uid,
  });

  final String routeName;
  final String path;
  final String feature;
  final String traceId;
  final int startedAtMicros;
  final String? fromRoute;
  final String? uid;
}

class HomeownerLoggedPageRoute<T> extends PageRouteBuilder<T> {
  HomeownerLoggedPageRoute({
    required this.logState,
    required this.coordinator,
    required Widget child,
    required super.settings,
    required super.transitionDuration,
  }) : super(
         opaque: true,
         reverseTransitionDuration: transitionDuration,
         pageBuilder: (context, animation, secondaryAnimation) {
           return _HomeownerRouteLogScope(
             coordinator: coordinator,
             logState: logState,
             child: child,
           );
         },
         transitionsBuilder: (context, animation, secondaryAnimation, child) =>
             child,
       );

  final HomeownerRouteLogState logState;
  final HomeownerRouteLoggingCoordinator coordinator;
}

Widget wrapHomeownerLoggedChild({
  required HomeownerRouteLoggingCoordinator coordinator,
  required HomeownerRouteLogState logState,
  required Widget child,
}) {
  return _HomeownerRouteLogScope(
    coordinator: coordinator,
    logState: logState,
    child: child,
  );
}

class HomeownerRouteLoggingCoordinator {
  HomeownerRouteLoggingCoordinator._({this._auth});

  static HomeownerRouteLoggingCoordinator? _instance;

  static HomeownerRouteLoggingCoordinator get instance =>
      _instance ??= HomeownerRouteLoggingCoordinator._(
        auth: Firebase.apps.isEmpty ? null : FirebaseAuth.instance,
      );

  static String? get debugCurrentRoutePath => _instance?._currentRoute;

  factory HomeownerRouteLoggingCoordinator.forTest() {
    return HomeownerRouteLoggingCoordinator._();
  }

  final FirebaseAuth? _auth;
  final Set<String> _completedTraces = <String>{};
  String? _currentRoute;

  String? get currentRoutePath => _currentRoute;

  NavigatorObserver buildObserver() => _HomeownerRouteLoggingObserver(this);

  void debugResetState() {
    _completedTraces.clear();
    _currentRoute = null;
  }

  HomeownerRouteLogState startRoute(
    RouteSettings settings, {
    String? explicitPath,
    Object? traceSource,
  }) {
    final path = explicitPath ?? settings.name ?? '(unknown)';
    final routeName = settings.name ?? path;
    final fromRoute = _currentRoute;
    final traceId =
        _traceIdFromObject(traceSource ?? settings.arguments) ??
        HomeownerLogger.traceId('route');
    final snapshot = HomeownerRouteLogState(
      routeName: routeName,
      path: path,
      feature: inferHomeownerFeatureFromPath(path),
      traceId: traceId,
      startedAtMicros: DateTime.now().microsecondsSinceEpoch,
      fromRoute: fromRoute,
      uid: _auth?.currentUser?.uid,
    );
    HomeownerLogger.activateTrace(traceId);
    HomeownerLogger.info(
      'route_navigate_start',
      _routeFields(snapshot, fromRoute: fromRoute, toRoute: path),
    );
    return snapshot;
  }

  void completeRoute(HomeownerRouteLogState state) {
    if (_completedTraces.contains(state.traceId)) return;
    _completedTraces.add(state.traceId);
    _currentRoute = state.path;
    HomeownerLogger.activateTrace(state.traceId);
    HomeownerLogger.info(
      'route_navigate_complete',
      _routeFields(
        state,
        uid: state.uid ?? _auth?.currentUser?.uid,
        durationMs: _durationMs(state.startedAtMicros),
        fromRoute: state.fromRoute,
        toRoute: state.path,
      ),
    );
  }

  void onPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final state = _routeState(route);
    if (state == null) return;
    _currentRoute = _routeName(previousRoute);
    HomeownerLogger.activateTrace(state.traceId);
    HomeownerLogger.info(
      'route_pop',
      _routeFields(
        state,
        uid: state.uid ?? _auth?.currentUser?.uid,
        fromRoute: state.path,
        toRoute: _routeName(previousRoute),
      ),
    );
  }

  void logBlockedRoute({
    required String routeName,
    String? fallbackRouteName,
    Object? arguments,
    String? message,
  }) {
    final path = routeName.trim().isEmpty ? '(unknown)' : routeName.trim();
    final traceId =
        _traceIdFromObject(arguments) ?? HomeownerLogger.traceId('blocked');
    HomeownerLogger.activateTrace(traceId);
    HomeownerLogger.warning('route_blocked', <String, Object?>{
      'feature': inferHomeownerFeatureFromPath(path),
      'route': path,
      'traceId': traceId,
      'routeName': routeName,
      'path': path,
      'fromRoute': _currentRoute,
      'toRoute': fallbackRouteName,
      if (message != null && message.trim().isNotEmpty) 'message': message,
    });
  }

  void logFirstFrameAfterPaint(Object typeLabel) {
    final label = typeLabel is Type ? typeLabel.toString() : '$typeLabel';
    HomeownerLogger.debug('route_first_frame', <String, Object?>{
      'feature': 'router',
      'route': _currentRoute ?? '(unknown)',
      'traceId': HomeownerLogger.activeTraceId,
      'widget': label,
    });
  }

  Map<String, Object?> _routeFields(
    HomeownerRouteLogState state, {
    String? uid,
    int? durationMs,
    String? fromRoute,
    String? toRoute,
  }) {
    return <String, Object?>{
      'feature': state.feature,
      'route': state.path,
      'uid': uid ?? state.uid,
      'traceId': state.traceId,
      'durationMs': durationMs,
      'routeName': state.routeName,
      'path': state.path,
      'fromRoute': fromRoute,
      'toRoute': toRoute,
    };
  }

  String? _traceIdFromObject(Object? value) {
    if (value == null) return null;
    if (value is Map) {
      final traceId = value['traceId']?.toString().trim();
      return traceId == null || traceId.isEmpty ? null : traceId;
    }
    return null;
  }

  int _durationMs(int startedAtMicros) {
    final elapsed = DateTime.now().microsecondsSinceEpoch - startedAtMicros;
    return (elapsed / Duration.microsecondsPerMillisecond).round();
  }

  HomeownerRouteLogState? _routeState(Route<dynamic> route) {
    if (route is HomeownerLoggedPageRoute<dynamic>) {
      return route.logState;
    }
    final routeName = route.settings.name;
    if (routeName == null || routeName.isEmpty) {
      return null;
    }
    final traceId =
        _traceIdFromObject(route.settings.arguments) ??
        HomeownerLogger.activeTraceId ??
        HomeownerLogger.traceId('route');
    return HomeownerRouteLogState(
      routeName: routeName,
      path: routeName,
      feature: inferHomeownerFeatureFromPath(routeName),
      traceId: traceId,
      startedAtMicros: DateTime.now().microsecondsSinceEpoch,
      fromRoute: _currentRoute,
      uid: _auth?.currentUser?.uid,
    );
  }

  String? _routeName(Route<dynamic>? route) {
    if (route == null) return null;
    final state = _routeState(route);
    if (state != null) return state.path;
    final name = route.settings.name;
    if (name == null || name.isEmpty) return null;
    return name;
  }
}

String inferHomeownerFeatureFromPath(String path) {
  final normalized = path.toLowerCase();
  if (normalized == '/' ||
      normalized.contains('login') ||
      normalized.contains('otp') ||
      normalized.contains('sign-in') ||
      normalized.contains('sign-up') ||
      normalized.contains('onboarding')) {
    return 'auth';
  }
  if (normalized.contains('notification')) {
    return 'notifications';
  }
  if (normalized.contains('message') || normalized.contains('chat')) {
    return 'messaging';
  }
  if (normalized.contains('profile')) {
    return 'profile';
  }
  if (normalized.contains('project') || normalized.contains('bid')) {
    return 'projects';
  }
  if (normalized.contains('estimate') ||
      normalized.contains('calculate') ||
      normalized.contains('designer') ||
      normalized.contains('preview') ||
      normalized.contains('checkout')) {
    return 'estimates';
  }
  if (normalized.contains('gallery') || normalized.contains('inspiration')) {
    return 'gallery';
  }
  if (normalized.contains('/role/home-owner')) {
    return 'shell';
  }
  return 'router';
}

class _HomeownerRouteLoggingObserver extends NavigatorObserver {
  _HomeownerRouteLoggingObserver(this._coordinator);

  final HomeownerRouteLoggingCoordinator _coordinator;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _coordinator.onPop(route, previousRoute);
  }
}

class _HomeownerRouteLogScope extends StatefulWidget {
  const _HomeownerRouteLogScope({
    required this.coordinator,
    required this.logState,
    required this.child,
  });

  final HomeownerRouteLoggingCoordinator coordinator;
  final HomeownerRouteLogState logState;
  final Widget child;

  @override
  State<_HomeownerRouteLogScope> createState() =>
      _HomeownerRouteLogScopeState();
}

class _HomeownerRouteLogScopeState extends State<_HomeownerRouteLogScope> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.coordinator.completeRoute(widget.logState);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
