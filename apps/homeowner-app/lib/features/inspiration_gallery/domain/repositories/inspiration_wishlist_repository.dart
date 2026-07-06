import 'package:app/features/inspiration_gallery/domain/entities/inspiration_saved_design.dart';

abstract class InspirationWishlistRepository {
  List<InspirationSavedDesign> get savedDesigns;

  void toggle({
    required String designId,
    required String title,
    String previewImageUrl = '',
    String? productId,
  });
}
