import 'package:app/core/theme/app_theme.dart';
import 'package:app/features/shell/domain/entities/fabricator_business_overview.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_business_overview_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const overview = FabricatorBusinessOverview(
    submittedBids: 24,
    activeJobs: 8,
    pendingBids: 12,
    buckets: [
      FabricatorOverviewBucket('M', 2),
      FabricatorOverviewBucket('T', 1),
      FabricatorOverviewBucket('W', 4),
      FabricatorOverviewBucket('T', 3),
      FabricatorOverviewBucket('F', 5),
      FabricatorOverviewBucket('S', 6),
      FabricatorOverviewBucket('S', 3),
    ],
  );
  for (final width in [320.0, 390.0, 768.0]) {
    for (final dark in [false, true]) {
      testWidgets('graph renders at ${width}px dark=$dark with large text', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 1300);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        FabricatorOverviewPeriod? selectedPeriod;
        FabricatorOverviewMetric? selectedMetric;
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 1300),
                textScaler: TextScaler.linear(1.6),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: FabricatorBusinessOverviewCard(
                    overview: overview,
                    period: FabricatorOverviewPeriod.week,
                    metric: FabricatorOverviewMetric.bids,
                    onPeriodChanged: (p) => selectedPeriod = p,
                    onMetricChanged: (m) => selectedMetric = m,
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('24'), findsAtLeastNWidgets(1));
        await tester.tap(find.text('Month'));
        await tester.tap(find.text('Jobs'));
        expect(selectedPeriod, FabricatorOverviewPeriod.month);
        expect(selectedMetric, FabricatorOverviewMetric.jobs);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets(
    'signed-out and error states hide private stats and allow recovery',
    (tester) async {
      var taps = 0;
      Future<void> show({bool signedOut = false, bool error = false}) =>
          tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: FabricatorBusinessOverviewCard(
                    overview: overview,
                    period: FabricatorOverviewPeriod.week,
                    metric: FabricatorOverviewMetric.bids,
                    signedOut: signedOut,
                    hasError: error,
                    onSignIn: () => taps++,
                    onRetry: () => taps++,
                    onPeriodChanged: (_) {},
                    onMetricChanged: (_) {},
                  ),
                ),
              ),
            ),
          );
      await show(signedOut: true);
      expect(find.text('24'), findsNothing);
      await tester.tap(find.text('Log in'));
      expect(taps, 1);
      await show(error: true);
      expect(find.text('24'), findsNothing);
      await tester.tap(find.text('Try again'));
      expect(taps, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
