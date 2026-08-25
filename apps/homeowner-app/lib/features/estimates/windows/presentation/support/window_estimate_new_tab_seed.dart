// Shared defaults and new-tab seeding for the window estimate multi-tab flow.
//
// Product flow (each window tab): Dims → Window style → Inspiration gallery → Summary.
// When the user adds a tab, the Dims step is pre-filled from a reference window; style,
// gallery, and summary-only fields are not copied so the new tab runs the same sequence.

/// Empty row used before / outside of saved Firestore payloads.
Map<String, dynamic> defaultEmptyWindowEstimateRow() {
  final m = <String, dynamic>{
    'window_name': '',
    'width': '0ft',
    'height': '0ft',
    'glazing_index': 0,
    'is_georgian_bar_enabled': false,
    'georgian_bar_design_index': null,
    'frame_color_index': 0,
    'glass_type': 'Non Tampered',
    'glass_color_index': 0,
    'glass_thickness': '6mm',
    'gauge': '',
  };
  normalizeWindowEstimateGeorgianFields(m);
  return m;
}

/// Row fields taken from [reference] to pre-fill the Dims (details) step only.
const _kDimsSeedKeys = <String>[
  'width',
  'height',
  'glazing_index',
  'is_georgian_bar_enabled',
  'georgian_bar_design_index',
  'frame_color_index',
  'glass_type',
  'glass_color_index',
  'glass_thickness',
  'gauge',
  'company',
  'material_origin',
];

/// Builds a new window row: defaults + Dims placeholders from [referenceRow].
///
/// Does not copy [window_name], inspiration URLs/ids, or type-step fields
/// (`window_type_id`, panels, mesh) so the tab must go through style → gallery again.
Map<String, dynamic> seedNewWindowRowFromReference(
  Map<String, dynamic> referenceRow,
) {
  final out = Map<String, dynamic>.from(defaultEmptyWindowEstimateRow());
  for (final k in _kDimsSeedKeys) {
    if (!referenceRow.containsKey(k)) continue;
    final v = referenceRow[k];
    if (v == null) continue;
    if (v is String && v.trim().isEmpty) continue;
    out[k] = v;
  }
  out['window_name'] = '';
  normalizeWindowEstimateGeorgianFields(out);
  return out;
}

/// Builds a new window row for a summary-created additional window.
///
/// This keeps the selected inspiration design and product/window-type metadata from
/// [referenceRow], so Window 2+ can go straight to the aesthetics step instead of
/// forcing the homeowner through Window style and inspiration gallery again.
Map<String, dynamic> seedNewWindowRowForSameDesign(
  Map<String, dynamic> referenceRow, {
  required int index,
}) {
  final out = seedNewWindowRowFromReference(referenceRow);
  const copiedDesignKeys = <String>[
    'window_type_id',
    'window_panel_count',
    'preview_image_url',
    'working_drawing_url',
    'inspiration_design_title',
    'inspiration_design_id',
    'inspiration_product_id',
  ];
  for (final k in copiedDesignKeys) {
    if (!referenceRow.containsKey(k)) continue;
    final v = referenceRow[k];
    if (v == null) continue;
    if (v is String && v.trim().isEmpty) continue;
    out[k] = v;
  }
  final hasMesh = referenceRow['has_mesh'] ?? referenceRow['mesh'];
  if (hasMesh != null) out['has_mesh'] = hasMesh;
  out['window_name'] = 'Window ${index + 1}';
  normalizeWindowEstimateGeorgianFields(out);
  return out;
}

/// Single glaze cannot have Georgian bar; clears flags when glazing is not double.
void normalizeWindowEstimateGeorgianFields(Map<String, dynamic> m) {
  final raw = m['glazing_index'];
  final gi = raw is int
      ? raw
      : (raw is num ? raw.toInt() : int.tryParse('$raw') ?? -1);
  if (gi != 1) {
    m['is_georgian_bar_enabled'] = false;
    m['georgian_bar_design_index'] = null;
  }
}
