import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/messaging/presentation/pages/homeowner_architect_chat_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('designer chat follows dark and light themes', (tester) async {
    for (final dark in [true, false]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          home: const HomeownerArchitectChatPage(),
        ),
      );
      await tester.pumpAndSettle();
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      final header = tester.widget<AppBar>(find.byType(AppBar));
      expect(
        scaffold.backgroundColor,
        dark ? AppColors.darkBackground : const Color(0xFFF0F5F3),
      );
      expect(
        header.backgroundColor,
        dark ? AppColors.darkSurface : Colors.white,
      );
      expect(
        header.foregroundColor,
        dark ? AppColors.darkText : const Color(0xFF25352E),
      );
      expect(
        header.systemOverlayStyle,
        dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      );
      expect(tester.takeException(), isNull);
    }
  });
}
