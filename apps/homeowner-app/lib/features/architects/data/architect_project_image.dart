/// Resolves legacy covers and the Designer workspace's uploaded photo list.
String architectProjectImage(Map<String, dynamic> project) {
  for (final key in ['imageUrl', 'coverImageUrl', 'image', 'assetUrl']) {
    final value = project[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  final uploads = project['assetUrls'];
  if (uploads is List) {
    for (final value in uploads) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
  }
  return '';
}
