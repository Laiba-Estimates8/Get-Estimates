import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';

class EstimateDraftModel {
  const EstimateDraftModel({
    required this.designId,
    required this.title,
    this.folderIconId,
    this.flowLabel,
    this.lengthText,
    this.heightText,
    this.pillarOption,
    this.previewImageAsset,
    this.productId,
    this.materialPricePerSqft,
    this.totalPkr,
    this.quantity = 1,
    this.windowEstimates = const <Map<String, dynamic>>[],
  });

  final String designId;
  final String title;
  final String? folderIconId;
  final String? flowLabel;
  final String? lengthText;
  final String? heightText;
  final String? pillarOption;
  final String? previewImageAsset;
  final String? productId;
  final double? materialPricePerSqft;
  final double? totalPkr;
  final int quantity;
  final List<Map<String, dynamic>> windowEstimates;

  EstimateDraft toEntity() {
    return EstimateDraft(
      designId: designId,
      title: title,
      folderIconId: folderIconId,
      flowLabel: flowLabel,
      lengthText: lengthText,
      heightText: heightText,
      pillarOption: pillarOption,
      previewImageAsset: previewImageAsset,
      productId: productId,
      materialPricePerSqft: materialPricePerSqft,
      totalPkr: totalPkr,
      quantity: quantity,
      windowEstimates: windowEstimates,
    );
  }

  factory EstimateDraftModel.fromEntity(EstimateDraft entity) {
    return EstimateDraftModel(
      designId: entity.designId,
      title: entity.title,
      folderIconId: entity.folderIconId,
      flowLabel: entity.flowLabel,
      lengthText: entity.lengthText,
      heightText: entity.heightText,
      pillarOption: entity.pillarOption,
      previewImageAsset: entity.previewImageAsset,
      productId: entity.productId,
      materialPricePerSqft: entity.materialPricePerSqft,
      totalPkr: entity.totalPkr,
      quantity: entity.quantity,
      windowEstimates: entity.windowEstimates,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'designId': designId,
      'title': title,
      'folderIconId': folderIconId,
      'flowLabel': flowLabel,
      'lengthText': lengthText,
      'heightText': heightText,
      'pillarOption': pillarOption,
      'previewImageAsset': previewImageAsset,
      'productId': productId,
      'materialPricePerSqft': materialPricePerSqft,
      'totalPkr': totalPkr,
      'quantity': quantity,
      'windowEstimates': windowEstimates,
    };
  }

  factory EstimateDraftModel.fromJson(Map<String, dynamic> json) {
    return EstimateDraftModel(
      designId: (json['designId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      folderIconId: json['folderIconId']?.toString(),
      flowLabel: json['flowLabel']?.toString(),
      lengthText: json['lengthText']?.toString(),
      heightText: json['heightText']?.toString(),
      pillarOption: json['pillarOption']?.toString(),
      previewImageAsset: json['previewImageAsset']?.toString(),
      productId: json['productId']?.toString(),
      materialPricePerSqft: (json['materialPricePerSqft'] as num?)?.toDouble(),
      totalPkr: (json['totalPkr'] as num?)?.toDouble(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      windowEstimates: ((json['windowEstimates'] as List?) ?? const [])
          .map(
            (item) => Map<String, dynamic>.from(
              (item as Map?)?.cast<String, dynamic>() ?? const {},
            ),
          )
          .toList(growable: false),
    );
  }
}
