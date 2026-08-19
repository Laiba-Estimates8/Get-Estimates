import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ArchitectApprovalPendingPage extends StatelessWidget {
  const ArchitectApprovalPendingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 42,
                  backgroundColor: Color(0xFFEAF4EF),
                  child: Icon(
                    Icons.verified_user_outlined,
                    size: 42,
                    color: Color(0xFF3F7F62),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Architect verification pending',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textFor(context),
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Your professional details and credential document were submitted securely. We will review your profile before it is shown to homeowners.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.mutedFor(context),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () =>
                      context.goNamed(AppRouter.architectProfile),
                  icon: const Icon(Icons.person_outline),
                  label: const Text('Review my profile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
