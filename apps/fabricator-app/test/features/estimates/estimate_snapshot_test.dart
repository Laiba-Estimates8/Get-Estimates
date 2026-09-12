import 'package:app/features/estimates/shared/data/models/estimate_draft_model.dart';
import 'package:app/features/estimates/shared/data/models/saved_estimate_model.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saved price snapshot and quantity survive serialization', () {
    const saved = SavedEstimate(
      designId: 'id',
      title: 'Panels',
      dateText: '',
      productId: 'product',
      quantity: 2,
      totalPkr: 28350,
      materialPricePerSqft: 150,
    );
    final restored = SavedEstimateModel.fromJson(
      SavedEstimateModel.fromEntity(saved).toJson(),
    ).toEntity();
    expect(restored.totalPkr, 28350);
    expect(restored.quantity, 2);
    expect(restored.productId, 'product');
    const draft = EstimateDraft(designId: 'id', title: 'Panels', quantity: 2);
    final priced = EstimateDraftModel.fromJson(
      EstimateDraftModel.fromEntity(draft.withTotal(28350)).toJson(),
    ).toEntity();
    expect(priced.totalPkr, 28350);
    expect(priced.quantity, 2);
  });

  test('legacy estimates remain readable without invented totals', () {
    final restored = SavedEstimateModel.fromJson({
      'designId': 'legacy',
      'title': 'Old estimate',
    }).toEntity();
    expect(restored.totalPkr, isNull);
    expect(restored.quantity, 1);
    expect(restored.title, 'Old estimate');
  });
}
