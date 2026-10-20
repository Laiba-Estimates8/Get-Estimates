import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/core/theme/app_theme.dart';
import 'package:app/features/layout_plans/domain/layout_plan.dart';
import 'package:app/features/layout_plans/presentation/bloc/layout_plan_cubit.dart';
import 'package:app/features/layout_plans/presentation/pages/layout_plans_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_plans_test.dart' as fixtures;

Future<void> mount(
  WidgetTester tester,
  LayoutPlanCubit cubit, {
  Size size = const Size(390, 844),
  double textScale = 1,
  bool dark = false,
  bool reducedMotion = false,
}) async {
  await tester.binding.setSurfaceSize(size);
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reducedMotion,
        ),
        child: child!,
      ),
      home: RepaintBoundary(
        key: const ValueKey('layout-preview'),
        child: BlocProvider.value(value: cubit, child: const LayoutPlansPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> preview(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('LAYOUT_PREVIEWS')) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('layout-preview')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final directory = Directory('../../output/layout-ui-2026-10-19')
      ..createSync(recursive: true);
    File(
      '${directory.path}/$name.png',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    if (!const bool.fromEnvironment('LAYOUT_PREVIEWS')) return;
    const fontPath = String.fromEnvironment('LAYOUT_PREVIEW_FONT');
    final font = await File(fontPath).readAsBytes();
    final bytes = ByteData.sublistView(font);
    for (final family in ['AloeveraSans', 'Ahem', 'Roboto']) {
      await ui.loadFontFromList(bytes.buffer.asUint8List(), fontFamily: family);
    }
    final icons = await rootBundle.load('fonts/MaterialIcons-Regular.otf');
    await ui.loadFontFromList(
      icons.buffer.asUint8List(),
      fontFamily: 'MaterialIcons',
    );
  });
  testWidgets(
    'animated steps preserve entered dimensions and room counts on back navigation',
    (tester) async {
      final repo = fixtures.FakePlans();
      final cubit = LayoutPlanCubit(repo);
      await cubit.initialize();
      await mount(tester, cubit);
      await preview(tester, '01-plot');
      final width = find.byKey(const ValueKey('draft-1:width'));
      await tester.ensureVisible(width);
      await tester.enterText(width, '35');
      await tester.tap(find.text('Continue'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      await preview(tester, '02-spaces');
      final moreBedrooms = find.byTooltip('More Bedrooms');
      await tester.ensureVisible(moreBedrooms);
      await tester.tap(moreBedrooms);
      await tester.pumpAndSettle();
      expect(cubit.state.draft!.brief['bedrooms'], '5');
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(width);
      expect(tester.widget<TextFormField>(width).initialValue, '35');
      expect(cubit.state.draft!.brief['bedrooms'], '5');
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
      }
      await preview(tester, '03-inspiration');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await preview(tester, '04-review');
      expect(find.text('Submit request'), findsOneWidget);
      expect(repo.submissions, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        await cubit.close();
        await repo.dispose();
      });
      await tester.binding.setSurfaceSize(null);
    },
  );

  for (final dark in [false, true]) {
    testWidgets(
      'all steps fit small screens with large text and reduced motion, dark=$dark',
      (tester) async {
        final repo = fixtures.FakePlans();
        final cubit = LayoutPlanCubit(repo);
        await cubit.initialize();
        await mount(
          tester,
          cubit,
          size: const Size(320, 640),
          textScale: 1.8,
          dark: dark,
          reducedMotion: true,
        );
        for (var step = 0; step < 4; step++) {
          expect(tester.takeException(), isNull, reason: 'step $step');
          if (step < 3) {
            await tester.tap(find.text('Continue'));
            await tester.pumpAndSettle();
          }
        }
        expect(find.text('Submit request'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(() async {
          await cubit.close();
          await repo.dispose();
        });
        await tester.binding.setSurfaceSize(null);
      },
    );
  }

  testWidgets(
    'saved request opens real delivered version and keeps acceptance confirmation',
    (tester) async {
      final repo = fixtures.FakePlans()
        ..requests = [fixtures.delivered()]
        ..versions = [
          LayoutPlanVersion(
            id: 'v1',
            title: 'Landscape concept',
            notes: 'Prepared from your saved brief.',
            pdfPath: 'private/concept.pdf',
            createdAt: DateTime(2026, 10, 19),
          ),
        ];
      final cubit = LayoutPlanCubit(repo);
      await cubit.initialize();
      await mount(tester, cubit);
      await tester.tap(find.text('My requests'));
      await tester.pumpAndSettle();
      await preview(tester, '05-requests');
      await tester.ensureVisible(find.text('Lahore · 30 × 60 ft'));
      await tester.tap(find.text('Lahore · 30 × 60 ft'));
      await tester.pumpAndSettle();
      await preview(tester, '06-request-details');
      await tester.scrollUntilVisible(
        find.text('Accept concept'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Latest concept'), findsOneWidget);
      expect(find.text('View / download PDF'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Accept concept'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept concept'));
      await tester.pumpAndSettle();
      expect(find.text('Accept this concept?'), findsOneWidget);
      expect(repo.responses, 0);
      await tester.tap(find.text('Keep reviewing'));
      await tester.pumpAndSettle();
      expect(repo.responses, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        await cubit.close();
        await repo.dispose();
      });
      await tester.binding.setSurfaceSize(null);
    },
  );
}
