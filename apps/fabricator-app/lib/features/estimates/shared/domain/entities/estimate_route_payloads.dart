import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/estimates/shared/domain/entities/window_estimate_draft.dart';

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

  static EstimatePreviewRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    return EstimatePreviewRoutePayload(
      designId: RouteArgs.string(args, 'designId') ?? 'window-design',
      title: RouteArgs.string(args, 'title') ?? 'Window Estimate',
      previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
      dateText: RouteArgs.string(args, 'dateText'),
    );
  }
}

class WindowEstimateDetailsRoutePayload implements RoutePayload {
  const WindowEstimateDetailsRoutePayload({
    required this.windowDrafts,
    required this.selectedWindowIndex,
    this.materialType,
    this.folderIconId,
  });

  final List<WindowEstimateDraft> windowDrafts;
  final int selectedWindowIndex;
  final String? materialType;
  final String? folderIconId;

  int get windowCount => windowDrafts.length;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'windowCount': windowCount,
      'windowEstimates': windowDrafts.map((draft) => draft.toJson()).toList(),
      'selectedWindowIndex': selectedWindowIndex,
      if (materialType != null) 'materialType': materialType,
      if (folderIconId != null) 'folderIconId': folderIconId,
    };
  }

  static WindowEstimateDetailsRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    final drafts = _parseWindowDrafts(args);
    return WindowEstimateDetailsRoutePayload(
      windowDrafts: drafts.isEmpty ? const <WindowEstimateDraft>[] : drafts,
      selectedWindowIndex: RouteArgs.intValue(args, 'selectedWindowIndex') ?? 0,
      materialType: RouteArgs.string(args, 'materialType'),
      folderIconId: RouteArgs.string(args, 'folderIconId'),
    );
  }
}

class WindowEstimateTypeRoutePayload implements RoutePayload {
  const WindowEstimateTypeRoutePayload({
    required this.windowDrafts,
    required this.materialType,
  });

  final List<WindowEstimateDraft> windowDrafts;
  final String materialType;

  @override
  Map<String, dynamic> toArgumentsMap() {
    return <String, dynamic>{
      'windowEstimates': windowDrafts.map((draft) => draft.toJson()).toList(),
      'materialType': materialType,
    };
  }

  static WindowEstimateTypeRoutePayload fromObject(Object? extra) {
    final args = RoutePayloadArgs.fromExtra(extra);
    return WindowEstimateTypeRoutePayload(
      windowDrafts: _parseWindowDrafts(args),
      materialType: RouteArgs.string(args, 'materialType') ?? 'UPVC',
    );
  }
}

List<WindowEstimateDraft> _parseWindowDrafts(Map<String, dynamic> args) {
  final estimates = RouteArgs.list(args, 'windowEstimates');
  if (estimates == null) return const <WindowEstimateDraft>[];
  return estimates
      .whereType<Map<String, dynamic>>()
      .map(WindowEstimateDraft.fromJson)
      .toList();
}
