import 'package:app/features/estimates/aluminum_panels/presentation/pages/homeowner_aluminum_panels_summary_page.dart'
    as feature;
import 'package:flutter/widgets.dart';

class HomeOwnerAluminumPanelsSummaryPage extends StatelessWidget {
  const HomeOwnerAluminumPanelsSummaryPage({
    super.key,
    required this.designId,
    required this.title,
    this.previewImageAsset,
    this.previewImageUrl,
    this.previewImageAssets,
    this.flowLabel = 'Aluminum Panels',
    this.lengthText = '0',
    this.heightText = '0',
    this.viewingSavedEstimate = false,
    this.savedEstimateFirestoreDocId,
  });

  final String designId;
  final String title;
  final String? previewImageAsset;
  final String? previewImageUrl;
  final List<String>? previewImageAssets;
  final String flowLabel;
  final String lengthText;
  final String heightText;
  final bool viewingSavedEstimate;
  final String? savedEstimateFirestoreDocId;

  @override
  Widget build(BuildContext context) =>
      feature.HomeOwnerAluminumPanelsSummaryPage(
        designId: designId,
        title: title,
        previewImageAsset: previewImageAsset,
        previewImageUrl: previewImageUrl,
        previewImageAssets: previewImageAssets,
        flowLabel: flowLabel,
        lengthText: lengthText,
        heightText: heightText,
        viewingSavedEstimate: viewingSavedEstimate,
        savedEstimateFirestoreDocId: savedEstimateFirestoreDocId,
      );
}
