import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/core/di/injector.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_bid_feed_cubit.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_carousel_page_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/warm_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_carousel_page.dart';
import 'package:app/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:app/features/shell/domain/entities/fabricator_business_overview.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_snapshot.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_projects_cubit.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_shell_cubit.dart';
import 'package:app/features/shell/presentation/pages/fabricator_interface_page.dart';
import 'package:app/features/stories/presentation/cubit/fabricator_active_story_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _Shell extends MockCubit<FabricatorShellState>
    implements FabricatorShellCubit {}

class _Projects extends MockCubit<FabricatorProjectsState>
    implements FabricatorProjectsCubit {}

class _Feed extends MockCubit<FabricatorBidFeedState>
    implements FabricatorBidFeedCubit {}

class _Notifications extends MockCubit<NotificationsState>
    implements NotificationsCubit {}

class _Stories extends MockCubit<FabricatorActiveStoryState>
    implements FabricatorActiveStoryCubit {}

class _Carousel extends Mock implements LoadInspirationCarouselPageUseCase {}

class _Warm extends Mock implements WarmInspirationGalleryUseCase {}

void main() {
  setUp(() async {
    await getIt.reset();
  });
  tearDown(() async {
    await getIt.reset();
  });
  for (final dark in [false, true]) {
    testWidgets('complete homepage renders and opens leads, dark=$dark', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        final loader = FontLoader('AloeveraSans')
          ..addFont(rootBundle.load('assets/fonts/AloeveraSans-Regular.ttf'));
        await loader.load();
      });
      final shell = _Shell();
      final projects = _Projects();
      final feed = _Feed();
      final notifications = _Notifications();
      final stories = _Stories();
      final carousel = _Carousel();
      final warm = _Warm();
      when(() => shell.state).thenReturn(
        const FabricatorShellState(
          loading: false,
          snapshot: FabricatorShellSnapshot(
            availability: FabricatorShellAvailability.available,
            currentUserId: 'test-user',
            displayName: 'Ahmed',
            profileImageUrl: '',
          ),
        ),
      );
      when(() => shell.start()).thenAnswer((_) async {});
      when(() => projects.start()).thenAnswer((_) async {});
      when(() => notifications.start()).thenAnswer((_) async {});
      when(() => stories.start()).thenAnswer((_) async {});
      when(() => projects.state).thenReturn(
        const FabricatorProjectsState(
          loading: false,
          filter: FabricatorProjectFilter.pending,
          overview: FabricatorBusinessOverview(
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
          ),
          snapshot: FabricatorShellProjectsSnapshot(
            currentUserId: 'test-user',
            projects: [
              FabricatorShellProject(
                projectId: 'test-project',
                title: 'Staircase railing',
                status: 'accepted',
                location: 'Model Town, Lahore',
                windowsText: '',
                budgetText: '',
                estimatesText: '',
                dateText: '',
                customerBudgetPkr: 0,
                source: FabricatorShellProjectSource.submittedBid,
              ),
            ],
          ),
        ),
      );
      when(() => feed.state).thenReturn(
        const FabricatorBidFeedState(
          loading: false,
          listings: [
            FabricatorBidProjectListing(
              bidProjectId: 'request-1',
              vendorId: '',
              title: 'Aluminium windows',
              customerName: 'Ali residence',
              daysLeftText: '',
              windowsText: '12 windows',
              sizeText: '',
              tags: [],
              budgetText: '',
              customerBudgetPkr: 0,
              postedAgoText: '2 hours ago',
            ),
          ],
        ),
      );
      when(() => notifications.state)
          .thenReturn(const NotificationsState.initial());
      when(() => stories.state).thenReturn(const FabricatorActiveStoryState());
      when(() => carousel.call()).thenAnswer(
        (_) async => const Success(
          InspirationCarouselPage(
            items: [],
            totalCount: 0,
            nextCursor: '',
            hasMore: false,
          ),
        ),
      );
      when(() => carousel.watchWithdrawals())
          .thenAnswer((_) => const Stream.empty());
      when(() => warm()).thenAnswer((_) async {});
      getIt.registerFactory<FabricatorShellCubit>(() => shell);
      getIt.registerFactory<FabricatorProjectsCubit>(() => projects);
      getIt.registerFactory<FabricatorBidFeedCubit>(() => feed);
      getIt.registerFactory<NotificationsCubit>(() => notifications);
      getIt.registerFactory<FabricatorActiveStoryCubit>(() => stories);
      getIt.registerSingleton<LoadInspirationCarouselPageUseCase>(carousel);
      getIt.registerSingleton<WarmInspirationGalleryUseCase>(warm);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const FabricatorInterfacePage(),
          ),
          GoRoute(
            path: '/submit',
            name: AppRouter.fabricatorSubmitBid,
            builder: (_, _) =>
                const Scaffold(body: Text('Enquiry destination')),
          ),
          GoRoute(
            path: '/leads',
            name: AppRouter.fabricatorProjectBids,
            builder: (_, _) => const Scaffold(body: Text('Lead destination')),
          ),
        ],
      );
      addTearDown(router.dispose);
      final boundary = GlobalKey();
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => RepaintBoundary(
            key: boundary,
            child: MaterialApp.router(
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Business overview'), findsOneWidget);
      expect(find.text('Current jobs'), findsOneWidget);
      if (const bool.fromEnvironment('CAPTURE_HOMEPAGE')) {
        await tester.runAsync(() async {
          final image =
              await (boundary.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory('build/homepage-preview').create(recursive: true);
          await File(
            'build/homepage-preview/fabricator-home-${dark ? "dark" : "light"}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      expect(find.text('Bids submitted'), findsOneWidget);
      final search = find.byType(TextField);
      final headerRect = tester.getRect(search);
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -400),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getRect(search), headerRect);
      expect(search.hitTestable(), findsOneWidget);
      await tester.ensureVisible(find.text('Aluminium windows'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Aluminium windows'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Enquiry destination'), findsOneWidget);
      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.ensureVisible(find.text('Find leads'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Find leads'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Lead destination'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
