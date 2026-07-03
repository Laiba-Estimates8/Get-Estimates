import 'package:flutter/widgets.dart';

class RouteArgsScope extends InheritedWidget {
  const RouteArgsScope({
    super.key,
    required this.arguments,
    required super.child,
  });

  final Map<String, dynamic> arguments;

  static Map<String, dynamic>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<RouteArgsScope>()
        ?.arguments;
  }

  @override
  bool updateShouldNotify(RouteArgsScope oldWidget) {
    return arguments != oldWidget.arguments;
  }
}
