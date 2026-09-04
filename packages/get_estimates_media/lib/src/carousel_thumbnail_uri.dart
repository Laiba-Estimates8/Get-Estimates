/// Accept only backend-generated, published carousel derivatives, never originals.
bool isCarouselThumbnailUri(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host != 'firebasestorage.googleapis.com')
    return false;
  try {
    final path = Uri.decodeComponent(uri.path);
    return RegExp(
          r'^/v0/b/get-estimates-pk\.firebasestorage\.app/o/carousel_thumbnails/v1/[a-f0-9]{64}\.webp$',
        ).hasMatch(path) &&
        uri.queryParameters['alt'] == 'media';
  } on FormatException {
    return false;
  }
}
