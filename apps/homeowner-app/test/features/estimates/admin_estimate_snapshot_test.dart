import 'package:app/features/estimates/shared/domain/entities/admin_estimate_snapshot.dart';
import 'package:app/features/estimates/shared/presentation/support/saved_estimate_navigation.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/features/estimates/saved_estimates/presentation/pages/admin_estimate_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final payload = <String, dynamic>{
    'source': 'admin_instant_estimate',
    'title': 'Home improvement estimate',
    'totalPkr': 1629750,
    'items': [
      {
        'title': 'The Arch Imperial Gate',
        'width': 123,
        'height': 5,
        'quantity': 1,
        'totalPkr': 1629750,
      },
    ],
  };
  test(
    'admin snapshots have a dedicated authenticated route and retain all line data',
    () {
      expect(
        savedEstimateDetailRoute(payload),
        AppRouter.homeOwnerAdminEstimate,
      );
      expect(
        AppRouter.requiresAuthenticationForEstimateRoute(
          AppRouter.homeOwnerAdminEstimate,
        ),
        isTrue,
      );
      final arguments = savedEstimateOpenArguments(
        payload,
        firestoreDocId: 'owner_admin-estimate-id',
      );
      final snapshot = AdminEstimateSnapshot.fromMap(arguments);
      expect(snapshot.total, 1629750);
      expect(snapshot.items.single.width, 123);
      expect(snapshot.items.single.quantity, 1);
      expect(
        arguments['savedEstimateFirestoreDocId'],
        'owner_admin-estimate-id',
      );
    },
  );
  testWidgets('customer sees the item and saved amount without a calculator', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdminEstimateDetailPage(
          estimate: AdminEstimateSnapshot.fromMap(payload),
        ),
      ),
    );
    expect(find.text('The Arch Imperial Gate'), findsOneWidget);
    expect(find.text('PKR 1,629,750'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
