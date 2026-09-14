import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';

class SavedEstimateModel {
  const SavedEstimateModel({
    required this.designId,
    required this.title,
    required this.dateText,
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
  final String dateText;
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

  SavedEstimate toEntity() {
    return SavedEstimate(
      designId: designId,
      title: title,
      dateText: dateText,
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

  factory SavedEstimateModel.fromEntity(SavedEstimate entity) {
    return SavedEstimateModel(
      designId: entity.designId,
      title: entity.title,
      dateText: entity.dateText,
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
      'dateText': dateText,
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

  factory SavedEstimateModel.fromJson(Map<String, dynamic> json) {
    return SavedEstimateModel(
      designId: (json['designId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      dateText: (json['dateText'] ?? '').toString(),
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
