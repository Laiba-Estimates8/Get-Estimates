import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_wishlist_repository.dart';

class InspirationWishlistRepositoryImpl
    implements InspirationWishlistRepository {
  InspirationWishlistRepositoryImpl(
    this._local, {
    String? Function()? currentUserId,
    Stream<String?>? authChanges,
  }) : _currentUserId = currentUserId ?? (() => null) {
    _sessionOwner = _activeOwner;
    _authSubscription = authChanges?.listen((_) {
      if (_disposed) return;
      if (_sessionOwner == _activeOwner) return;
      _sessionOwner = _activeOwner;
      _generation++;
      _currentState = null;
      _ownerId = null;
      _controller.add(const InspirationWishlistState());
      unawaited(loadWishlist().then<void>((_) {}, onError: (Object _) {}));
    });
  }

  final String? Function() _currentUserId;
  StreamSubscription<String?>? _authSubscription;
  String? _ownerId;
  late String _sessionOwner;
  bool _disposed = false;
  int _generation = 0;
  Future<void> _writeTail = Future.value();
  String get _activeOwner {
    final uid = _currentUserId();
    return uid == null ? 'guest' : 'user:$uid';
  }

  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    await _authSubscription?.cancel();
    await _controller.close();
  }

  final InspirationGalleryLocalDataSource _local;
  final StreamController<InspirationWishlistState> _controller =
      StreamController<InspirationWishlistState>.broadcast();

  InspirationWishlistState? _currentState;

  @override
  Future<InspirationWishlistState> loadWishlist() async {
    if (_disposed) return const InspirationWishlistState();
    final generation = _generation;
    final owner = _activeOwner;
    if (_ownerId == owner && _currentState != null) return _currentState!;
    final saved = await _local.loadWishlist(ownerId: owner);
    if (_activeOwner != owner || generation != _generation) {
      return loadWishlist();
    }
    _ownerId = owner;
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
  }) {
    final owner = _activeOwner;
    final generation = _generation;
    final operation = _writeTail.then(
      (_) => _toggle(designId, title, owner, generation),
    );
    _writeTail = operation.then<void>((_) {});
    return operation;
  }

  Future<Result<InspirationWishlistState>> _toggle(
    String designId,
    String title,
    String owner,
    int generation,
  ) async {
    try {
      if (_disposed || _activeOwner != owner || generation != _generation) {
        return const ResultFailure(AuthFailure('Account changed. Try again.'));
      }
      final current = Map<String, String>.from(
        (await loadWishlist()).savedDesigns,
      );
      if (current.containsKey(designId)) {
        current.remove(designId);
      } else {
        current[designId] = title;
      }
      if (_disposed || _activeOwner != owner || generation != _generation) {
        return const ResultFailure(AuthFailure('Account changed. Try again.'));
      }
      await _local.saveWishlist(current, ownerId: owner);
      if (_disposed || _activeOwner != owner || generation != _generation) {
        return const ResultFailure(AuthFailure('Account changed. Try again.'));
      }
      _ownerId = owner;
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
