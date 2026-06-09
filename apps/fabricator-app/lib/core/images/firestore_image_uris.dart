library;

bool isFirestoreDataImageUri(String s) {
  final t = s.trim();
  return t.startsWith('data:image/') && t.contains('base64,');
}

bool isFirestoreResizedThumbnailUri(String s) {
  final t = s.trim().toLowerCase();
  if (t.isEmpty) return false;
  return t.contains('/thumbnails/') ||
      t.contains('_400x400.') ||
      t.contains('_200x200.') ||
      t.contains('_600x600.');
}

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
    final value = (data[key] ?? '').toString().trim();
    if (value.isNotEmpty) return value;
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
      final map = Map<String, dynamic>.from(item);
      final uri = (map['imageCode'] ?? map['url'] ?? '').toString().trim();
      if (uri.isNotEmpty) out.add(uri);
    }
  }
  return out;
}

List<String> collectFirestoreImageUris(Map<String, dynamic> data) {
  final extras = <String>[
    ..._readStringList(data['imageUrls']),
    ..._readStringList(data['imageCodes']),
    ..._readImageUrisFromImagesField(data['images']),
  ];
  final primary = resolveFirestoreImageUri(data)?.trim() ?? '';
  final out = <String>[];
  for (final entry in extras) {
    if (entry.isNotEmpty && !out.contains(entry)) out.add(entry);
  }
  if (primary.isNotEmpty &&
      !out.contains(primary) &&
      (out.isEmpty || !isFirestoreResizedThumbnailUri(primary))) {
    out.insert(0, primary);
  }
  return out;
}
