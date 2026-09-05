import 'package:app/features/architect_workspace/presentation/widgets/architect_description_editor.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/domain/project_uploads.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as q;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'empty editor and formatted descriptions round trip with plain fallback',
    () {
      final empty = RichDescriptionController();
      expect(empty.text, '');
      empty.dispose();
      final controller = RichDescriptionController(
        html:
            '<h2>Title</h2><p><strong>Bold</strong> <em>Italic</em> <u>Underlined</u></p><ul><li>First</li></ul><ol><li>Second</li></ol>',
      );
      expect(controller.text, contains('Bold Italic Underlined'));
      final saved = controller.html;
      for (final tag in ['<h2>', '<strong>', '<em>', '<u>', '<ul>', '<ol>']) {
        expect(saved, contains(tag));
      }
      final reopened = RichDescriptionController(html: saved);
      expect(reopened.text, controller.text);
      final legacy = ArchitectProjectItem.fromJson({
        'id': 'one',
        'title': 'Old',
        'description': 'Text',
        'status': 'Active',
      });
      expect(
        mergeProjectUpload(
          workspace: {
            'projects': [
              {
                'id': 'one',
                'title': 'Old',
                'description': 'Text',
                'status': 'Active',
              },
            ],
          },
          project: {...legacy.toJson(), 'descriptionHtml': saved},
          baseProject: Map<String, dynamic>.from(legacy.toJson()),
          operationId: 'edit',
        ),
        isNotNull,
      );
      controller.dispose();
      reopened.dispose();
    },
  );
  testWidgets('toolbar formats selected text and supports narrow screens', (
    tester,
  ) async {
    final controller = RichDescriptionController(text: 'Design details');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: ArchitectDescriptionEditor(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    controller.quill.updateSelection(
      const TextSelection(baseOffset: 0, extentOffset: 6),
      q.ChangeSource.local,
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Bold'));
    await tester.pumpAndSettle();
    expect(controller.html, contains('<strong>Design</strong>'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
