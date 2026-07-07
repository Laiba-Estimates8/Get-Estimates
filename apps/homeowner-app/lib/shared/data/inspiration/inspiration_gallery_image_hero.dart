import 'package:app/core/images/firestore_image_uris.dart';

({String displayUri, String fallbackUri}) resolveInspirationGalleryImageHero(
  Map<String, dynamic> data,
  List<String> galleryUris,
) {
  final thumbnail = (data['thumbnailUrl'] ?? '').toString().trim();
  final fullSize = galleryUris.isNotEmpty
      ? galleryUris.first
      : (resolveFirestoreImageUri(data)?.trim() ?? '');
  if (thumbnail.isNotEmpty && thumbnail != fullSize) {
    return (displayUri: thumbnail, fallbackUri: fullSize);
  }
  return (displayUri: fullSize, fallbackUri: '');
}

String resolveInspirationGalleryTileImageUri(
  Map<String, dynamic> data,
  List<String> galleryUris,
) => resolveInspirationGalleryImageHero(data, galleryUris).displayUri;
