import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/architect_workspace/domain/design_image_analysis.dart';
import 'package:app/features/architect_workspace/presentation/cubit/design_image_analysis_cubit.dart';
import 'package:app/features/architect_workspace/presentation/widgets/architect_description_ai_button.dart';
import 'package:app/features/architect_workspace/presentation/widgets/architect_description_editor.dart';
class FakeVision implements DesignImageAnalysisRepository {
  List<String>? seen;
  bool fail = false;
  @override
  Future<DesignImageAnalysis> analyze(List<String> pictures, String context) async {
    seen = pictures;
    if (fail) throw const FormatException('AI is offline');
    return const DesignImageAnalysis('Visible timber-look door.', ['Vertical panels'], ['Confirm dimensions on site']);
  }
}
void main() {
  test('validates photos and caps analysis at three', () async {
    final repo = FakeVision();
    final cubit = DesignImageAnalysisCubit(AnalyzeDesignPictures(repo));
    await cubit.generate([], '');
    expect(cubit.state.error, contains('Add a picture'));
    expect(repo.seen, isNull);
    await cubit.generate(['a','b','c','d'], 'Door');
    expect(repo.seen, ['a','b','c']);
    expect(cubit.state.result!.text, contains('Specifications to confirm'));
    repo.fail = true;
    await cubit.generate(['a'], '');
    expect(cubit.state.error, 'AI is offline');
    expect(cubit.state.result, isNull);
    await cubit.close();
  });
  testWidgets('AI requires review and cancellation preserves the description', (tester) async {
    final controller = RichDescriptionController(text: 'My original description');
    final repo = FakeVision();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ArchitectDescriptionAiButton(
      controller: controller, pictures: () => ['a'], contextText: () => 'Door', analyze: AnalyzeDesignPictures(repo),
    ))));
    await tester.tap(find.text('AI'));
    await tester.pumpAndSettle();
    expect(find.text('Review AI description'), findsOneWidget);
    expect(controller.text, 'My original description');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(controller.text, 'My original description');
    await tester.tap(find.text('AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Append'));
    await tester.pumpAndSettle();
    expect(controller.text, startsWith('My original description'));
    expect(controller.text, contains('Vertical panels'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
