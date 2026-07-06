import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/features/estimates/windows/presentation/pages/homeowner_window_estimate_summary_page.dart'
    as feature;
import 'package:flutter/widgets.dart';

class HomeOwnerWindowEstimateSummaryPage extends StatelessWidget {
  const HomeOwnerWindowEstimateSummaryPage({
    super.key,
    required this.designId,
    required this.title,
    this.windowEstimates,
    this.previewImageAsset,
    this.previewImageAssets,
    this.materialType = 'UPVC',
    this.managementMode = false,
    this.folderIconId = EstimateFolderIcons.defaultId,
    this.initialSelectedWindowIndex,
    this.viewingSavedEstimate = false,
    this.savedEstimateFirestoreDocId,
  });

  final String designId;
  final String title;
  final List<dynamic>? windowEstimates;
  final String? previewImageAsset;
  final List<String>? previewImageAssets;
  final String materialType;
  final bool managementMode;
  final String folderIconId;
  final int? initialSelectedWindowIndex;
  final bool viewingSavedEstimate;
  final String? savedEstimateFirestoreDocId;

  @override
  Widget build(BuildContext context) =>
      feature.HomeOwnerWindowEstimateSummaryPage(
        designId: designId,
        title: title,
        windowEstimates: windowEstimates,
        previewImageAsset: previewImageAsset,
        previewImageAssets: previewImageAssets,
        materialType: materialType,
        managementMode: managementMode,
        folderIconId: folderIconId,
        initialSelectedWindowIndex: initialSelectedWindowIndex,
        viewingSavedEstimate: viewingSavedEstimate,
        savedEstimateFirestoreDocId: savedEstimateFirestoreDocId,
      );
}
