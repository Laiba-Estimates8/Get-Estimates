import 'package:flutter/material.dart';
import '../cubit/estimate_action_cubit.dart';

void showEstimateActionFailure(
  BuildContext context,
  EstimateActionState state,
) {
  final message =
      (state.errorMessage ??
              'Unable to complete this action. Please try again.')
          .replaceFirst('Bad state: ', '');
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
