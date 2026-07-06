import 'package:app/features/estimates/preview/presentation/pages/homeowner_estimate_preview_page.dart'
    as feature;
import 'package:flutter/widgets.dart';

class HomeOwnerEstimatePreviewPage extends StatelessWidget {
  const HomeOwnerEstimatePreviewPage({
    super.key,
    required this.designId,
    required this.title,
    this.previewImageAsset,
    this.previewImageAssets,
    this.dateText,
  });

  final String designId;
  final String title;
  final String? previewImageAsset;
  final List<String>? previewImageAssets;
  final String? dateText;

  @override
  Widget build(BuildContext context) => feature.HomeOwnerEstimatePreviewPage(
    designId: designId,
    title: title,
    previewImageAsset: previewImageAsset,
    previewImageAssets: previewImageAssets,
    dateText: dateText,
  );
}
