/// One carousel image for inspiration product details (`products` /
/// [`inspiration_gallery`] mirroring).
///
/// Layout previews stay blurred until the current account has a server-reviewed
/// purchase. This presentation flag is not an original-file access boundary.
class ArchitectureGallerySlide {
  const ArchitectureGallerySlide({
    required this.uri,
    this.fallbackUri,
    this.blurUntilPurchase = false,
  });

  /// Remote URL / data URI / Firebase image code resolved like other gallery images.
  final String uri;

  /// Full-size URL to retry when [uri] is a `/thumbnails/...` URL that 404s.
  final String? fallbackUri;

  /// When true and layouts are gated, the homeowner sees a heavy blur overlay
  /// until a reviewed purchase is associated with the current account.
  final bool blurUntilPurchase;
}
