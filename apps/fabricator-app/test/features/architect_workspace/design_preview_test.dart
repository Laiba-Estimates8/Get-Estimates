import 'package:app/features/architect_workspace/presentation/pages/architect_design_library_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_design_preview_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const image =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aH1kAAAAASUVORK5CYII=';

void main() {
  testWidgets('square card opens full-page multi-image preview and returns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GridView.count(
            crossAxisCount: 2,
            children: [
              ArchitectDesignCard(
                index: 0,
                name: 'Courtyard home',
                documentId: 'draft-id',
                status: 'pending',
                url: '',
                imageUrls: const [image],
                description: 'A home with a shaded courtyard.',
                createdAt: DateTime(2026),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(ArchitectDesignCard));
    await tester.pumpAndSettle();
    expect(find.byType(ArchitectDesignPreviewPage), findsOneWidget);
    expect(find.text('Courtyard home'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    await tester.tap(find.byTooltip('Back to My Designs'));
    await tester.pumpAndSettle();
    expect(find.byType(ArchitectDesignPreviewPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'carousel changes images, opens zoom and scrolls long description',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ArchitectDesignPreviewPage(
            title: 'Courtyard',
            status: 'approved',
            imageUrls: const [image, image],
            description: '${'Design details. ' * 150}End of description.',
          ),
        ),
      );
      await tester.pumpAndSettle();
      final carousel = find.byKey(const ValueKey('design-preview-carousel'));
      await tester.drag(carousel, const Offset(-700, 0));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Image 2 of 2'), findsOneWidget);
      await tester.tap(carousel);
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byTooltip('Close full image'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -1000));
      await tester.pumpAndSettle();
      final description = find.textContaining('End of description.');
      expect(description, findsOneWidget);
      final scrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(description).dy, greaterThan(0));
      expect(
        tester.getBottomLeft(description).dy,
        lessThanOrEqualTo(
          tester.view.physicalSize.height / tester.view.devicePixelRatio,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
