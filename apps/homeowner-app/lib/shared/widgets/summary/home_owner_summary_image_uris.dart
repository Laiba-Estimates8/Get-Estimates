/// Merges optional route list with a single legacy field into a de-duplicated list
/// of non-empty image URI strings.
List<String> homeOwnerCoalesceSummaryImageUris({
  List<dynamic>? previewImageAssets,
  String? single,
}) {
  final out = <String>[];
  if (previewImageAssets != null) {
    for (final e in previewImageAssets) {
      final s = e?.toString().trim() ?? '';
      if (s.isNotEmpty) out.add(s);
    }
  }
  if (out.isNotEmpty) return out;
  final o = (single ?? '').trim();
  if (o.isEmpty) return const [];
  if (o.contains('|')) {
    final parts = <String>[];
    for (final p in o.split('|')) {
      final t = p.trim();
      if (t.isNotEmpty) parts.add(t);
    }
    return parts;
  }
  return [o];
}

List<String> homeOwnerStringListFromDynamic(List<dynamic>? raw) {
  if (raw == null) return const [];
  final out = <String>[];
  for (final e in raw) {
    final s = e?.toString().trim() ?? '';
    if (s.isNotEmpty) out.add(s);
  }
  return out;
}

/// Network / data / gs — anything that should not use [Image.asset].
/// Image URIs stored on [bid_projects.estimatePayload] for marketplace listings.
List<String> homeOwnerMarketplaceImageUrisFromPayload(
  Map<String, dynamic> payload,
) {
  final multi = payload['previewImageAssets'];
  final list = multi is List ? multi : null;
  final single =
      payload['previewImageUrl']?.toString() ??
      payload['previewImageAsset']?.toString();
  return homeOwnerCoalesceSummaryImageUris(
    previewImageAssets: list,
    single: single,
  );
}

/// Fields to merge into `estimatePayload` when posting to marketplace.
Map<String, dynamic> homeOwnerMarketplacePreviewPayloadFields(
  List<String> imageUris,
) {
  final uris = imageUris
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
  if (uris.isEmpty) return {};
  if (uris.length == 1) {
    return {'previewImageAsset': uris.first};
  }
  return {'previewImageAsset': uris.first, 'previewImageAssets': uris};
}

bool homeOwnerSummaryIsRemoteOrDataImageUri(String raw) {
  final lower = raw.toLowerCase();
  return lower.startsWith('http://') ||
      lower.startsWith('https://') ||
      lower.startsWith('gs://') ||
      lower.startsWith('data:image/');
}
