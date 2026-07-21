import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('confirm popup returns the destructive action result', (
    tester,
  ) async {
    bool? confirmed;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                confirmed = await AppMessagePopup.confirm(
                  context,
                  title: 'Delete estimate?',
                  message: 'This permanently removes the estimate.',
                  confirmLabel: 'Delete',
                  isDestructive: true,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Delete estimate?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(confirmed, isTrue);
  });

  testWidgets('prompt popup returns a trimmed name', (tester) async {
    String? submittedName;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                submittedName = await AppMessagePopup.prompt(
                  context,
                  title: 'Edit board name',
                  fieldLabel: 'Board name',
                  initialValue: 'Old name',
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '  Updated board  ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(submittedName, 'Updated board');
  });
}
