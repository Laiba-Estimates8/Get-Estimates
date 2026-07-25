import 'package:app/shared/widgets/homeowner_dropdown_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the shared placeholder and selects an option', (
    tester,
  ) async {
    String? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeownerDropdownField<String>(
            initialValue: null,
            hintText: 'Select aluminum company',
            items: const [
              DropdownMenuItem(value: 'Chawla', child: Text('Chawla')),
              DropdownMenuItem(value: 'Prime', child: Text('Prime')),
            ],
            onChanged: (value) => selected = value,
          ),
        ),
      ),
    );

    expect(find.text('Select aluminum company'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prime').last);
    await tester.pumpAndSettle();

    expect(selected, 'Prime');
    expect(find.text('Prime'), findsOneWidget);
  });

  testWidgets('renders the same dropdown contract in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: HomeownerDropdownField<String>(
            initialValue: null,
            hintText: 'Select city',
            items: const [
              DropdownMenuItem(value: 'Lahore', child: Text('Lahore')),
            ],
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Select city'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
  });
}
