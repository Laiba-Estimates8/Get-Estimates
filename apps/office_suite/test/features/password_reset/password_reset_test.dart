import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/features/password_reset/presentation/password_reset_dialog.dart';

void main() {
  testWidgets(
    'recovery directs employees to verified user ID reset without email input',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: PasswordResetDialog())),
      );
      expect(find.text('Reset password using your user ID'), findsOneWidget);
      expect(find.textContaining('verify your identity'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Send reset email'), findsNothing);
      expect(
        find.textContaining('does not submit a reset request'),
        findsOneWidget,
      );
    },
  );
}
