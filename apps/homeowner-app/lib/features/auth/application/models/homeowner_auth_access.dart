enum HomeownerAuthAccessState { guest, pendingOtp, authenticated }

class HomeownerAuthIntent {
  const HomeownerAuthIntent({
    required this.routeName,
    this.routeArguments,
    this.fallbackRouteName,
    this.message,
  });

  final String routeName;
  final Map<String, dynamic>? routeArguments;
  final String? fallbackRouteName;
  final String? message;

  Map<String, dynamic> toJson() {
    return {
      'routeName': routeName,
      if (routeArguments != null) 'routeArguments': routeArguments,
      if (fallbackRouteName != null) 'fallbackRouteName': fallbackRouteName,
      if (message != null) 'message': message,
    };
  }

  factory HomeownerAuthIntent.fromJson(Map<String, dynamic> json) {
    final rawArgs = json['routeArguments'];
    return HomeownerAuthIntent(
      routeName: (json['routeName'] as String?) ?? '',
      routeArguments: rawArgs is Map
          ? Map<String, dynamic>.from(rawArgs)
          : null,
      fallbackRouteName: json['fallbackRouteName'] as String?,
      message: json['message'] as String?,
    );
  }
}
