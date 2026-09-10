import 'dart:async';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_wishlist_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'inspiration.savedWishlist': ['unknown-owner|Old design'],
    }),
  );

  test(
    'isolates persisted and in-memory wishlist across accounts and guest',
    () async {
      String? uid = 'a';
      final auth = StreamController<String?>.broadcast();
      final repository = InspirationWishlistRepositoryImpl(
        InspirationGalleryLocalDataSource(),
        currentUserId: () => uid,
        authChanges: auth.stream,
      );
      expect((await repository.loadWishlist()).savedDesigns, isEmpty);
      await repository.toggleWishlist(designId: 'gate', title: 'Gate');
      uid = 'b';
      auth.add(uid);
      await Future<void>.delayed(Duration.zero);
      expect((await repository.loadWishlist()).savedDesigns, isEmpty);
      await repository.toggleWishlist(designId: 'door', title: 'Door');
      uid = null;
      auth.add(uid);
      await Future<void>.delayed(Duration.zero);
      expect((await repository.loadWishlist()).savedDesigns, isEmpty);
      uid = 'a';
      auth.add(uid);
      await Future<void>.delayed(Duration.zero);
      expect((await repository.loadWishlist()).savedDesigns, {'gate': 'Gate'});
      await repository.dispose();
      await auth.close();
    },
  );
}
