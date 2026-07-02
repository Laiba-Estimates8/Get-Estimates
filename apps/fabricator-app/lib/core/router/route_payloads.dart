import 'package:app/core/router/app_router.dart';
import 'package:app/core/navigation/route_args.dart';

abstract class RoutePayload {
  Map<String, dynamic> toArgumentsMap();
}

class RoutePayloadArgs {
  const RoutePayloadArgs._();

  static Map<String, dynamic> fromExtra(Object? extra) {
    if (extra is RoutePayload) {
      return extra.toArgumentsMap();
    }
    return RouteArgs.fromObject(extra);
  }
}

class ProfileRoutePayload implements RoutePayload {
  const ProfileRoutePayload({this.popRoute, this.userId, this.readOnly});

  final String? popRoute;
  final String? userId;
  final bool? readOnly;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      if (popRoute != null) AppRouter.fabricatorProfilePopRouteKey: popRoute,
      if (userId != null) AppRouter.fabricatorProfileUserIdKey: userId,
      if (readOnly != null) AppRouter.fabricatorProfileReadOnlyKey: readOnly,
    };
  }

  static ProfileRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    return ProfileRoutePayload(
      popRoute: RouteArgs.string(args, AppRouter.fabricatorProfilePopRouteKey),
      userId: RouteArgs.string(args, AppRouter.fabricatorProfileUserIdKey),
      readOnly: RouteArgs.boolValue(
        args,
        AppRouter.fabricatorProfileReadOnlyKey,
      ),
    );
  }
}

class BidChatRoutePayload implements RoutePayload {
  const BidChatRoutePayload({
    required this.bidProjectId,
    required this.vendorId,
    required this.peerTitle,
  });

  final String bidProjectId;
  final String vendorId;
  final String peerTitle;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'bidProjectId': bidProjectId,
      'vendorId': vendorId,
      'peerTitle': peerTitle,
    };
  }

  static BidChatRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    return BidChatRoutePayload(
      bidProjectId: RouteArgs.string(args, 'bidProjectId') ?? '',
      vendorId: RouteArgs.string(args, 'vendorId') ?? '',
      peerTitle: RouteArgs.string(args, 'peerTitle') ?? 'Chat',
    );
  }
}

class SubmitBidRoutePayload implements RoutePayload {
  const SubmitBidRoutePayload({
    required this.projectId,
    required this.customerBudget,
    required this.projectTitle,
    this.readOnly = false,
  });

  final String projectId;
  final int customerBudget;
  final String projectTitle;
  final bool readOnly;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'projectId': projectId,
      'customerBudget': customerBudget,
      'projectTitle': projectTitle,
      'readOnly': readOnly,
    };
  }

  static SubmitBidRoutePayload fromObject(Object? extra, {bool? readOnly}) {
    final args = RoutePayloadArgs.fromExtra(extra);
    return SubmitBidRoutePayload(
      projectId: RouteArgs.string(args, 'projectId') ?? '',
      customerBudget: RouteArgs.intValue(args, 'customerBudget') ?? 0,
      projectTitle: RouteArgs.string(args, 'projectTitle') ?? 'Project',
      readOnly: readOnly ?? RouteArgs.boolValue(args, 'readOnly') ?? false,
    );
  }
}

class InspirationProductDetailsRoutePayload implements RoutePayload {
  const InspirationProductDetailsRoutePayload(this.arguments);

  final Map<String, dynamic> arguments;

  @override
  Map<String, dynamic> toArgumentsMap() => arguments;

  static InspirationProductDetailsRoutePayload fromObject(Object? extra) {
    return InspirationProductDetailsRoutePayload(
      RoutePayloadArgs.fromExtra(extra),
    );
  }
}

class EstimatePreviewRoutePayload implements RoutePayload {
  const EstimatePreviewRoutePayload({
    required this.designId,
    required this.title,
    this.previewImageAsset,
    this.dateText,
  });

  final String designId;
  final String title;
  final String? previewImageAsset;
  final String? dateText;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'designId': designId,
      'title': title,
      if (previewImageAsset != null) 'previewImageAsset': previewImageAsset,
      if (dateText != null) 'dateText': dateText,
    };
  }
}

class SafetyGrillsEstimateRoutePayload implements RoutePayload {
  const SafetyGrillsEstimateRoutePayload(this.arguments);

  final Map<String, dynamic> arguments;

  @override
  Map<String, dynamic> toArgumentsMap() => arguments;
}

class MainGateEstimateRoutePayload implements RoutePayload {
  const MainGateEstimateRoutePayload(this.arguments);

  final Map<String, dynamic> arguments;

  @override
  Map<String, dynamic> toArgumentsMap() => arguments;
}

class WindowEstimateSummaryRoutePayload implements RoutePayload {
  const WindowEstimateSummaryRoutePayload(this.arguments);

  final Map<String, dynamic> arguments;

  @override
  Map<String, dynamic> toArgumentsMap() => arguments;
}

class PendingPhoneVerificationRoutePayload implements RoutePayload {
  const PendingPhoneVerificationRoutePayload(this.arguments);

  final Map<String, dynamic> arguments;

  @override
  Map<String, dynamic> toArgumentsMap() => arguments;
}

