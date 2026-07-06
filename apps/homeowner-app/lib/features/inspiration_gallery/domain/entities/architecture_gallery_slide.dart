/// One carousel image for inspiration product details (`products` /
/// [`inspiration_gallery`] mirroring).
///
/// Architecture listings may mark layout-plan uploads as blurred until checkout
/// payment proof is captured for that [productId] (see
/// [ArchitectureLayoutUnlockStore]).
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
  /// until the shopper completes the payment-proof step for an order containing
  /// this product.
  final bool blurUntilPurchase;
}
