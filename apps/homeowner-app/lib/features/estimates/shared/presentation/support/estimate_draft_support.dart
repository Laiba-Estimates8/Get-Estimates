import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';

class EstimateDraftFlowTypes {
  EstimateDraftFlowTypes._();

  static const String windows = 'windows';
  static const String aluminumPanels = 'aluminum_panels';

  static String linear(String flowKind) => 'linear_$flowKind';
}

class EstimateDraftKeys {
  EstimateDraftKeys._();

  static const String latest = 'latest';
}

Future<EstimateDraft?> loadCurrentScopeEstimateDraft({
  required String flowType,
  String draftKey = EstimateDraftKeys.latest,
}) async {
  final drafts = await HomeownerEstimateFeatureAccess.watchCurrentScopeDrafts(
    flowType: flowType,
  ).first;
  for (final draft in drafts) {
    if (draft.draftKey == draftKey) {
      return draft;
    }
  }
  return null;
}
