bool isFirestoreDataImageUri(String value) {
  final trimmed = value.trim();
  return trimmed.startsWith('data:image/') && trimmed.contains('base64,');
}

bool isFirestoreResizedThumbnailUri(String value) {
  final trimmed = value.trim().toLowerCase();
  return trimmed.contains('/thumbnails/') ||
      trimmed.contains('_400x400.') ||
      trimmed.contains('_600x600.') ||
      trimmed.contains('_200x200.');
}

String? resolveFirestoreImageUri(Map<String, dynamic>? data) {
  if (data == null) return null;
  for (final key in <String>[
    'thumbnailUrl',
    'previewImageUrl',
    'imageUrl',
    'photoUrl',
    'url',
    'image',
    'src',
  ]) {
    final value = (data[key] ?? '').toString().trim();
    if (value.isNotEmpty) return value;
  }
  final code = (data['imageCode'] ?? '').toString().trim();
  return code.isEmpty ? null : code;
}

List<String> _strings(dynamic value) => value is List
    ? value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false)
    : const <String>[];

List<String> collectFirestoreImageUris(Map<String, dynamic> data) {
  final candidates = <String>[
    ..._strings(data['imageUrls']),
    ..._strings(data['galleryImageUrls']),
    ..._strings(data['imageCodes']),
  ];
  final images = data['images'];
  if (images is List) {
    for (final item in images) {
      if (item is! Map) continue;
      final row = Map<String, dynamic>.from(item);
      final uri =
          (row['url'] ??
                  row['downloadUrl'] ??
                  row['storageUrl'] ??
                  row['storagePath'] ??
                  row['imageCode'] ??
                  '')
              .toString()
              .trim();
      if (uri.isNotEmpty) candidates.add(uri);
    }
  }
  final primary = resolveFirestoreImageUri(data)?.trim() ?? '';
  final output = <String>[];
  for (final uri in candidates) {
    if (!output.contains(uri)) output.add(uri);
  }
  if (primary.isNotEmpty &&
      !output.contains(primary) &&
      (output.isEmpty || !isFirestoreResizedThumbnailUri(primary))) {
    output.insert(0, primary);
  }
  return output;
}
