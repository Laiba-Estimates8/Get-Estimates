import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/shared/models/home_owner_category_map.dart';

/// Kicks off embedded SVG decodes in the background, yielding between each so
/// a single event-loop turn is not full of [compute] work (reduces startup jank).
Future<void> warmEmbeddedSvgsForHomeOwnerShell() async {
  final paths = <String>[
    for (final c in HomeOwnerCategoryMap.homeownerMainCategories)
      if (c.svgAsset != null) c.svgAsset!,
    // Architecture + Furnishing load as JPEG rasters (pngAsset) — no SVG warmup needed.
    if (HomeOwnerCategoryMap.homeThirdRowMarbleTiles.svgAsset != null)
      HomeOwnerCategoryMap.homeThirdRowMarbleTiles.svgAsset!,
    'assets/images/bottom_nav_home_icon.svg',
    'assets/images/bottom_nav_estimates_icon.svg',
    'assets/images/bottom_nav_projects_icon.svg',
    'assets/images/bottom_nav_profile_icon.svg',
    'assets/images/home_owner_floating_icon.svg',
  ];
  for (var i = 0; i < paths.length; i++) {
    await embeddedSvgXmlForAsset(paths[i]);
    // Let the framework paint / process input between isolates.
    await Future<void>.delayed(Duration.zero);
  }
}
