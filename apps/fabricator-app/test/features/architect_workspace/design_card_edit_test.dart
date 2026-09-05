import 'dart:async';
import 'package:app/features/architect_workspace/presentation/pages/architect_design_library_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('library card saves the document ID and keeps failed edits open', (tester) async {
    var attempts = 0;
    final pending = Completer<void>();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: SizedBox(
      width: 340, height: 360,
      child: ArchitectDesignCard(index: 0, name: 'Courtyard', documentId: 'draft-document-id',
        status: 'pending', url: '', description: 'Original', createdAt: DateTime(2026),
        onSaveDescription: (id, value) async {
          expect(id, 'draft-document-id');
          expect(value, 'Updated design');
          attempts++;
          if (attempts == 1) throw StateError('permission denied');
          await pending.future;
        }),
    )))));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit description'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Updated design');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Unable to save'), findsOneWidget);
    expect(find.text('Updated design'), findsOneWidget);
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    expect(find.text('Saving...'), findsOneWidget);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(attempts, 2);
    expect(tester.takeException(), isNull);
  });
}
