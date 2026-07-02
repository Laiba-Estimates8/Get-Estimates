import 'package:app/features/estimates/shared/data/models/saved_estimate_model.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimates_state.dart';

class SavedEstimatesStateModel {
  const SavedEstimatesStateModel({
    this.estimates = const <SavedEstimateModel>[],
    this.showGlow = false,
  });

  final List<SavedEstimateModel> estimates;
  final bool showGlow;

  SavedEstimatesStateEntity toEntity() {
    return SavedEstimatesStateEntity(
      estimates: estimates
          .map((item) => item.toEntity())
          .toList(growable: false),
      showGlow: showGlow,
    );
  }
}
