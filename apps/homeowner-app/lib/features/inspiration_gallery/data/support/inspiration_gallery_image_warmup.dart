import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/core/services/firebase_initializer.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_data_source.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_session_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> warmInspirationGalleryForSignedInUser({int limit = 32}) async {
  try {
    await FirebaseInitializer.firebaseReady.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    if (FirebaseAuth.instance.currentUser == null) return;

    final sources = await fetchActiveInspirationSources();
    final docs = [...sources.galleryDocs, ...sources.productDocs];
    final uris = <String>[];
    for (final doc in docs) {
      if (uris.length >= limit) break;
      final data = doc.data();
      final galleryUris = collectFirestoreImageUris(data);
      final hero = InspirationRepository.heroAndFallbackForGalleryTile(
        data,
        galleryUris,
      );
      final uri = hero.displayUri;
      if (uri.isEmpty) continue;
      uris.add(uri);
    }

    await FirestoreImagePrecache.warmUris(null, uris, limit: limit);
  } catch (_) {
    /* non-blocking */
  }
}
