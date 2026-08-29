import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/services/firebase_initializer.dart';
import 'package:app/features/inspiration_gallery/presentation/support/homeowner_inspiration_gallery_feature_access.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> warmInspirationGalleryForSignedInUser({int limit = 3}) async {
  try {
    await FirebaseInitializer.firebaseReady.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    if (FirebaseAuth.instance.currentUser == null) return;

    var items =
        await HomeownerInspirationGalleryFeatureAccess.getCachedGalleryItems();
    if (items.isEmpty) {
      await HomeownerInspirationGalleryFeatureAccess.refreshGalleryItems();
      items =
          await HomeownerInspirationGalleryFeatureAccess.getCachedGalleryItems();
    }
    final uris = <String>[];
    for (final item in items) {
      if (uris.length >= limit) break;
      final uri = (item.heroImageUrl ?? '').trim();
      if (uri.isEmpty) continue;
      uris.add(uri);
    }

    await FirestoreImagePrecache.warmUris(null, uris, limit: limit);
  } catch (_) {
    /* non-blocking */
  }
}
