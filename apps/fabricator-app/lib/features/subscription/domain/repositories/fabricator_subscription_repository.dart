import 'package:app/core/result/result.dart';
import 'package:app/features/subscription/domain/entities/fabricator_subscription_view_data.dart';

abstract class FabricatorSubscriptionRepository {
  Stream<Result<FabricatorSubscriptionViewData>> watchViewData();

  Future<Result<void>> ensureSubscriptionRecord();

  Future<Result<void>> submitPaymentProof({
    required String planId,
    required String planLabel,
    required String planInterval,
    required int amountPkr,
    required String payerName,
    required String localImagePath,
  });

  Future<Result<void>> updateCancelAtPeriodEnd(bool enabled);
}
