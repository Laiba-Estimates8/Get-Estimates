import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_wishlist_repository.dart';

class InspirationWishlistRepositoryImpl
    implements InspirationWishlistRepository {
  InspirationWishlistRepositoryImpl(this._local);

  final InspirationGalleryLocalDataSource _local;
  final StreamController<InspirationWishlistState> _controller =
      StreamController<InspirationWishlistState>.broadcast();

  InspirationWishlistState? _currentState;

  @override
  Future<InspirationWishlistState> loadWishlist() async {
    if (_currentState != null) return _currentState!;
    final saved = await _local.loadWishlist();
    _currentState = InspirationWishlistState(savedDesigns: saved);
    _controller.add(_currentState!);
    return _currentState!;
  }

  @override
  Stream<InspirationWishlistState> watchWishlist() async* {
    yield await loadWishlist();
    yield* _controller.stream;
  }

  @override
  Future<Result<InspirationWishlistState>> toggleWishlist({
    required String designId,
    required String title,
  }) async {
    try {
      final current = Map<String, String>.from(
        (await loadWishlist()).savedDesigns,
      );
      if (current.containsKey(designId)) {
        current.remove(designId);
      } else {
        current[designId] = title;
      }
      await _local.saveWishlist(current);
      _currentState = InspirationWishlistState(savedDesigns: current);
      _controller.add(_currentState!);
      return Success(_currentState!);
    } catch (error) {
      return ResultFailure(
        PersistenceFailure('Failed to update the design wishlist.'),
      );
    }
  }
}
