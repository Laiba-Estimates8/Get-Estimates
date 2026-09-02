String stableMediaCacheKey(String uri, {String contentVersion = ''}) {
  final trimmed = uri.trim();
  if (trimmed.isEmpty) return '';

  var identity = trimmed;
  final parsed = Uri.tryParse(trimmed);
  if (parsed != null && parsed.hasScheme) {
    if (parsed.scheme == 'gs') {
      identity = 'gs://${parsed.host}${parsed.path}';
    } else if (parsed.scheme == 'http' || parsed.scheme == 'https') {
      final decodedPath = Uri.decodeComponent(parsed.path);
      identity = '${parsed.host.toLowerCase()}$decodedPath';
    }
  }

  final version = contentVersion.trim();
  return version.isEmpty ? identity : '$identity#v=$version';
}

String redactedMediaKey(String cacheKey) {
  if (cacheKey.isEmpty) return 'empty';
  return Object.hashAll(<Object>[cacheKey]).toUnsigned(32).toRadixString(16);
}
