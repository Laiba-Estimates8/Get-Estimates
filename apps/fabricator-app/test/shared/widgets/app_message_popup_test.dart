import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('does not show a popup for login-required messages', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (buildContext) {
            context = buildContext;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    await AppMessagePopup.show(
      context,
      message: 'Sign in again to continue.',
      isError: true,
    );
    await tester.pump();

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Login to continue'), findsNothing);
  });

  testWidgets('continues to show ordinary messages', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (buildContext) {
            context = buildContext;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    AppMessagePopup.show(context, message: 'Something went wrong.');
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong.'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
  });
}
