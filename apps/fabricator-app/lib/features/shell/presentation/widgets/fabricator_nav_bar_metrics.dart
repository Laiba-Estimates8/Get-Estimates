const double kFabricatorNavBarContentDesignPx = 72;
const double kFabricatorNavBarContentHeightMin = 64;
const double kFabricatorNavBarContentHeightMax = 86;

const double kFabricatorNavIconSizeMin = 22;
const double kFabricatorNavIconSizeMax = 28;

double fabricatorNavBarContentHeight(
  double Function(double) sy,
) {
  return sy(kFabricatorNavBarContentDesignPx)
      .clamp(kFabricatorNavBarContentHeightMin, kFabricatorNavBarContentHeightMax);
}

double fabricatorNavIconSide(double Function(double) sr) {
  return sr(24).clamp(kFabricatorNavIconSizeMin, kFabricatorNavIconSizeMax);
}
