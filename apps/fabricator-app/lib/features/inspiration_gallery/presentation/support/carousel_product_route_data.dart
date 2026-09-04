import '../../domain/entities/carousel_product.dart';

Map<String, dynamic> carouselProductRouteData(CarouselProduct product) => {
  'designId': product.designId,
  'productId': product.productId,
  'title': product.title,
  'previewImageUrl': product.images.first,
  'fallbackImageUrl': '',
  'galleryImageUrls': product.images,
  'description': product.description,
  'descriptionHtml': product.descriptionHtml,
  'displayTags': product.tags,
  'architectureImageKinds': product.imageKinds,
  'architectureLayoutLocked': product.imageLocks,
};
