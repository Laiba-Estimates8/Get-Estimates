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
bool homeOwnerSummaryIsRemoteOrDataImageUri(String raw) {
  final lower = raw.toLowerCase();
  return lower.startsWith('http://') ||
      lower.startsWith('https://') ||
      lower.startsWith('gs://') ||
      lower.startsWith('data:image/');
}
