/// Filters inspiration gallery tag strings for homeowner-facing UI chips.
///
/// Internal Firestore tags use `namespace:value` (e.g. `exterior_plot:5_marla`)
/// for routing and filters; those must never appear as product labels.
bool isInspirationUserVisibleTag(String raw) {
  final tag = raw.trim();
  if (tag.isEmpty) return false;
  if (tag.contains(':') || tag.contains('：')) return false;

  final lower = tag.toLowerCase();
  const hiddenPrefixes = [
    'exterior_plot',
    'window_type',
    'wardrobe_subcat',
    'ceiling_room',
    'space_room',
    'railings_line',
    'pillar',
  ];
  for (final prefix in hiddenPrefixes) {
    if (lower == prefix || lower.startsWith('$prefix:')) return false;
  }
  return true;
}

List<String> inspirationUserVisibleTags(Iterable<String> tags) {
  final out = <String>[];
  for (final raw in tags) {
    final tag = raw.trim();
    if (!isInspirationUserVisibleTag(tag)) continue;
    if (!out.contains(tag)) out.add(tag);
  }
  return out;
}
