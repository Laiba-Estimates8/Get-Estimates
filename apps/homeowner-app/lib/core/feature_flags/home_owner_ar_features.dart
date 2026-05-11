/// Product gate for native AR window measurement (ARCore / ARKit via [ar_flutter_plugin_2]).
///
/// Set to `true` only when you want the “Measure with AR” entry points and AR screen visible.
/// The implementation stays in the app either way; at `false` users only see manual entry.
const bool kShowArWindowMeasureFeature = false;

/// Native AR preview: place the procedural window GLB on a wall (screen-centre ray hit).
const bool kShowArWindowPlaceFeature = false;

/// Inspiration product details: “Apply On Wall” + AR badge / coming-soon AR sheet.
const bool kShowArInspirationApplyOnWallCta = false;
