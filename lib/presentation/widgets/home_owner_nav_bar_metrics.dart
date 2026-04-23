/// Design height (px at design width) of the **white strip** of [HomeOwnerBottomNav]
/// above the home indicator, icon-only. Keep in sync with any duplicate clamps.
const double kHomeOwnerNavBarContentDesignPx = 54;
const double kHomeOwnerNavBarContentHeightMin = 48;
const double kHomeOwnerNavBarContentHeightMax = 60;

/// Icon side length inside the bottom nav.
const double kHomeOwnerNavIconSizeMin = 22;
const double kHomeOwnerNavIconSizeMax = 28;

double homeOwnerNavBarContentHeight(
  double Function(double) sy,
) {
  return sy(kHomeOwnerNavBarContentDesignPx)
      .clamp(kHomeOwnerNavBarContentHeightMin, kHomeOwnerNavBarContentHeightMax);
}

double homeOwnerNavIconSide(double Function(double) sr) {
  return sr(24).clamp(kHomeOwnerNavIconSizeMin, kHomeOwnerNavIconSizeMax);
}
