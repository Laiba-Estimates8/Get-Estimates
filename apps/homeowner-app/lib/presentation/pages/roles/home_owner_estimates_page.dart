import 'package:app/core/home_owner/home_owner_saved_tab.dart';
import 'package:app/features/estimates/saved_estimates/presentation/pages/homeowner_estimates_page.dart'
    as feature;
import 'package:flutter/widgets.dart';

class HomeOwnerEstimatesPage extends StatelessWidget {
  const HomeOwnerEstimatesPage({
    super.key,
    this.highlightEstimateId,
    this.initialPrimaryTab = HomeOwnerSavedTab.estimates,
  });

  final String? highlightEstimateId;
  final HomeOwnerSavedTab initialPrimaryTab;

  @override
  Widget build(BuildContext context) => feature.HomeOwnerEstimatesPage(
    highlightEstimateId: highlightEstimateId,
    initialPrimaryTab: initialPrimaryTab,
  );
}
