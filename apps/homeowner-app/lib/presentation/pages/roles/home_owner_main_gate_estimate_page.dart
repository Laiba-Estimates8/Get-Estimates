import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/features/estimates/main_gate/presentation/pages/homeowner_main_gate_estimate_page.dart'
    as feature;
import 'package:flutter/widgets.dart';

class HomeOwnerMainGateEstimatePage extends StatelessWidget {
  const HomeOwnerMainGateEstimatePage({
    super.key,
    this.estimateName = 'Main Gate',
    this.lengthText = '0',
    this.heightText = '0',
    this.pillarOption = 'Without MS Pillar',
    this.previewImageAsset,
    this.previewImageAssets,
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
  final String pillarOption;
  final String? previewImageAsset;
  final List<String>? previewImageAssets;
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
  Widget build(BuildContext context) => feature.HomeOwnerMainGateEstimatePage(
    estimateName: estimateName,
    lengthText: lengthText,
    heightText: heightText,
    pillarOption: pillarOption,
    previewImageAsset: previewImageAsset,
    previewImageAssets: previewImageAssets,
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
