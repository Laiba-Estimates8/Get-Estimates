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
  const ProfileRoutePayload({
    this.popRoute,
    this.userId,
    this.readOnly,
    this.traceId,
  });

  final String? popRoute;
  final String? userId;
  final bool? readOnly;
  final String? traceId;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      if (popRoute != null) AppRouter.fabricatorProfilePopRouteKey: popRoute,
      if (userId != null) AppRouter.fabricatorProfileUserIdKey: userId,
      if (readOnly != null) AppRouter.fabricatorProfileReadOnlyKey: readOnly,
      if (traceId != null) 'traceId': traceId,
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
      traceId: RouteArgs.string(args, 'traceId'),
    );
  }
}

class FabricatorOriginRoutePayload implements RoutePayload {
  const FabricatorOriginRoutePayload({this.popRoute, this.traceId});

  final String? popRoute;
  final String? traceId;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      if (popRoute != null) AppRouter.fabricatorPopRouteKey: popRoute,
      if (traceId != null) 'traceId': traceId,
    };
  }

  static FabricatorOriginRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    return FabricatorOriginRoutePayload(
      popRoute: RouteArgs.string(args, AppRouter.fabricatorPopRouteKey),
      traceId: RouteArgs.string(args, 'traceId'),
    );
  }
}

class FabricatorPastProjectRoutePayload implements RoutePayload {
  const FabricatorPastProjectRoutePayload({this.projectId = '', this.popRoute});

  final String projectId;
  final String? popRoute;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'projectId': projectId,
      if (popRoute != null) 'popRoute': popRoute,
    };
  }

  static FabricatorPastProjectRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    return FabricatorPastProjectRoutePayload(
      projectId: RouteArgs.string(args, 'projectId') ?? '',
      popRoute: RouteArgs.string(args, 'popRoute'),
    );
  }
}

class BidChatRoutePayload implements RoutePayload {
  const BidChatRoutePayload({
    required this.bidProjectId,
    required this.vendorId,
    required this.peerTitle,
    this.traceId,
  });

  final String bidProjectId;
  final String vendorId;
  final String peerTitle;
  final String? traceId;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'bidProjectId': bidProjectId,
      'vendorId': vendorId,
      'peerTitle': peerTitle,
      if (traceId != null) 'traceId': traceId,
    };
  }

  static BidChatRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    return BidChatRoutePayload(
      bidProjectId: RouteArgs.string(args, 'bidProjectId') ?? '',
      vendorId: RouteArgs.string(args, 'vendorId') ?? '',
      peerTitle: RouteArgs.string(args, 'peerTitle') ?? 'Chat',
      traceId: RouteArgs.string(args, 'traceId'),
    );
  }
}

class SubmitBidRoutePayload implements RoutePayload {
  const SubmitBidRoutePayload({
    required this.projectId,
    required this.customerBudget,
    required this.projectTitle,
    this.readOnly = false,
    this.traceId,
  });

  final String projectId;
  final int customerBudget;
  final String projectTitle;
  final bool readOnly;
  final String? traceId;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'projectId': projectId,
      'customerBudget': customerBudget,
      'projectTitle': projectTitle,
      'readOnly': readOnly,
      if (traceId != null) 'traceId': traceId,
    };
  }

  static SubmitBidRoutePayload fromObject(Object? extra, {bool? readOnly}) {
    final args = RoutePayloadArgs.fromExtra(extra);
    return SubmitBidRoutePayload(
      projectId: RouteArgs.string(args, 'projectId') ?? '',
      customerBudget: RouteArgs.intValue(args, 'customerBudget') ?? 0,
      projectTitle: RouteArgs.string(args, 'projectTitle') ?? 'Project',
      readOnly: readOnly ?? RouteArgs.boolValue(args, 'readOnly') ?? false,
      traceId: RouteArgs.string(args, 'traceId'),
    );
  }
}

class InspirationProductDetailsRoutePayload implements RoutePayload {
  const InspirationProductDetailsRoutePayload({
    required this.designId,
    required this.title,
    this.productId,
    this.previewImageAsset,
    this.previewImageUrl,
    this.fallbackImageUrl = '',
    this.galleryImageUrls = const <String>[],
    this.description = '',
    this.descriptionHtml = '',
    this.displayTags = const <String>[],
    this.windowEstimates,
    this.materialType = 'UPVC',
    this.isSafetyGrillsFlow = false,
    this.isMainGateFlow = false,
    this.flowKind,
    this.flowLabel,
    this.railingsGrillsLine,
    this.spaceRoomId = '',
    this.exteriorPlotId = '',
    this.ceilingRoomId = '',
    this.wardrobeSubCategoryId = '',
    this.windowTypeId = '',
    this.windowPanelCount = 0,
    this.hideProductActions = false,
    this.homeownerEstimateName,
    this.folderIconId,
    this.selectedWindowIndex = 0,
    this.panelCount,
    this.selectedPanelIndex,
    this.panelDrafts = const <Map<String, dynamic>>[],
    this.length,
    this.height,
  });

  final String designId;
  final String title;
  final String? productId;
  final String? previewImageAsset;
  final String? previewImageUrl;
  final String fallbackImageUrl;
  final List<String> galleryImageUrls;
  final String description;
  final String descriptionHtml;
  final List<String> displayTags;
  final List<dynamic>? windowEstimates;
  final String materialType;
  final bool isSafetyGrillsFlow;
  final bool isMainGateFlow;
  final String? flowKind;
  final String? flowLabel;
  final String? railingsGrillsLine;
  final String spaceRoomId;
  final String exteriorPlotId;
  final String ceilingRoomId;
  final String wardrobeSubCategoryId;
  final String windowTypeId;
  final int windowPanelCount;
  final bool hideProductActions;
  final String? homeownerEstimateName;
  final String? folderIconId;
  final int selectedWindowIndex;
  final int? panelCount;
  final int? selectedPanelIndex;
  final List<Map<String, dynamic>> panelDrafts;
  final String? length;
  final String? height;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'designId': designId,
      'title': title,
      if (productId != null) 'productId': productId,
      if (previewImageAsset != null) 'previewImageAsset': previewImageAsset,
      if (previewImageUrl != null) 'previewImageUrl': previewImageUrl,
      'fallbackImageUrl': fallbackImageUrl,
      'galleryImageUrls': galleryImageUrls,
      'description': description,
      'descriptionHtml': descriptionHtml,
      'displayTags': displayTags,
      if (windowEstimates != null) 'windowEstimates': windowEstimates,
      'materialType': materialType,
      'isSafetyGrillsFlow': isSafetyGrillsFlow,
      'isMainGateFlow': isMainGateFlow,
      if (flowKind != null) 'flowKind': flowKind,
      if (flowLabel != null) 'flowLabel': flowLabel,
      if (railingsGrillsLine != null) 'railingsGrillsLine': railingsGrillsLine,
      'spaceRoomId': spaceRoomId,
      'exteriorPlotId': exteriorPlotId,
      'ceilingRoomId': ceilingRoomId,
      'wardrobeSubCategoryId': wardrobeSubCategoryId,
      'windowTypeId': windowTypeId,
      'windowPanelCount': windowPanelCount,
      'hideProductActions': hideProductActions,
      if (homeownerEstimateName != null)
        'homeownerEstimateName': homeownerEstimateName,
      if (folderIconId != null) 'folderIconId': folderIconId,
      'selectedWindowIndex': selectedWindowIndex,
      if (panelCount != null) 'panelCount': panelCount,
      if (selectedPanelIndex != null) 'selectedPanelIndex': selectedPanelIndex,
      if (panelDrafts.isNotEmpty) 'panelDrafts': panelDrafts,
      if (length != null) 'length': length,
      if (height != null) 'height': height,
    };
  }

  static InspirationProductDetailsRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    final rawPanelDrafts = args['panelDrafts'];
    final panelDrafts = <Map<String, dynamic>>[];
    if (rawPanelDrafts is List) {
      for (final entry in rawPanelDrafts) {
        if (entry is Map) {
          panelDrafts.add(Map<String, dynamic>.from(entry));
        }
      }
    }
    return InspirationProductDetailsRoutePayload(
      designId: RouteArgs.string(args, 'designId') ?? 'metallic-silver-gate',
      title: RouteArgs.string(args, 'title') ?? 'Metallic Silver Gate',
      productId: RouteArgs.string(args, 'productId'),
      previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
      previewImageUrl: RouteArgs.string(args, 'previewImageUrl'),
      fallbackImageUrl: RouteArgs.string(args, 'fallbackImageUrl') ?? '',
      galleryImageUrls: (RouteArgs.list(args, 'galleryImageUrls') ?? const [])
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false),
      description: RouteArgs.string(args, 'description') ?? '',
      descriptionHtml: RouteArgs.string(args, 'descriptionHtml') ?? '',
      displayTags: (RouteArgs.list(args, 'displayTags') ?? const [])
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false),
      windowEstimates: RouteArgs.list(args, 'windowEstimates'),
      materialType: RouteArgs.string(args, 'materialType') ?? 'UPVC',
      isSafetyGrillsFlow:
          RouteArgs.boolValue(args, 'isSafetyGrillsFlow') ?? false,
      isMainGateFlow: RouteArgs.boolValue(args, 'isMainGateFlow') ?? false,
      flowKind: RouteArgs.string(args, 'flowKind'),
      flowLabel: RouteArgs.string(args, 'flowLabel'),
      railingsGrillsLine: RouteArgs.string(args, 'railingsGrillsLine'),
      spaceRoomId: RouteArgs.string(args, 'spaceRoomId') ?? '',
      exteriorPlotId: RouteArgs.string(args, 'exteriorPlotId') ?? '',
      ceilingRoomId: RouteArgs.string(args, 'ceilingRoomId') ?? '',
      wardrobeSubCategoryId:
          RouteArgs.string(args, 'wardrobeSubCategoryId') ?? '',
      windowTypeId: RouteArgs.string(args, 'windowTypeId') ?? '',
      windowPanelCount: RouteArgs.intValue(args, 'windowPanelCount') ?? 0,
      hideProductActions:
          RouteArgs.boolValue(args, 'hideProductActions') ?? false,
      homeownerEstimateName: RouteArgs.string(args, 'homeownerEstimateName'),
      folderIconId: RouteArgs.string(args, 'folderIconId'),
      selectedWindowIndex: RouteArgs.intValue(args, 'selectedWindowIndex') ?? 0,
      panelCount: RouteArgs.intValue(args, 'panelCount'),
      selectedPanelIndex: RouteArgs.intValue(args, 'selectedPanelIndex'),
      panelDrafts: panelDrafts,
      length: RouteArgs.string(args, 'length'),
      height: RouteArgs.string(args, 'height'),
    );
  }
}

class FullScreenImageGalleryRoutePayload implements RoutePayload {
  const FullScreenImageGalleryRoutePayload({
    required this.images,
    required this.initialIndex,
    required this.title,
    this.fallbackAsset = 'assets/images/placeholder_image.png',
  });

  final List<String> images;
  final int initialIndex;
  final String title;
  final String fallbackAsset;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'images': images,
      'initialIndex': initialIndex,
      'title': title,
      'fallbackAsset': fallbackAsset,
    };
  }

  static FullScreenImageGalleryRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    final images = (RouteArgs.list(args, 'images') ?? const <dynamic>[])
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
    return FullScreenImageGalleryRoutePayload(
      images: images,
      initialIndex: RouteArgs.intValue(args, 'initialIndex') ?? 0,
      title: RouteArgs.string(args, 'title') ?? 'Preview',
      fallbackAsset:
          RouteArgs.string(args, 'fallbackAsset') ??
          'assets/images/placeholder_image.png',
    );
  }
}

class InspirationGalleryRoutePayload implements RoutePayload {
  const InspirationGalleryRoutePayload({
    this.searchQuery,
    this.flowKind,
    this.flowLabel,
    this.spaceRoomId = '',
    this.exteriorPlotId = '',
    this.ceilingRoomId = '',
    this.wardrobeSubCategoryId = '',
    this.railingsGrillsLine = '',
    this.windowTypeId = '',
    this.materialType = '',
    this.windowPanelCount = 0,
    this.windowEstimates,
    this.estimateName,
    this.selectedWindowIndex = 0,
    this.panelCount,
    this.selectedPanelIndex,
    this.panelDrafts = const <Map<String, dynamic>>[],
    this.length,
    this.height,
  });

  final String? searchQuery;
  final String? flowKind;
  final String? flowLabel;
  final String spaceRoomId;
  final String exteriorPlotId;
  final String ceilingRoomId;
  final String wardrobeSubCategoryId;
  final String railingsGrillsLine;
  final String windowTypeId;
  final String materialType;
  final int windowPanelCount;
  final List<dynamic>? windowEstimates;
  final String? estimateName;
  final int selectedWindowIndex;
  final int? panelCount;
  final int? selectedPanelIndex;
  final List<Map<String, dynamic>> panelDrafts;
  final String? length;
  final String? height;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      if (searchQuery != null && searchQuery!.isNotEmpty)
        'searchQuery': searchQuery,
      if (flowKind != null) 'flowKind': flowKind,
      if (flowLabel != null) 'flowLabel': flowLabel,
      'spaceRoomId': spaceRoomId,
      'exteriorPlotId': exteriorPlotId,
      'ceilingRoomId': ceilingRoomId,
      'wardrobeSubCategoryId': wardrobeSubCategoryId,
      'railingsGrillsLine': railingsGrillsLine,
      'windowTypeId': windowTypeId,
      'materialType': materialType,
      'windowPanelCount': windowPanelCount,
      if (windowEstimates != null) 'windowEstimates': windowEstimates,
      if (estimateName != null) 'estimateName': estimateName,
      'selectedWindowIndex': selectedWindowIndex,
      if (panelCount != null) 'panelCount': panelCount,
      if (selectedPanelIndex != null) 'selectedPanelIndex': selectedPanelIndex,
      if (panelDrafts.isNotEmpty) 'panelDrafts': panelDrafts,
      if (length != null) 'length': length,
      if (height != null) 'height': height,
    };
  }

  static InspirationGalleryRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    final rawPanelDrafts = args['panelDrafts'];
    final panelDrafts = <Map<String, dynamic>>[];
    if (rawPanelDrafts is List) {
      for (final entry in rawPanelDrafts) {
        if (entry is Map) {
          panelDrafts.add(Map<String, dynamic>.from(entry));
        }
      }
    }
    return InspirationGalleryRoutePayload(
      searchQuery: RouteArgs.string(args, 'searchQuery'),
      flowKind: RouteArgs.string(args, 'flowKind'),
      flowLabel: RouteArgs.string(args, 'flowLabel'),
      spaceRoomId: RouteArgs.string(args, 'spaceRoomId') ?? '',
      exteriorPlotId: RouteArgs.string(args, 'exteriorPlotId') ?? '',
      ceilingRoomId: RouteArgs.string(args, 'ceilingRoomId') ?? '',
      wardrobeSubCategoryId:
          RouteArgs.string(args, 'wardrobeSubCategoryId') ?? '',
      railingsGrillsLine: RouteArgs.string(args, 'railingsGrillsLine') ?? '',
      windowTypeId: RouteArgs.string(args, 'windowTypeId') ?? '',
      materialType: RouteArgs.string(args, 'materialType') ?? '',
      windowPanelCount: RouteArgs.intValue(args, 'windowPanelCount') ?? 0,
      windowEstimates: RouteArgs.list(args, 'windowEstimates'),
      estimateName: RouteArgs.string(args, 'estimateName'),
      selectedWindowIndex: RouteArgs.intValue(args, 'selectedWindowIndex') ?? 0,
      panelCount: RouteArgs.intValue(args, 'panelCount'),
      selectedPanelIndex: RouteArgs.intValue(args, 'selectedPanelIndex'),
      panelDrafts: panelDrafts,
      length: RouteArgs.string(args, 'length'),
      height: RouteArgs.string(args, 'height'),
    );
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

class WindowEstimateDetailsRoutePayload implements RoutePayload {
  const WindowEstimateDetailsRoutePayload({
    required this.windowCount,
    required this.materialType,
    required this.folderIconId,
    this.company,
    this.materialOrigin,
    this.estimateName,
  });

  final int windowCount;
  final String materialType;
  final String folderIconId;
  final String? company;
  final String? materialOrigin;
  final String? estimateName;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'windowCount': windowCount,
      'materialType': materialType,
      'folderIconId': folderIconId,
      if (company != null && company!.isNotEmpty) 'company': company,
      if (materialOrigin != null && materialOrigin!.isNotEmpty)
        'materialOrigin': materialOrigin,
      if (estimateName != null && estimateName!.isNotEmpty)
        'estimateName': estimateName,
    };
  }
}

class PendingPhoneVerificationRoutePayload implements RoutePayload {
  const PendingPhoneVerificationRoutePayload(this.arguments);

  final Map<String, dynamic> arguments;

  @override
  Map<String, dynamic> toArgumentsMap() => arguments;
}
