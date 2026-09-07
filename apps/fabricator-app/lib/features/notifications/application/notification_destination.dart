/// Announcements and payloads without a supported link open the shared inbox.
String notificationDestination(Map<String, dynamic> payload) {
  final route = (payload['route'] ?? payload['deepLink'] ?? '')
      .toString()
      .trim();
  if (route.startsWith('/role/fabricator/') ||
      route.startsWith('/public/fabricator/')) {
    return route;
  }
  return '/role/fabricator/notifications';
}
