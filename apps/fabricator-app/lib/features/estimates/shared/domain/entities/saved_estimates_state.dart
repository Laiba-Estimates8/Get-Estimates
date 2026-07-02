import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';

class SavedEstimatesStateEntity {
  const SavedEstimatesStateEntity({
    this.estimates = const <SavedEstimate>[],
    this.showGlow = false,
  });

  final List<SavedEstimate> estimates;
  final bool showGlow;
}
