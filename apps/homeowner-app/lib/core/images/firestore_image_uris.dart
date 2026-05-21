/// Firestore document → image URI helpers (no Flutter widget dependencies).
library;

/// True if [s] is a data-URI image (Firestore `imageCode` / embedded base64).
bool isFirestoreDataImageUri(String s) {
  final t = s.trim();
  return t.startsWith('data:image/') && t.contains('base64,');
}

/// Prefer Firestore `imageCode`, then common URL fields (https or data URI).
String? resolveFirestoreImageUri(Map<String, dynamic>? data) {
  if (data == null) return null;
  final code = (data['imageCode'] ?? '').toString().trim();
  if (code.isNotEmpty) return code;
  for (final key in [
    'imageUrl',
    'photoUrl',
    'thumbnailUrl',
    'url',
    'image',
    'src',
    'previewUrl',
  ]) {
    final v = (data[key] ?? '').toString().trim();
    if (v.isNotEmpty) return v;
  }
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
      final uri = (m['imageCode'] ?? m['url'] ?? '').toString().trim();
      if (uri.isNotEmpty) out.add(uri);
    }
  }
  return out;
}

/// Primary image plus [imageUrls], [imageCodes], and nested [images] entries.
List<String> collectFirestoreImageUris(Map<String, dynamic> data) {
  final primary = resolveFirestoreImageUri(data)?.trim() ?? '';
  final extras = <String>[
    ..._readStringList(data['imageUrls']),
    ..._readStringList(data['imageCodes']),
    ..._readImageUrisFromImagesField(data['images']),
  ];
  final out = <String>[];
  if (primary.isNotEmpty) out.add(primary);
  for (final e in extras) {
    if (e.isNotEmpty && !out.contains(e)) out.add(e);
  }
  return out;
}
