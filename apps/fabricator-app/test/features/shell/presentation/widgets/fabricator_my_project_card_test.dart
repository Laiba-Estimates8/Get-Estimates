import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_my_project_card.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Widget _buildTestApp() {
  final router = GoRouter(
    initialLocation: AppRouter.fabricatorProjects,
    routes: [
      GoRoute(
        path: AppRouter.fabricatorProjects,
        name: AppRouter.fabricatorProjects,
        builder: (context, state) => ResponsivePage(
          designWidth: 375,
          designHeight: 812,
          builder: (context, data) => Material(
            child: Center(
              child: FabricatorMyProjectCard(
                data: data,
                item: const FabricatorShellProject(
                  projectId: 'project-123',
                  title: 'Main Gate',
                  status: 'accepted',
                  location: 'Lahore',
                  windowsText: '2 panels',
                  budgetText: 'PKR 120,000',
                  estimatesText: '1 estimate',
                  dateText: 'Today',
                  customerBudgetPkr: 120000,
                  source: FabricatorShellProjectSource.submittedBid,
                ),
                statusLabel: 'Active',
                showChat: false,
              ),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRouter.fabricatorViewSubmittedBid,
        name: AppRouter.fabricatorViewSubmittedBid,
        builder: (context, state) {
          final payload = SubmitBidRoutePayload.fromObject(state.extra);
          return Material(child: Text('submitted-bid:${payload.projectId}'));
        },
      ),
    ],
  );

  return ScreenUtilInit(
    designSize: const Size(360, 690),
    minTextAdapt: true,
    splitScreenMode: true,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('view bid navigation uses the shell project id', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('View Bid'));
    await tester.pumpAndSettle();

    expect(find.text('submitted-bid:project-123'), findsOneWidget);
  });
}
