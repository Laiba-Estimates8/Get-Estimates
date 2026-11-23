import 'package:app/features/shell/presentation/widgets/fabricator_glass_panel.dart';
import 'package:go_router/go_router.dart';

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:app/core/di/injector.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_intent.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_auth_gate.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_carousel_page_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_route_args_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/warm_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_filters.dart';
import 'package:app/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:app/features/profile/presentation/widgets/fabricator_profile_photo_widgets.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_projects_cubit.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_shell_cubit.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_business_overview_card.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_home_sections.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_bid_feed_cubit.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_status_swipe_detector.dart';
import 'package:app/features/stories/presentation/cubit/fabricator_active_story_cubit.dart';
import 'package:app/features/stories/presentation/pages/fabricator_story_camera_page.dart';
import 'package:app/features/stories/presentation/widgets/fabricator_active_story_avatar_ring.dart';
import 'package:app/shared/widgets/app_coming_soon_sheet.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FabricatorInterfacePage extends StatefulWidget {
  const FabricatorInterfacePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<FabricatorInterfacePage> createState() =>
      _FabricatorInterfacePageState();
}

String _logDashboardAction(
  String action, {
  String? routeName,
  String? outcome,
}) {
  final traceId = FabricatorLogger.traceId('shell-home');
  FabricatorLogger.activateTrace(traceId);
  FabricatorLogger.uiAction(action, <String, Object?>{
    'traceId': traceId,
    'feature': 'shell_home',
    'routeName': routeName,
    'outcome': outcome,
  });
  return traceId;
}

class _FabricatorInterfacePageState extends State<FabricatorInterfacePage> {
  bool _statusCaptureOpening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 800), () async {
          if (!mounted) return;
          await getIt<WarmInspirationGalleryUseCase>()();
        }),
      );
    });
  }

  Future<void> _openStatusCamera(BuildContext context) async {
    if (_statusCaptureOpening) return;
    _statusCaptureOpening = true;
    try {
      final authResult = await FabricatorAuthGate.requireAuth(
        context,
        title: 'Log in to share a status',
        message:
            'Enter your phone number to capture and share a 24-hour status.',
        resumeInline: true,
        allowVerificationRequired: true,
        allowApprovalPending: true,
        allowApprovalRejected: true,
      );
      if (!context.mounted ||
          authResult != FabricatorAuthRequirementResult.granted) {
        return;
      }
      await FabricatorStoryCameraPage.show(context);
    } finally {
      _statusCaptureOpening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<FabricatorShellCubit>()..start()),
        BlocProvider(create: (_) => getIt<FabricatorProjectsCubit>()..start()),
        BlocProvider(create: (_) => getIt<NotificationsCubit>()..start()),
        BlocProvider(create: (_) => getIt<FabricatorBidFeedCubit>()..start()),
        BlocProvider(
          create: (_) => getIt<FabricatorActiveStoryCubit>()..start(),
        ),
      ],
      child: ResponsivePage(
        designWidth: FabricatorInterfacePage._designWidth,
        designHeight: FabricatorInterfacePage._designHeight,
        backgroundColor: AppColors.pageBackgroundAlt(context),
        statusBarForegroundColor: AppColors.textFor(context),
        builder: (context, data) {
          final shellState = context.select(
            (FabricatorShellCubit cubit) => cubit.state,
          );
          final notificationsState = context.select(
            (NotificationsCubit cubit) => cubit.state,
          );
          final isTablet = data.width >= 700;
          final contentHorizontalPadding = isTablet
              ? (data.width * 0.06).clamp(24.0, 64.0).toDouble()
              : data.sx(20).clamp(16.0, 24.0).toDouble();

          return FabricatorStatusSwipeDetector(
            activationTop: _resolveHeroTopSafeInset(context),
            activationBottom: _resolveHeroTopSafeInset(context) + 96,
            onSwipeRight: () => unawaited(_openStatusCamera(context)),
            child: Stack(
              children: [
                const Positioned.fill(child: FabricatorGlassBackdrop()),
                _FabricatorDashboardScroll(
                  data: data,
                  isTablet: isTablet,
                  contentHorizontalPadding: contentHorizontalPadding,
                  profileDisplayName: shellState.snapshot.displayName,
                  profileImageUrl: shellState.snapshot.profileImageUrl,
                  hasUnreadNotifications: notificationsState.snapshot.hasUnread,
                ),
                if (shellState.snapshot.currentUserId.isNotEmpty)
                  Positioned(
                    right: data.sx(20).clamp(16.0, 28.0),
                    bottom:
                        data.fabricatorNavOverlayHeight(context) + data.sy(10),
                    child: FloatingActionButton.small(
                      heroTag: 'fabricator-status-camera',
                      tooltip: 'Share status',
                      onPressed: () => unawaited(_openStatusCamera(context)),
                      backgroundColor: AppColors.primaryGrStart,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      child: const Icon(Icons.camera_alt_rounded, size: 20),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: FabricatorBottomNav(
                    data: data,
                    activeTab: FabricatorNavTab.home,
                    glass: true,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

double _fabricatorGallerySectionHeight(ResponsivePageData data, bool isTablet) {
  final carouselH = isTablet
      ? (data.width * 0.36).clamp(300.0, 440.0)
      : (data.width * 0.62).clamp(232.0, 300.0);
  final gapBelowCarousel = data.sy(12);
  final buttonH = data.sy(40).clamp(36.0, 44.0);
  return carouselH + gapBelowCarousel + buttonH + 10.0;
}

String _initialsForProfileName(String name) {
  var initials = '';
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isNotEmpty && parts.first.isNotEmpty) {
    initials += parts.first[0].toUpperCase();
  }
  if (parts.length > 1 && parts.last.isNotEmpty) {
    initials += parts.last[0].toUpperCase();
  }
  return initials.isEmpty ? 'U' : initials;
}

double _resolveHeroTopSafeInset(BuildContext context) {
  final mq = MediaQuery.of(context);
  return max(mq.viewPadding.top, mq.padding.top);
}

Color _applyScrollAlpha(Color color, double alpha) {
  final normalized = alpha.clamp(0.0, 1.0);
  return color.withValues(alpha: color.a * normalized);
}

class _FabricatorDashboardScroll extends StatefulWidget {
  const _FabricatorDashboardScroll({
    required this.data,
    required this.isTablet,
    required this.contentHorizontalPadding,
    required this.profileDisplayName,
    required this.profileImageUrl,
    required this.hasUnreadNotifications,
  });

  final ResponsivePageData data;
  final bool isTablet;
  final double contentHorizontalPadding;
  final String profileDisplayName;
  final String profileImageUrl;
  final bool hasUnreadNotifications;

  @override
  State<_FabricatorDashboardScroll> createState() =>
      _FabricatorDashboardScrollState();
}

class _FabricatorDashboardScrollState extends State<_FabricatorDashboardScroll>
    with SingleTickerProviderStateMixin {
  bool _heavyBodyMounted = false;
  Animation<double>? _entryRouteAnimation;
  AnimationStatusListener? _entryRouteStatusListener;

  static const _heavyFadeDuration = Duration(milliseconds: 220);
  late final AnimationController _heavyFadeController;
  late final CurvedAnimation _heavyFadeAnimation;

  late final ScrollController _mainScrollController;
  late final ValueNotifier<bool> _homeListIsScrolling;
  bool _scrollIsBusyListenerAttached = false;

  @override
  void initState() {
    super.initState();
    _mainScrollController = ScrollController();
    _homeListIsScrolling = ValueNotifier<bool>(false);
    _mainScrollController.addListener(_tryAttachScrollBusyListener);
    _heavyFadeController = AnimationController(
      vsync: this,
      duration: _heavyFadeDuration,
    );
    _heavyFadeAnimation = CurvedAnimation(
      parent: _heavyFadeController,
      curve: Curves.easeOut,
    );
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _mountHeavyBodyAfterEntryTransition(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryAttachScrollBusyListener();
    });
  }

  void _tryAttachScrollBusyListener() {
    if (!mounted || _scrollIsBusyListenerAttached) return;
    if (!_mainScrollController.hasClients) return;
    _scrollIsBusyListenerAttached = true;
    _mainScrollController.position.isScrollingNotifier.addListener(
      _onHomeScrollActivity,
    );
    _onHomeScrollActivity();
  }

  void _onHomeScrollActivity() {
    if (!mounted || !_mainScrollController.hasClients) return;
    final v = _mainScrollController.position.isScrollingNotifier.value;
    if (_homeListIsScrolling.value != v) {
      _homeListIsScrolling.value = v;
    }
  }

  void _setHeavyBodyMounted() {
    if (!mounted || _heavyBodyMounted) return;
    setState(() => _heavyBodyMounted = true);
    _heavyFadeController.forward(from: 0);
  }

  void _mountHeavyBodyAfterEntryTransition() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    final anim = route?.animation;
    if (anim == null || anim.status == AnimationStatus.completed) {
      _setHeavyBodyMounted();
      return;
    }
    _entryRouteAnimation = anim;
    _entryRouteStatusListener = (AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        if (_entryRouteAnimation != null && _entryRouteStatusListener != null) {
          _entryRouteAnimation!.removeStatusListener(
            _entryRouteStatusListener!,
          );
        }
        _entryRouteAnimation = null;
        _entryRouteStatusListener = null;
        _setHeavyBodyMounted();
      }
    };
    anim.addStatusListener(_entryRouteStatusListener!);
  }

  @override
  void dispose() {
    if (_entryRouteAnimation != null && _entryRouteStatusListener != null) {
      _entryRouteAnimation!.removeStatusListener(_entryRouteStatusListener!);
    }
    if (_scrollIsBusyListenerAttached && _mainScrollController.hasClients) {
      _mainScrollController.position.isScrollingNotifier.removeListener(
        _onHomeScrollActivity,
      );
    }
    _mainScrollController.removeListener(_tryAttachScrollBusyListener);
    _mainScrollController.dispose();
    _homeListIsScrolling.dispose();
    _heavyFadeController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    await FabricatorAuthGate.requireAuth(
      context,
      title: 'Log in to see your business stats',
      message: 'Enter your phone number to view your bids and jobs.',
      resumeInline: true,
      allowVerificationRequired: true,
      allowApprovalPending: true,
      allowApprovalRejected: true,
    );
  }

  Future<void> _openProfile() async {
    _logDashboardAction(
      'shell_home_profile_tap',
      routeName: AppRouter.fabricatorMyProfile,
    );
    final result = await FabricatorAuthGate.requireAuth(
      context,
      intent: const FabricatorAuthIntent(
        routeName: AppRouter.fabricatorMyProfile,
      ),
      title: 'Log in to view profile',
      message: 'Enter your phone number to open your fabricator profile.',
      allowVerificationRequired: true,
      allowApprovalPending: true,
      allowApprovalRejected: true,
    );
    if (!mounted || result != FabricatorAuthRequirementResult.granted) return;
    context.pushNamed(AppRouter.fabricatorMyProfile);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final hPad = widget.contentHorizontalPadding;
    final safeTop = _resolveHeroTopSafeInset(context);
    return CustomScrollView(
      controller: _mainScrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _FixedHomeHeaderDelegate(
            height: safeTop + 80,
            child: ColoredBox(
              color: AppColors.pageBackgroundAlt(context),
              child: Padding(
                padding: EdgeInsets.fromLTRB(hPad, safeTop + 12, hPad, 12),
                child: _RestoredHomeHeader(
                  data: data,
                  profileDisplayName: widget.profileDisplayName,
                  profileImageUrl: widget.profileImageUrl,
                  hasUnreadNotifications: widget.hasUnreadNotifications,
                  onOpenProfile: () => unawaited(_openProfile()),
                ),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.profileDisplayName == 'User'
                      ? 'Welcome to Get Estimates'
                      : 'Hello, ${widget.profileDisplayName}',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.mutedFor(context),
                  ),
                ),
                const SizedBox(height: 12),
                BlocBuilder<FabricatorProjectsCubit, FabricatorProjectsState>(
                  builder: (context, state) {
                    final shell = context.watch<FabricatorShellCubit>().state;
                    return FabricatorBusinessOverviewCard(
                      overview: state.overview,
                      period: state.period,
                      metric: state.metric,
                      loading: state.loading || shell.loading,
                      signedOut:
                          !shell.loading &&
                          shell.snapshot.currentUserId.isEmpty &&
                          shell.error == null,
                      hasError: state.error != null || shell.error != null,
                      onRetry: () {
                        unawaited(
                          context.read<FabricatorProjectsCubit>().start(),
                        );
                        unawaited(context.read<FabricatorShellCubit>().start());
                      },
                      onSignIn: () => unawaited(_signIn()),
                      onPeriodChanged: (period) => context
                          .read<FabricatorProjectsCubit>()
                          .selectOverview(period: period),
                      onMetricChanged: (metric) => context
                          .read<FabricatorProjectsCubit>()
                          .selectOverview(metric: metric),
                    );
                  },
                ),
                const SizedBox(height: 10),
                FabricatorHomeActions(
                  onFindLeads: () {
                    final trace = _logDashboardAction(
                      'shell_home_quick_bids_tap',
                      routeName: AppRouter.fabricatorProjectBids,
                    );
                    context.pushNamed(
                      AppRouter.fabricatorProjectBids,
                      extra: <String, dynamic>{'traceId': trace},
                    );
                  },
                  onCalculate: () {
                    _logDashboardAction(
                      'shell_home_quick_calculate_tap',
                      outcome: 'coming_soon',
                    );
                    showComingSoonSheet(
                      context,
                      title: 'Coming soon',
                      message: "Let's Calculate will be available soon.",
                    );
                  },
                  onGallery: () =>
                      context.pushNamed(AppRouter.fabricatorInspirationGallery),
                ),
                const SizedBox(height: 8),
                const FabricatorHomeProjects(),
                const SizedBox(height: 16),
                const FabricatorHomeEnquiries(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          sliver: SliverToBoxAdapter(
            child: _heavyBodyMounted
                ? FadeTransition(
                    opacity: _heavyFadeAnimation,
                    child: _InspirationGalleryCard(
                      data: data,
                      isTablet: widget.isTablet,
                      homeListIsScrolling: _homeListIsScrolling,
                    ),
                  )
                : SizedBox(
                    height: _fabricatorGallerySectionHeight(
                      data,
                      widget.isTablet,
                    ),
                  ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: data.fabricatorBottomNavOuterHeight + 80),
        ),
      ],
    );
  }
}

class _ProfileInitialChip extends StatelessWidget {
  const _ProfileInitialChip({
    required this.data,
    required this.displayName,
    required this.profileImageUrl,
    required this.onOpenProfile,
    required this.alpha,
  });

  final ResponsivePageData data;
  final String displayName;
  final String profileImageUrl;
  final VoidCallback onOpenProfile;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    final chipColor = _applyScrollAlpha(AppColors.primaryGrStart, alpha);
    final textColor = _applyScrollAlpha(Colors.white, alpha);
    final chipSide = data.sr(40).clamp(36.0, 44.0);
    final initials = _initialsForProfileName(displayName);
    final hasActiveStory = context.select(
      (FabricatorActiveStoryCubit cubit) => cubit.state.hasActiveStory,
    );
    return RepaintBoundary(
      child: InkWell(
        borderRadius: BorderRadius.circular(chipSide / 2),
        onTap: onOpenProfile,
        child: FabricatorActiveStoryAvatarRing(
          active: hasActiveStory,
          size: chipSide,
          ringWidth: 2.5,
          avatarBuilder: (avatarSize) => FabricatorProfileAvatarImage(
            initials: initials,
            imageUrl: profileImageUrl,
            size: avatarSize,
            backgroundColor: chipColor,
            textColor: textColor,
            placeholderIconColor: textColor,
          ),
        ),
      ),
    );
  }
}

class _InspirationGalleryCard extends StatefulWidget {
  const _InspirationGalleryCard({
    required this.data,
    required this.isTablet,
    required this.homeListIsScrolling,
  });

  final ResponsivePageData data;
  final bool isTablet;
  final ValueListenable<bool> homeListIsScrolling;

  @override
  State<_InspirationGalleryCard> createState() =>
      _InspirationGalleryCardState();
}

class _InspirationGalleryCardState extends State<_InspirationGalleryCard>
    with WidgetsBindingObserver {
  static const int _carouselPrefetchCount = 2;

  late PageController _pageController;
  Timer? _timer;
  int _currentIndex = 0;
  List<InspirationGalleryItem> _slides = const [];
  bool _loadedFromGallery = false;
  bool _galleryLoading = true;
  bool _carouselBatchLoading = false;
  bool _carouselHasMore = false;
  String _carouselCursor = '';
  int _carouselTotalCount = 0;
  String _lastCarouselWarmupSignature = '';
  StreamSubscription<void>? _withdrawals;

  void _warmUpcomingCarouselImages({int? fromIndex}) {
    if (!mounted || _slides.isEmpty) return;
    final startIndex = ((fromIndex ?? _currentIndex) + 1).clamp(
      0,
      _slides.length,
    );
    final urls = _slides
        .skip(startIndex)
        .map((item) => item.imageUrl)
        .where((url) => url.trim().isNotEmpty)
        .take(_carouselPrefetchCount)
        .toList(growable: false);
    if (urls.isEmpty) return;
    final signature = '$startIndex|${urls.join('|')}';
    if (signature == _lastCarouselWarmupSignature) return;
    _lastCarouselWarmupSignature = signature;
    unawaited(
      FirestoreImagePrecache.warmUris(
        context,
        urls,
        limit: _carouselPrefetchCount,
        logicalTileSize: 220,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.homeListIsScrolling.addListener(_onHomeListScrollActivity);
    _pageController = PageController(
      initialPage: _currentIndex,
      viewportFraction: 1.0,
    );
    _configureAutoSlide();
    _loadRandomGallerySlides();
    _withdrawals = getIt<LoadInspirationCarouselPageUseCase>()
        .watchWithdrawals()
        .listen((_) => unawaited(_loadRandomGallerySlides()));
  }

  @override
  void didUpdateWidget(covariant _InspirationGalleryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.homeListIsScrolling != widget.homeListIsScrolling) {
      oldWidget.homeListIsScrolling.removeListener(_onHomeListScrollActivity);
      widget.homeListIsScrolling.addListener(_onHomeListScrollActivity);
    }
    if (oldWidget.isTablet != widget.isTablet) {
      _pageController.dispose();
      _pageController = PageController(
        initialPage: _currentIndex,
        viewportFraction: 1.0,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _configureAutoSlide();
  }

  void _onHomeListScrollActivity() {
    _configureAutoSlide();
  }

  void _configureAutoSlide() {
    _timer?.cancel();
    if (_slides.isEmpty) return;
    if (widget.homeListIsScrolling.value) return;
    final life = WidgetsBinding.instance.lifecycleState;
    if (life == AppLifecycleState.paused ||
        life == AppLifecycleState.inactive ||
        life == AppLifecycleState.hidden ||
        life == AppLifecycleState.detached) {
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = _currentIndex + 1;
      if (nextPage >= _slides.length) {
        unawaited(_loadNextCarouselBatch());
        return;
      }
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeInOutQuart,
      );
    });
  }

  Future<void> _loadRandomGallerySlides() async {
    try {
      final result = await getIt<LoadInspirationCarouselPageUseCase>().call();
      final page = result.when(success: (page) => page, failure: (_) => null);
      final items =
          page?.items
              .where((item) => item.imageUrl.trim().isNotEmpty)
              .toList(growable: false) ??
          <InspirationGalleryItem>[];

      if (!mounted) return;
      if (items.isEmpty) {
        setState(() {
          _slides = const [];
          _loadedFromGallery = false;
          _galleryLoading = false;
        });
        return;
      }

      setState(() {
        _slides = items;
        _loadedFromGallery = true;
        _currentIndex = 0;
        _galleryLoading = false;
        _carouselCursor = page?.nextCursor ?? '';
        _carouselHasMore = page?.hasMore ?? false;
        _carouselTotalCount = page?.totalCount ?? items.length;
      });
      _configureAutoSlide();
      _warmUpcomingCarouselImages(fromIndex: 0);
    } catch (e, st) {
      FabricatorLogger.error(
        'shell_home_carousel_load_failed',
        <String, Object?>{
          'feature': 'shell',
          'route': '/role/fabricator',
          'traceId': FabricatorLogger.activeTraceId,
          'owner': '_FadingGalleryCarouselState',
          'errorType': e.runtimeType.toString(),
        },
        error: e,
        stackTrace: st,
      );
      if (!mounted) return;
      setState(() {
        _slides = const [];
        _loadedFromGallery = false;
        _galleryLoading = false;
      });
    }
  }

  Future<void> _loadNextCarouselBatch() async {
    if (_carouselBatchLoading || !_carouselHasMore) return;
    setState(() => _carouselBatchLoading = true);
    final result = await getIt<LoadInspirationCarouselPageUseCase>().call(
      cursor: _carouselCursor,
    );
    if (!mounted) return;
    result.when(
      success: (page) {
        final ids = _slides.map((item) => item.id).toSet();
        final additions = page.items
            .where((item) => ids.add(item.id))
            .toList(growable: false);
        setState(() {
          _slides = [..._slides, ...additions];
          _carouselCursor = page.nextCursor;
          _carouselHasMore = page.hasMore;
          _carouselTotalCount = page.totalCount;
          _carouselBatchLoading = false;
        });
        _warmUpcomingCarouselImages();
      },
      failure: (_) => setState(() => _carouselBatchLoading = false),
    );
    _configureAutoSlide();
  }

  @override
  void dispose() {
    widget.homeListIsScrolling.removeListener(_onHomeListScrollActivity);
    _withdrawals?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final isTablet = widget.isTablet;
    final carouselH = isTablet
        ? (data.width * 0.36).clamp(300.0, 440.0)
        : (data.width * 0.62).clamp(232.0, 300.0);
    final gapBelowCarousel = data.sy(12);
    final buttonH = data.sy(40).clamp(36.0, 44.0);
    final totalH = carouselH + gapBelowCarousel + buttonH + 10.0;
    final cardWidth = data.width.clamp(1.0, double.infinity);
    return SizedBox(
      height: totalH,
      child: Column(
        children: [
          SizedBox(
            height: carouselH,
            child: _galleryLoading || _slides.isEmpty
                ? _buildCarouselLoadingPreview(data, carouselH)
                : ClipRRect(
                    borderRadius: BorderRadius.circular(data.sr(20)),
                    child: Stack(
                      children: [
                        PageView.builder(
                          controller: _pageController,
                          physics: const ClampingScrollPhysics(),
                          itemCount: _carouselTotalCount,
                          onPageChanged: (index) {
                            setState(() => _currentIndex = index);
                            if (index >= _slides.length - 3) {
                              unawaited(_loadNextCarouselBatch());
                            }
                            _warmUpcomingCarouselImages(fromIndex: index);
                            _configureAutoSlide();
                          },
                          itemBuilder: (context, index) {
                            if (index >= _slides.length) {
                              return _buildCarouselLoadingPreview(
                                data,
                                carouselH,
                              );
                            }
                            final item = _slides[index];
                            void openItem() {
                              context.pushNamed(
                                AppRouter.fabricatorInspirationProductDetails,
                                extra:
                                    getIt<
                                      BuildInspirationProductDetailsRouteArgsUseCase
                                    >()(
                                      item: item,
                                      routePayload:
                                          const InspirationGalleryRoutePayload(),
                                      routeContext:
                                          const InspirationGalleryRouteContext(),
                                    ),
                              );
                            }

                            return GestureDetector(
                              onTap: openItem,
                              onDoubleTap: openItem,
                              child: _CarouselCardItem(
                                data: data,
                                imageAsset: item.imageUrl,
                                isNetwork: _loadedFromGallery,
                                cardWidth: cardWidth,
                                cardHeight: carouselH,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
          ),
          SizedBox(height: gapBelowCarousel),
          InkWell(
            onTap: () {
              _logDashboardAction(
                'shell_home_gallery_open',
                routeName: AppRouter.fabricatorInspirationGallery,
              );
              context.pushNamed(AppRouter.fabricatorInspirationGallery);
            },
            borderRadius: BorderRadius.circular(data.sr(10)),
            child: Container(
              height: buttonH,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                borderRadius: BorderRadius.circular(data.sr(10)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryGrStart.withValues(alpha: 0.28),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    color: Colors.white,
                    size: data.sr(20).clamp(18.0, 22.0),
                  ),
                  SizedBox(width: data.sx(10)),
                  Text(
                    'Inspiration Gallery',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(16).clamp(14.0, 16.0),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildCarouselLoadingPreview(ResponsivePageData data, double height) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F3),
        borderRadius: BorderRadius.circular(data.sr(20)),
        border: Border.all(
          color: const Color(0x1A0F172A),
          width: (1.0 / dpr).clamp(0.5, 1.0),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: SizedBox(
          width: data.sr(34).clamp(28.0, 38.0),
          height: data.sr(34).clamp(28.0, 38.0),
          child: const CircularProgressIndicator(
            strokeWidth: 3,
            color: AppColors.primaryGrStart,
          ),
        ),
      ),
    );
  }
}

class _CarouselCardItem extends StatelessWidget {
  const _CarouselCardItem({
    required this.data,
    required this.imageAsset,
    required this.isNetwork,
    required this.cardWidth,
    required this.cardHeight,
  });

  final ResponsivePageData data;
  final String imageAsset;
  final bool isNetwork;
  final double cardWidth;
  final double cardHeight;

  static const _loadPlaceholder = ColoredBox(color: Color(0xFFF2F4F3));

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final wPx = (cardWidth * dpr).round().clamp(400, 2048);
    final hPx = (cardHeight * dpr).round().clamp(300, 2048);

    return Container(
      margin: EdgeInsets.zero,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(data.sr(20)),
        border: Border.all(
          color: const Color(0x1A0F172A),
          width: (1.0 / dpr).clamp(0.5, 1.0),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Container(
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(data.sr(20)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (isNetwork)
              Positioned.fill(
                child: FittedBox(
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: cardWidth,
                    height: cardHeight,
                    child: FirestoreImage(
                      uri: imageAsset,
                      fit: BoxFit.cover,
                      width: cardWidth,
                      height: cardHeight,
                      memCacheWidth: wPx,
                      memCacheHeight: hPx,
                      fadeInDuration: Duration.zero,
                      progressPlaceholder: _loadPlaceholder,
                      placeholder: _loadPlaceholder,
                    ),
                  ),
                ),
              )
            else
              Positioned.fill(
                child: FittedBox(
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: cardWidth,
                    height: cardHeight,
                    child: Image.asset(
                      imageAsset,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.low,
                      isAntiAlias: false,
                      cacheWidth: wPx,
                      cacheHeight: hPx,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FixedHomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _FixedHomeHeaderDelegate({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => SizedBox.expand(child: child);

  @override
  bool shouldRebuild(covariant _FixedHomeHeaderDelegate oldDelegate) =>
      height != oldDelegate.height || child != oldDelegate.child;
}

class _RestoredHomeHeader extends StatefulWidget {
  const _RestoredHomeHeader({
    required this.data,
    required this.onOpenProfile,
    required this.profileDisplayName,
    required this.profileImageUrl,
    required this.hasUnreadNotifications,
  });

  final ResponsivePageData data;
  final VoidCallback onOpenProfile;
  final String profileDisplayName;
  final String profileImageUrl;
  final bool hasUnreadNotifications;

  @override
  State<_RestoredHomeHeader> createState() => _RestoredHomeHeaderState();
}

class _RestoredHomeHeaderState extends State<_RestoredHomeHeader> {
  bool _searchFocused = false;
  static const _expandAnimDuration = Duration(milliseconds: 260);

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final gap = data.sx(8).clamp(6.0, 12.0);
    final expanded = _searchFocused;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: expanded ? 0.0 : 1.0),
          duration: _expandAnimDuration,
          curve: Curves.easeOutCubic,
          builder: (context, widthFactor, child) {
            return ClipRect(
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: widthFactor,
                child: child,
              ),
            );
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProfileInitialChip(
                data: data,
                displayName: widget.profileDisplayName,
                profileImageUrl: widget.profileImageUrl,
                alpha: 1.0,
                onOpenProfile: widget.onOpenProfile,
              ),
              SizedBox(width: gap),
            ],
          ),
        ),
        Expanded(
          child: _HeroHeaderSearchStrip(
            data: data,
            alpha: 1.0,
            onSearchFocusChanged: (hasFocus) {
              if (_searchFocused == hasFocus) return;
              setState(() => _searchFocused = hasFocus);
            },
          ),
        ),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: expanded ? 0.0 : 1.0),
          duration: _expandAnimDuration,
          curve: Curves.easeOutCubic,
          builder: (context, widthFactor, child) {
            return ClipRect(
              child: Align(
                alignment: Alignment.centerRight,
                widthFactor: widthFactor,
                child: child,
              ),
            );
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: gap),
              _HeaderIcons(
                data: data,
                hasUnreadNotifications: widget.hasUnreadNotifications,
                alpha: 1.0,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroHeaderSearchStrip extends StatefulWidget {
  const _HeroHeaderSearchStrip({
    required this.data,
    required this.alpha,
    this.onSearchFocusChanged,
  });

  final ResponsivePageData data;
  final double alpha;
  final ValueChanged<bool>? onSearchFocusChanged;

  @override
  State<_HeroHeaderSearchStrip> createState() => _HeroHeaderSearchStripState();
}

class _HeroHeaderSearchStripState extends State<_HeroHeaderSearchStrip> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  void _submitSearch() {
    final q = _controller.text.trim();
    _logDashboardAction(
      'shell_home_search_submit',
      routeName: AppRouter.fabricatorInspirationGallery,
      outcome: q.isEmpty ? 'emptyQuery' : 'query',
    );
    _focusNode.unfocus();
    if (!mounted) return;
    context.pushNamed(
      AppRouter.fabricatorInspirationGallery,
      extra: q.isEmpty ? null : InspirationGalleryRoutePayload(searchQuery: q),
    );
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onFocusChanged() {
    widget.onSearchFocusChanged?.call(_focusNode.hasFocus);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final alpha = widget.alpha;
    final isDark = AppColors.isDark(context);
    final h = data.sr(38).clamp(34.0, 42.0);
    final r = data.sr(19).clamp(14.0, 22.0);
    final hPad = data.sx(10).clamp(8.0, 14.0);
    final iconSz = data.sr(20).clamp(18.0, 22.0);
    final fillColor = _applyScrollAlpha(
      isDark
          ? const Color(0xFF353633).withValues(alpha: 0.96)
          : const Color.fromRGBO(255, 255, 255, 0.94),
      alpha,
    );
    final strokeColor = _applyScrollAlpha(
      (isDark
          ? const Color(0xFF5B5C57).withValues(alpha: 0.72)
          : Colors.white.withValues(alpha: 0.65)),
      alpha,
    );
    final iconColor = _applyScrollAlpha(
      isDark ? AppColors.darkMutedText : const Color(0xFF5C5C5C),
      alpha,
    );
    final textColor = _applyScrollAlpha(
      isDark ? AppColors.darkText : const Color(0xFF2E2D2D),
      alpha,
    );
    final hintColor = _applyScrollAlpha(
      isDark ? AppColors.darkMutedText : const Color(0xFF7A7A7A),
      alpha,
    );

    return TapRegion(
      onTapOutside: (_) => _focusNode.unfocus(),
      child: Material(
        color: fillColor,
        elevation: 4,
        shadowColor: _applyScrollAlpha(
          const Color.fromRGBO(0, 0, 0, 0.35),
          alpha,
        ),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r),
          side: BorderSide(color: strokeColor, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          child: SizedBox(
            height: h,
            child: Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _submitSearch,
                  child: Icon(
                    Icons.search_rounded,
                    size: iconSz,
                    color: iconColor,
                  ),
                ),
                SizedBox(width: data.sx(6).clamp(4.0, 10.0)),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _submitSearch(),
                    style: TextStyle(
                      color: textColor,
                      fontSize: data.sp(13).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      filled: false,
                      fillColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      hintText: 'Search',
                      hintStyle: TextStyle(
                        color: hintColor,
                        fontSize: data.sp(13).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                if (_controller.text.isNotEmpty)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _controller.clear,
                    child: Icon(
                      Icons.close_rounded,
                      size: data.sr(18).clamp(16.0, 20.0),
                      color: iconColor,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderIcons extends StatelessWidget {
  const _HeaderIcons({
    required this.data,
    required this.hasUnreadNotifications,
    required this.alpha,
  });

  final ResponsivePageData data;
  final bool hasUnreadNotifications;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final actionFill = _applyScrollAlpha(
      (isDark ? AppColors.darkSurfaceElevated : Colors.white).withValues(
        alpha: .72,
      ),
      alpha,
    );
    final actionIcon = _applyScrollAlpha(
      isDark ? AppColors.darkText : const Color(0xFF2E2D2D),
      alpha,
    );
    final actionBorder = _applyScrollAlpha(
      isDark ? AppColors.darkBorder : Colors.white.withValues(alpha: 0.7),
      alpha,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () {
            final traceId = _logDashboardAction(
              'shell_home_messages_tap',
              routeName: AppRouter.fabricatorMessages,
            );
            context.pushNamed(
              AppRouter.fabricatorMessages,
              extra: FabricatorOriginRoutePayload(
                popRoute: AppRouter.fabricatorInterface,
                traceId: traceId,
              ),
            );
          },
          borderRadius: BorderRadius.circular(data.sr(24)),
          child: Container(
            padding: EdgeInsets.all(data.sr(6)),
            decoration: BoxDecoration(
              color: actionFill,
              shape: BoxShape.circle,
              border: Border.all(color: actionBorder),
            ),
            child: Icon(
              Icons.chat_bubble_rounded,
              color: actionIcon,
              size: data.sr(20).clamp(18.0, 22.0),
            ),
          ),
        ),
        SizedBox(width: data.sx(10)),
        InkWell(
          onTap: () {
            final traceId = _logDashboardAction(
              'shell_home_notification_tap',
              routeName: AppRouter.fabricatorNotification,
            );
            context.pushNamed(
              AppRouter.fabricatorNotification,
              extra: FabricatorOriginRoutePayload(
                popRoute: AppRouter.fabricatorInterface,
                traceId: traceId,
              ),
            );
          },
          borderRadius: BorderRadius.circular(data.sr(24)),
          child: Container(
            padding: EdgeInsets.all(data.sr(6)),
            decoration: BoxDecoration(
              gradient: hasUnreadNotifications
                  ? AppColors.primaryGrGradient
                  : null,
              color: hasUnreadNotifications ? null : actionFill,
              shape: BoxShape.circle,
              border: hasUnreadNotifications
                  ? null
                  : Border.all(color: actionBorder),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications,
                  color: hasUnreadNotifications
                      ? _applyScrollAlpha(Colors.white, alpha)
                      : actionIcon,
                  size: data.sr(20).clamp(18.0, 22.0),
                ),
                if (hasUnreadNotifications)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: data.sr(7).clamp(5.0, 9.0),
                      height: data.sr(7).clamp(5.0, 9.0),
                      decoration: BoxDecoration(
                        color: _applyScrollAlpha(Colors.red, alpha),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _applyScrollAlpha(Colors.white, alpha),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

void showVettingPopup(BuildContext context, ResponsivePageData data) {
  final siteAddressController = TextEditingController();
  final noteController = TextEditingController();
  final allowDropdownInteraction = ValueNotifier<bool>(false);
  String selectedType = 'Main Gate';

  Future<void>.delayed(const Duration(milliseconds: 250), () {
    if (!context.mounted) return;
    allowDropdownInteraction.value = true;
  });

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Vetting',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, animation, secondaryAnimation) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return Material(
            type: MaterialType.transparency,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.pop(),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                      child: Container(color: const Color(0x8C404040)),
                    ),
                  ),
                ),
                Center(
                  child: GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: data.sx(320).clamp(300.0, 340.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(data.sr(25)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A000000),
                            blurRadius: 15,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.fromLTRB(
                              data.sx(24),
                              data.sy(16),
                              data.sx(24),
                              data.sy(12),
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: const Color(0xFFE5E5E5),
                                  width: data.sx(1.3).clamp(1.0, 1.4),
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Vetting Information',
                                  style: TextStyle(
                                    color: const Color(0xFF4A5565),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(24).clamp(18.0, 24.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(2)),
                                Text(
                                  'Share your experience with this product',
                                  style: TextStyle(
                                    color: const Color(0xFF6A7282),
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sp(10).clamp(9.0, 10.0),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              data.sx(24),
                              data.sy(16),
                              data.sx(24),
                              data.sy(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Site Address',
                                  style: TextStyle(
                                    color: const Color(0xFF7A8391),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(10.5).clamp(10.0, 11.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(8)),
                                TextField(
                                  controller: siteAddressController,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.only(
                                      bottom: data.sy(10),
                                    ),
                                    hintText: 'What\u2019s your site address?',
                                    hintStyle: TextStyle(
                                      color: const Color(0xFF9CA3AF),
                                      fontSize: data.sp(12.2).clamp(11.0, 13.0),
                                      fontWeight: FontWeight.w400,
                                    ),
                                    enabledBorder: const UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: Colors.transparent,
                                      ),
                                    ),
                                    focusedBorder: const UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: Colors.transparent,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: data.sy(18)),
                                Text(
                                  'Category',
                                  style: TextStyle(
                                    color: const Color(0xFF7A8391),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(10.5).clamp(10.0, 11.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(2)),
                                ValueListenableBuilder<bool>(
                                  valueListenable: allowDropdownInteraction,
                                  builder: (context, canInteract, _) {
                                    return IgnorePointer(
                                      ignoring: !canInteract,
                                      child: DropdownButtonFormField<String>(
                                        initialValue: selectedType,
                                        items:
                                            [
                                                  'Main Gate',
                                                  'Windows',
                                                  'Railings & Grills',
                                                  'Wardrobe & Panels',
                                                ]
                                                .map(
                                                  (label) =>
                                                      DropdownMenuItem<String>(
                                                        value: label,
                                                        child: Text(
                                                          label,
                                                          style: TextStyle(
                                                            color: const Color(
                                                              0xFF646464,
                                                            ),
                                                            fontSize: data
                                                                .sp(14)
                                                                .clamp(
                                                                  13.0,
                                                                  14.0,
                                                                ),
                                                            fontWeight:
                                                                FontWeight.w400,
                                                          ),
                                                        ),
                                                      ),
                                                )
                                                .toList(),
                                        onChanged: (value) {
                                          if (value == null) return;
                                          setModalState(
                                            () => selectedType = value,
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(
                                          data.sr(14),
                                        ),
                                        dropdownColor: Colors.white,
                                        menuMaxHeight: data
                                            .sy(240)
                                            .clamp(180.0, 260.0),
                                        decoration: InputDecoration(
                                          isDense: true,
                                          filled: true,
                                          fillColor: Colors.white,
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: data.sx(14),
                                            vertical: data.sy(11),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              data.sr(12),
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.transparent,
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              data.sr(12),
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.transparent,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              data.sr(12),
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.transparent,
                                            ),
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: Colors.black,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                SizedBox(height: data.sy(18)),
                                Text(
                                  'Note:',
                                  style: TextStyle(
                                    color: const Color(0xFF1F1F39),
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sp(12).clamp(11.0, 12.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(8)),
                                SizedBox(
                                  height: data.sy(98).clamp(92.0, 106.0),
                                  child: TextField(
                                    controller: noteController,
                                    maxLines: null,
                                    expands: true,
                                    style: TextStyle(
                                      color: const Color(0xFF1F1F39),
                                      fontSize: data.sp(12).clamp(11.0, 12.0),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    decoration: InputDecoration(
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.all(
                                        data.sx(20),
                                      ),
                                      hintText: 'Anything you want to say to our team',
                                      hintStyle: TextStyle(
                                        color: const Color(0xFF9CA3AF),
                                        fontSize: data.sp(12).clamp(11.0, 12.0),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: data.sy(20)),
                                SizedBox(
                                  width: double.infinity,
                                  height: data.sy(48).clamp(45.0, 50.0),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: AppColors.primaryGrGradient,
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(
                                          data.sr(12),
                                        ),
                                        onTap: () => context.pop(),
                                        child: Center(
                                          child: Text(
                                            'Submit',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: data
                                                  .sp(14)
                                                  .clamp(13.0, 14.0),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  ).whenComplete(allowDropdownInteraction.dispose);
}
