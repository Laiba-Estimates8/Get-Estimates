import 'package:app/features/messaging/presentation/widgets/professional_chat_composer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'photo-only composer enables send for text and preserves actions',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var sends = 0;
      var photos = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 320,
                child: ProfessionalChatComposer(
                  controller: controller,
                  onSend: () => sends++,
                  onPhoto: () => photos++,
                  bottomInset: 24,
                ),
              ),
            ),
          ),
        ),
      );
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (w) => w is IconButton && w.tooltip == 'Send message',
              ),
            )
            .onPressed,
        isNull,
      );
      expect(find.byIcon(Icons.mic_rounded), findsNothing);
      await tester.tap(find.byTooltip('Send photo'));
      expect(photos, 1);
      await tester.enterText(find.byType(TextField), 'Hello');
      await tester.pump();
      await tester.tap(find.byTooltip('Send message'));
      expect(sends, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('sending disables both actions', (tester) async {
    final controller = TextEditingController(text: 'Hello');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfessionalChatComposer(
            controller: controller,
            onSend: () {},
            onPhoto: () {},
            sending: true,
          ),
        ),
      ),
    );
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == 'Send message',
            ),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == 'Send photo',
            ),
          )
          .onPressed,
      isNull,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
