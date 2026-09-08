import 'package:flutter/material.dart';

/// Recovery is completed by an authorized staff member after identity verification.
class PasswordResetDialog extends StatelessWidget {
  const PasswordResetDialog({super.key});

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Reset password using your user ID'),
    content: const SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Text(
          'Contact HR, CTO, or Super Admin and provide your employee user ID. '
          'They will verify your identity, find your ID in Employees, and use '
          'Change password to set a new password directly.\n\n'
          'You do not need an email address or access to an inbox. '
          'If you do not know your user ID, ask HR to find your employee record.\n\n'
          'This screen does not submit a reset request. Contact the authorized person directly.',
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Back to sign in'),
      ),
    ],
  );
}
