import 'package:app/core/router/route_names.dart';

/// Only known destinations that do not depend on missing route extras are accepted.
String notificationDestination(Map<String, dynamic> payload) {
  String firstNonEmpty(List<String> keys) {
    for (final key in keys) {
      final value = '${payload[key] ?? ''}'.trim();
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  final action = '${payload['action'] ?? ''}';
  if (action == 'story_reply' || action == 'story_reaction') {
    return '${payload['storyId'] ?? ''}'.isNotEmpty &&
            '${payload['ownerId'] ?? ''}'.isNotEmpty
        ? RouteNames.fabricatorInterface
        : RouteNames.fabricatorNotifications;
  }
  if ('${payload['inquiryId'] ?? ''}'.isNotEmpty) {
    return RouteNames.architectWorkspace;
  }
  if ('${payload['bidProjectId'] ?? ''}'.isNotEmpty) {
    return '${payload['vendorId'] ?? ''}'.isNotEmpty &&
            (action.contains('message') || action.contains('chat'))
        ? RouteNames.fabricatorBidChat
        : RouteNames.fabricatorProjectBids;
  }
  if (firstNonEmpty(['productId', 'designId']).isNotEmpty) {
    return RouteNames.fabricatorInspirationGallery;
  }
  if (action == 'bid_accepted' || action == 'bid_rejected') {
    return RouteNames.fabricatorProjectBids;
  }
  final route = firstNonEmpty(['route', 'deepLink']);
  if (const {
        RouteNames.fabricatorMessages,
        RouteNames.fabricatorProjects,
        RouteNames.fabricatorProjectBids,
        RouteNames.fabricatorNotifications,
        RouteNames.fabricatorSubscriptionPlans,
        RouteNames.architectWorkspace,
        RouteNames.architectProjects,
        RouteNames.architectSubscription,
        RouteNames.fabricatorInspirationGallery,
      }.contains(route) ||
      RegExp(r'^/public/fabricator/[a-zA-Z0-9_-]+$').hasMatch(route)) {
    return route;
  }
  return '/role/fabricator/notifications';
}

Map<String, dynamic> notificationArguments(Map<String, dynamic> payload) => {
  for (final key in ['bidProjectId', 'vendorId', 'peerTitle'])
    key: '${payload[key] ?? ''}',
};
