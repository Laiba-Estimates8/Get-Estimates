import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_estimates_pricing/get_estimates_pricing.dart';
import '../../domain/window_pricing_repository.dart';

class WindowPricingState {
  const WindowPricingState({
    this.rows = const [],
    this.ready = false,
    this.error,
  });
  final List<({String label, double total})> rows;
  final bool ready;
  final String? error;
  double get total => ready && rows.isNotEmpty ? rows.first.total : 0;
}

class WindowPricingCubit extends Cubit<WindowPricingState> {
  WindowPricingCubit(this._watch) : super(const WindowPricingState());
  final WatchWindowPricingUseCase _watch;
  StreamSubscription<MaterialPricingDoc>? _subscription;
  int _generation = 0;

  void load(String materialType, List<Map<String, dynamic>> estimates) {
    final generation = ++_generation;
    unawaited(_subscription?.cancel());
    emit(const WindowPricingState());
    _subscription = _watch().listen(
      (doc) {
        if (isClosed || generation != _generation) return;
        final valid =
            estimates.isNotEmpty &&
            estimates.every(
              (row) => WindowEstimateMaterialPricing.areaSqFt(row) > 0,
            );
        emit(
          WindowPricingState(
            rows: valid
                ? WindowEstimateMaterialPricing.allBrandTotalsAcrossWindows(
                    doc: doc,
                    materialType: materialType,
                    windowEstimates: estimates,
                  )
                : const [],
            ready: valid,
            error: valid
                ? null
                : 'Enter valid window dimensions before saving.',
          ),
        );
      },
      onError: (Object error) {
        if (!isClosed && generation == _generation) {
          emit(WindowPricingState(error: '$error'));
        }
      },
    );
  }

  @override
  Future<void> close() async {
    _generation++;
    await _subscription?.cancel();
    await super.close();
  }
}
