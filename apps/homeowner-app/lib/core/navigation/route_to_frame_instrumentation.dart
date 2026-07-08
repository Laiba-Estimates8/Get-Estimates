import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/logging/route_logging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Log prefix for [RouteToFrame] timing (onGenerateRoute start vs first frame).
const String kRouteToFrameLogPrefix = '[RouteToFrame]';

/// Log at the very start of [AppRouter.onGenerateRoute] (before switch work).
/// Compare timestamps with [logFirstFrameAfterPaint] to estimate route-to-frame gap.
void logOnGenerateRouteStart(Object? routeName) {
  if (kReleaseMode) return;
  final name = routeName?.toString() ?? '(null)';
  HomeownerLogger.debug('route_generate_start', <String, Object?>{
    'feature': inferHomeownerFeatureFromPath(name),
    'route': name,
    'routeName': name,
    'path': name,
    'traceId': HomeownerLogger.activeTraceId,
    'message': '$kRouteToFrameLogPrefix onGenerateRoute_start',
  });
}

/// Schedule a log after the next frame is presented (use from [State.initState]).
void logFirstFrameAfterPaint(Object typeLabel) {
  if (kReleaseMode) return;
  final label = typeLabel is Type ? typeLabel.toString() : typeLabel.toString();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final routePath =
        HomeownerRouteLoggingCoordinator.debugCurrentRoutePath ?? '(unknown)';
    HomeownerLogger.debug('route_first_frame_debug', <String, Object?>{
      'feature': inferHomeownerFeatureFromPath(routePath),
      'route': routePath,
      'routeName': routePath,
      'path': routePath,
      'traceId': HomeownerLogger.activeTraceId,
      'type': label,
      'message': '$kRouteToFrameLogPrefix first_frame',
    });
  });
}

/// Wraps [child] and logs the first post-frame time for this layer (e.g. [StatelessWidget] pages).
class RouteToFrameLogScope extends StatefulWidget {
  const RouteToFrameLogScope({
    super.key,
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  State<RouteToFrameLogScope> createState() => _RouteToFrameLogScopeState();
}

class _RouteToFrameLogScopeState extends State<RouteToFrameLogScope> {
  @override
  void initState() {
    super.initState();
    if (kReleaseMode) return;
    logFirstFrameAfterPaint(widget.label);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
