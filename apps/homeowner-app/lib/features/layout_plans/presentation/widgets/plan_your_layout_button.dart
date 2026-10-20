import 'package:flutter/material.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/app/router/app_router.dart';

class PlanYourLayoutButton extends StatelessWidget {
  const PlanYourLayoutButton({super.key});
  @override
  Widget build(BuildContext context) => FilledButton.icon(
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.primaryGrEnd,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    onPressed: () => AppRouter.push(context, AppRouter.homeOwnerLayoutPlans),
    icon: const Icon(Icons.architecture_outlined),
    label: const Text('Plan your layout'),
  );
}
