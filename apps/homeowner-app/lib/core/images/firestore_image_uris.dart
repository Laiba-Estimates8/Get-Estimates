<<<<<<< HEAD
/// Firestore document → image URI helpers (no Flutter widget dependencies).
library;

/// True if [s] is a data-URI image (Firestore `imageCode` / embedded base64).
bool isFirestoreDataImageUri(String s) {
  final t = s.trim();
  return t.startsWith('data:image/') && t.contains('base64,');
}

/// True when [s] looks like a Firebase Resize Images thumbnail variant.
bool isFirestoreResizedThumbnailUri(String s) {
  final t = s.trim().toLowerCase();
  if (t.isEmpty) return false;
  return t.contains('/thumbnails/') ||
      t.contains('_400x400.') ||
      t.contains('_200x200.') ||
      t.contains('_600x600.');
}

/// Prefer lightweight URL fields, then Firestore `imageCode` only as a final
/// legacy fallback. Large data-URI images are expensive to transfer and cache.
String? resolveFirestoreImageUri(Map<String, dynamic>? data) {
  if (data == null) return null;
  for (final key in [
    'thumbnailUrl',
    'imageUrl',
    'photoUrl',
    'url',
    'image',
    'src',
    'previewUrl',
  ]) {
    final v = (data[key] ?? '').toString().trim();
    if (v.isNotEmpty) return v;
  }
  final code = (data['imageCode'] ?? '').toString().trim();
  if (code.isNotEmpty) return code;
  return null;
}

List<String> _readStringList(dynamic value) {
  if (value is! List) return const [];
  return value
      .map((item) => item.toString().trim())
      .where((item) => item.isNotEmpty)
      .toList();
}

List<String> _readImageUrisFromImagesField(dynamic value) {
  if (value is! List) return const [];
  final out = <String>[];
  for (final item in value) {
    if (item is Map) {
      final m = Map<String, dynamic>.from(item);
      final uri = (m['url'] ?? m['imageCode'] ?? '').toString().trim();
      if (uri.isNotEmpty) out.add(uri);
    }
  }
  return out;
}

/// Primary image plus [imageUrls], [imageCodes], and nested [images] entries.
List<String> collectFirestoreImageUris(Map<String, dynamic> data) {
  final extras = <String>[
    ..._readStringList(data['imageUrls']),
    ..._readStringList(data['imageCodes']),
    ..._readImageUrisFromImagesField(data['images']),
  ];
  final primary = resolveFirestoreImageUri(data)?.trim() ?? '';
  final out = <String>[];
  for (final e in extras) {
    if (e.isNotEmpty && !out.contains(e)) out.add(e);
  }
  if (primary.isNotEmpty &&
      !out.contains(primary) &&
      (out.isEmpty || !isFirestoreResizedThumbnailUri(primary))) {
    out.insert(0, primary);
  }
  return out;
}
=======
export 'package:get_estimates_media/get_estimates_media.dart'
    show
        collectFirestoreImageUris,
        isFirestoreDataImageUri,
        isFirestoreResizedThumbnailUri,
        resolveFirestoreImageUri,
        stableMediaCacheKey;
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
