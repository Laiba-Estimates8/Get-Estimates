import 'package:flutter/material.dart';

enum HomeownerAuthDialogAction { signup, signin }

class HomeownerAuthRequiredDialog extends StatelessWidget {
  const HomeownerAuthRequiredDialog({
    super.key,
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Maybe later'),
        ),
        OutlinedButton(
          onPressed: () =>
              Navigator.of(context).pop(HomeownerAuthDialogAction.signup),
          child: const Text('Sign Up'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop(HomeownerAuthDialogAction.signin),
          child: const Text('Log In'),
        ),
      ],
    );
  }
}
