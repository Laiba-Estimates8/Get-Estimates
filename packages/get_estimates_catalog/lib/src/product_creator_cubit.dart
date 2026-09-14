import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'product_creator.dart';

class ProductCreatorCubit extends Cubit<ProductCreator?> {
  ProductCreatorCubit(this.watchCreator) : super(null);
  final WatchProductCreator watchCreator;
  StreamSubscription<ProductCreator>? _subscription;
  int _generation = 0;
  Timer? _retry;
  int _retryCount = 0;
  void showPlatform() {
    _generation++;
    _retry?.cancel();
    unawaited(_subscription?.cancel());
    emit(const ProductCreator());
  }

  Future<void> load(String id, {bool retry = false}) async {
    _retry?.cancel();
    if (!retry) _retryCount = 0;
    final generation = ++_generation;
    await _subscription?.cancel();
    if (isClosed || generation != _generation) return;
    if (!retry) emit(null);
    _subscription = watchCreator(id).listen(
      (creator) {
        if (!isClosed && generation == _generation) {
          _retryCount = 0;
          emit(creator);
        }
      },
      onError: (Object _) {
        if (!isClosed && generation == _generation && _retryCount < 3) {
          _retryCount++;
          _retry = Timer(Duration(seconds: 2 * _retryCount), () {
            if (!isClosed && generation == _generation)
              unawaited(load(id, retry: true));
          });
        }
      },
    );
  }

  @override
  Future<void> close() async {
    _retry?.cancel();
    _generation++;
    await _subscription?.cancel();
    return super.close();
  }
}
