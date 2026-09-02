import 'package:app/core/sync/fabricator_operation_outbox.dart';
import 'package:app/core/sync/pending_fabricator_operation.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/shared/widgets/pending_sync_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final outbox = FabricatorOperationOutbox.instance;

  tearDown(() {
    outbox.operations.value = const <PendingFabricatorOperation>[];
  });

  for (final brightness in <Brightness>[Brightness.light, Brightness.dark]) {
    testWidgets(
      'shows accessible failed sync state in ${brightness.name} mode',
      (tester) async {
        outbox.operations.value = <PendingFabricatorOperation>[
          PendingFabricatorOperation(
            id: 'payment-1',
            type: 'subscription_payment',
            payload: const <String, dynamic>{},
            stagedAssetPaths: const <String>[],
            attempts: 1,
            nextRetryAt: DateTime.now(),
            state: PendingFabricatorOperationState.failed,
            safeErrorCode: 'unavailable',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            home: const Scaffold(
              body: PendingSyncBanner(operationType: 'subscription_payment'),
            ),
          ),
        );

        expect(find.text('Sync failed'), findsOneWidget);
        expect(find.byTooltip('Retry sync'), findsOneWidget);
        expect(tester.getSize(find.byType(IconButton)), const Size(48, 48));

        final decorated = tester.widget<Container>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Container && widget.decoration is BoxDecoration,
          ),
        );
        final decoration = decorated.decoration! as BoxDecoration;
        expect(
          decoration.color,
<<<<<<< HEAD
        brightness == Brightness.dark
            ? AppColors.darkSurfaceElevated
            : const Color(0xFFF0F5F3),
=======
          brightness == Brightness.dark
              ? AppColors.darkSurfaceElevated
              : const Color(0xFFF0F5F3),
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
        );
      },
    );
  }
}
