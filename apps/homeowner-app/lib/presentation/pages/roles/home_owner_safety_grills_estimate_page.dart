import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/features/estimates/safety_grills/presentation/pages/homeowner_safety_grills_estimate_page.dart'
    as feature;
import 'package:flutter/widgets.dart';

class HomeOwnerSafetyGrillsEstimatePage extends StatelessWidget {
  const HomeOwnerSafetyGrillsEstimatePage({
    super.key,
    this.estimateName = 'Railings & Grills',
    this.lengthText = '0',
    this.heightText = '0',
    this.previewImageAsset,
    this.previewImageAssets,
    this.flowKind,
    this.flowLabel,
    this.materialPricePerSqft,
    this.productId,
    this.inspirationDesignId,
    this.productDescription,
    this.estimateSessionId,
    this.estimateDesignId,
    this.folderIconId = EstimateFolderIcons.defaultId,
    this.viewingSavedEstimate = false,
    this.savedEstimateFirestoreDocId,
  });

  final String estimateName;
  final String lengthText;
  final String heightText;
  final String? previewImageAsset;
  final List<String>? previewImageAssets;
  final String? flowKind;
  final String? flowLabel;
  final double? materialPricePerSqft;
  final String? productId;
  final String? inspirationDesignId;
  final String? productDescription;
  final int? estimateSessionId;
  final String? estimateDesignId;
  final String folderIconId;
  final bool viewingSavedEstimate;
  final String? savedEstimateFirestoreDocId;

  @override
  Widget build(BuildContext context) =>
      feature.HomeOwnerSafetyGrillsEstimatePage(
        estimateName: estimateName,
        lengthText: lengthText,
        heightText: heightText,
        previewImageAsset: previewImageAsset,
        previewImageAssets: previewImageAssets,
        flowKind: flowKind,
        flowLabel: flowLabel,
        materialPricePerSqft: materialPricePerSqft,
        productId: productId,
        inspirationDesignId: inspirationDesignId,
        productDescription: productDescription,
        estimateSessionId: estimateSessionId,
        estimateDesignId: estimateDesignId,
        folderIconId: folderIconId,
        viewingSavedEstimate: viewingSavedEstimate,
        savedEstimateFirestoreDocId: savedEstimateFirestoreDocId,
      );
}
