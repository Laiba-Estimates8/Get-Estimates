import 'dart:async';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('empty input is recoverable and multiline text saves without a crash', (tester) async {
    String? saved;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) =>
      TextButton(onPressed: () => showArchitectEditorSheet(context,
        title: 'Edit description', label: 'Description', initialValue: '',
        onSave: (value) async { saved = value; }), child: const Text('Edit')))));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a description before saving.'), findsOneWidget);
    final text = List.filled(50, 'Courtyard & kitchen <design> — لاہور').join('\n');
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(saved, text);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stalled save times out and retains editable text', (
    tester,
  ) async {
    final pending = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showArchitectEditorSheet(
              context,
              title: 'Edit description',
              label: 'Description',
              initialValue: 'Keep this text',
              onSave: (_) => pending.future,
            ),
            child: const Text('Edit'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpAndSettle();
    expect(find.textContaining('Unable to save'), findsOneWidget);
    expect(find.text('Keep this text'), findsOneWidget);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'editor retains failed text and closes safely after confirmed save',
    (tester) async {
      var attempts = 0;
      final pending = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showArchitectEditorSheet(
                context,
                title: 'Edit description',
                label: 'Description',
                initialValue: 'Old',
                onSave: (text) async {
                  expect(text, 'New & improved');
                  attempts++;
                  if (attempts == 1) throw StateError('Denied');
                  await pending.future;
                },
              ),
              child: const Text('Edit'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'New & improved');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Unable to save'), findsOneWidget);
      expect(find.text('New & improved'), findsOneWidget);
      await tester.tap(find.text('Save changes'));
      await tester.pump();
      expect(find.text('Saving...'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
      expect(attempts, 2);
    },
  );
}
