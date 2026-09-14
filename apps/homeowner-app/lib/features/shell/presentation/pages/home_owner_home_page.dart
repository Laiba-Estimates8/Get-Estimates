import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:app/app/router/app_router.dart';
import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/features/shell/presentation/navigation/home_tab_reselect_scroll.dart';
import 'package:app/shared/models/home_owner_category_map.dart';
import 'package:app/app/router/home_owner_saved_tab.dart';
import 'package:app/features/messaging/data/repositories/homeowner_messaging_center.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/navigation/route_to_frame_instrumentation.dart';
import 'package:app/features/checkout/data/stores/user_purchased_assets_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_session_repository.dart';
import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_presentation_support.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';
import 'package:app/features/inspiration_gallery/presentation/support/homeowner_inspiration_gallery_feature_access.dart';
import 'package:app/features/inspiration_gallery/presentation/support/homeowner_inspiration_feature_access.dart';
import 'package:app/features/estimates/shared/presentation/support/saved_estimate_navigation.dart';
import 'package:app/features/shell/data/support/homeowner_dashboard_support.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/shared/presentation/home_owner_nav_bar_metrics.dart';
import 'package:app/shared/widgets/home_owner_saved_preview_grid.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/animated_story_ring.dart';
import 'package:app/shared/widgets/homeowner_dropdown_field.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

// Deferred for future release: homeowner story UI is temporarily disabled.
// import 'package:get_estimates_stories/get_estimates_stories.dart';

/// When `false`, the hero promo pill + badge ([_HeroNavSizedBox]) are not built.
const bool _kShowHeroPromoBanner = false;

/// Space below the Inspiration Gallery button before the white tray’s bottom edge.
const double _kEstimatorCardBottomGapPx = 10.0;

/// Horizontal inset for the home search overlay panel (space outside the white card).
const double _kHomeSearchDropdownHMargin = 12.0;

/// Same total height as [_EstimatorCard] (carousel + gap + gallery button + bottom gap).
/// Used to reserve space while the heavy body is deferred to after the route transition.
double _homeEstimatorSectionHeight(ResponsivePageData data, bool isTablet) {
  final carouselH = isTablet
      ? (data.width * 0.36).clamp(300.0, 440.0)
      : (data.width * 0.62).clamp(232.0, 300.0);
  final gapBelowCarousel = data.sy(12);
  final buttonH = data.sy(40).clamp(36.0, 44.0);
  final verifiedGap = data.sy(20).clamp(16.0, 24.0);
  final verifiedSectionH = data.sy(190).clamp(170.0, 214.0);
  return carouselH +
      gapBelowCarousel +
      buttonH +
      verifiedGap +
      verifiedSectionH +
      verifiedGap +
      verifiedSectionH +
      _kEstimatorCardBottomGapPx;
}

/// Display title for the saved-estimate list (computed once per document, not in the tile [build]).
String _titleCaseEstimateTitle(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return 'Estimate';
  return t
      .split(RegExp(r'\s+'))
      .map((w) {
        if (w.isEmpty) return w;
        if (w.length == 1) return w.toUpperCase();
        return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
      })
      .join(' ');
}

/// Pre-computed row data for a single saved estimate (built lazily in list [itemBuilder]).
@immutable
class EstimateTileData {
  const EstimateTileData({
    required this.designId,
    required this.title,
    required this.dateLabel,
    required this.useBuildingIcon,
    required this.onView,
  });

  final String designId;
  final String title;
  final String dateLabel;
  final bool useBuildingIcon;
  final VoidCallback onView;

  static EstimateTileData fromSnapshot(
    HomeownerSavedEstimateRecord record,
    VoidCallback onView,
  ) {
    final d = record.data;
    final rawTitle = d['title']?.toString() ?? 'Estimate';
    final displayTitle = _titleCaseEstimateTitle(rawTitle);
    final lower = rawTitle.toLowerCase();
    final useBuilding =
        lower.contains('residential') || lower.contains('commercial');
    return EstimateTileData(
      designId: d['designId']?.toString() ?? record.firestoreDocId,
      title: displayTitle,
      dateLabel: formatSavedEstimateListDate(d['updatedAt']),
      useBuildingIcon: useBuilding,
      onView: onView,
    );
  }
}

Future<void> _navigateHomeQuickTab(
  BuildContext context,
  HomeOwnerCategoryItem item,
) async {
  switch (item.id) {
    case 'main_gate':
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'mainGate',
          'flowLabel': 'Main Gate',
          'materialType': 'UPVC',
        },
      );
      return;
    case 'entrance_door':
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'entranceDoor',
          'flowLabel': 'Entrance Door',
          'materialType': 'UPVC',
        },
      );
      return;
    case 'room_door':
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'roomDoor',
          'flowLabel': 'Room Door',
          'materialType': 'UPVC',
        },
      );
      return;
    case 'windows':
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'windowEstimate',
          'flowLabel': 'Windows',
          'materialType': 'Aluminum',
          'galleryFirstToMeasurements': true,
        },
      );
      return;
    case 'railings':
    case 'safety_grills':
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: <String, dynamic>{
          'flowKind': 'safetyGrills',
          'flowLabel': item.label,
          'materialType': 'UPVC',
          'railingsGrillsLine': item.id,
        },
      );
      return;
    case 'kitchen_wardrobe':
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'kitchenWardrobe',
          'flowLabel': 'Kitchen Cabinets',
          'wardrobeSubCategoryId': 'kitchen_wardrobe',
          'materialType': 'UPVC',
        },
      );
      return;
    case 'clothing_wardrobe':
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'clothingWardrobe',
          'flowLabel': 'Clothing Wardrobe',
          'wardrobeSubCategoryId': 'clothing_wardrobe',
          'materialType': 'UPVC',
        },
      );
      return;
    case 'aluminum_panel':
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'aluminumPanel',
          'flowLabel': 'Wardrobe Panels',
          'wardrobeSubCategoryId': 'aluminum_panel',
          'materialType': 'Aluminum',
          'galleryFirstToMeasurements': true,
        },
      );
      return;
    case 'space_designer':
      await AppRouter.push(context, AppRouter.homeOwnerSpaceDesigner);
      return;
    case 'ceilings':
      await AppRouter.push(context, AppRouter.homeOwnerCeilings);
      return;
    case 'architecture':
      await AppRouter.push(context, AppRouter.homeOwnerExteriorPlotSizes);
      return;
    case 'home_third_furnishing':
    case 'home_third_marble_tiles':
      await AppMessagePopup.showFromBottom(
        context,
        title: item.label,
        message: 'Coming soon.',
      );
      return;
  }
}

class HomeOwnerInterfacePage extends StatelessWidget {
  const HomeOwnerInterfacePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  /// Vetting FAB on the home tab. Set to `true` to show it again.
  static const _showVettingFloatingAction = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return RouteToFrameLogScope(
      label: 'HomeOwnerInterfacePage',
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: isDark
            ? AppColors.darkBackground
            : const Color(0xFFF2F4F3),
        statusBarForegroundColor: Colors.white,
        resizeToAvoidBottomInset: true,
        builder: (context, data) {
          final isTablet = data.width >= 700;
          final contentMaxWidth = (data.width * (isTablet ? 0.9 : 1.0)).clamp(
            320.0,
            920.0,
          );
          final contentHorizontalPadding = isTablet
              ? ((data.width - contentMaxWidth) / 2)
                    .clamp(24.0, 72.0)
                    .toDouble()
              : data.sx(32).clamp(20.0, 32.0).toDouble();
          final expandedHeight = data.sy(286).clamp(252.0, 298.0);
          // Shorter collapsed hero so scrolling can bring the white tray closer to hero copy.
          final collapsedHeight = data.sy(148).clamp(128.0, 168.0);

          return Stack(
            children: [
              _HomeOwnerDashboardScroll(
                data: data,
                isTablet: isTablet,
                contentHorizontalPadding: contentHorizontalPadding,
                expandedHeight: expandedHeight,
                collapsedHeight: collapsedHeight,
              ),
              if (_showVettingFloatingAction)
                Positioned(
                  right: data.sx(22),
                  bottom:
                      data.homeOwnerShellNavOverlayHeight(context) +
                      data.sy(10),
                  child: InkWell(
                    onTap: () => _showVettingPopup(context, data),
                    borderRadius: BorderRadius.circular(data.sr(30)),
                    child: Container(
                      width: data.sx(56).clamp(48.0, 56.0),
                      height: data.sy(56).clamp(48.0, 56.0),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGrGradient,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(data.sr(14)),
                          topRight: Radius.circular(data.sr(36)),
                          bottomLeft: Radius.circular(data.sr(36)),
                          bottomRight: Radius.circular(data.sr(42)),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 14,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: SizedBox(
                          width: data.sr(20).clamp(16.0, 20.0),
                          height: data.sr(20).clamp(16.0, 20.0),
                          child: EmbeddedSvgPicture.asset(
                            'assets/images/home_owner_floating_icon.svg',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _HomeOwnerDashboardScroll extends StatefulWidget {
  const _HomeOwnerDashboardScroll({
    required this.data,
    required this.isTablet,
    required this.contentHorizontalPadding,
    required this.expandedHeight,
    required this.collapsedHeight,
  });

  final ResponsivePageData data;
  final bool isTablet;
  final double contentHorizontalPadding;
  final double expandedHeight;
  final double collapsedHeight;

  @override
  State<_HomeOwnerDashboardScroll> createState() =>
      _HomeOwnerDashboardScrollState();
}

class _HomeOwnerDashboardScrollState extends State<_HomeOwnerDashboardScroll>
    with SingleTickerProviderStateMixin {
  // Deferred for future release: re-enable when homeowner story UI returns.
  // late final StoriesRepository _storiesRepository;
  final HomeownerDashboardSupport _dashboardSupport =
      HomeownerDashboardSupport();
  // final StoriesRepository _storiesRepository = FirebaseStoriesRepository();
  StreamSubscription<Object?>? _authSub;
  StreamSubscription<List<HomeownerSavedEstimateRecord>>? _estimatesSub;
  StreamSubscription<HomeownerDashboardHeaderProfile?>? _userProfileSub;
  StreamSubscription<bool>? _notifSub;
  String? _uid;
  String? _userDocDisplayName;
  String? _userDocPhotoUrl;
  bool _notifHasUnread = false;
  List<HomeownerSavedEstimateRecord> _sortedEstimates = [];
  bool _estimatesWaiting = false;

  /// Firestore is still the source of truth, but this avoids an empty list flash when
  /// the home tab is re-created (tab dispose) and the same user returns before a new snapshot.
  static List<HomeownerSavedEstimateRecord>? _sessionSavedEstimatesCache;
  static String? _sessionSavedEstimatesCacheUid;

  /// Heavy sections (estimator carousel, "My Estimates" list) mount after the route
  /// entry animation completes, so the transition is not fighting layout + images.
  bool _heavyBodyMounted = false;
  Animation<double>? _entryRouteAnimation;
  AnimationStatusListener? _entryRouteStatusListener;

  static const _heavyFadeDuration = Duration(milliseconds: 200);
  late final AnimationController _heavyFadeController;
  late final CurvedAnimation _heavyFadeAnimation;

  late final ScrollController _mainScrollController;

  /// True while the home [Scrollable] is actively scrolling (including fling).
  late final ValueNotifier<bool> _homeListIsScrolling;
  bool _scrollIsBusyListenerAttached = false;

  @override
  void initState() {
    super.initState();
    // Deferred for future release: re-enable when homeowner story UI returns.
    // _storiesRepository = FirebaseStoriesRepository();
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
    _authSub = HomeownerAuthSessionUseCase.instance.authenticatedUserChanges
        .listen(_onAuthChanged);
    _onAuthChanged(HomeownerAuthSessionUseCase.instance.authenticatedUser);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _mountHeavyBodyAfterEntryTransition(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryAttachScrollBusyListener();
    });
    HomeTabReselectScroll.registerHandler(_onHomeTabReselected);
    PurchasedAssetsStore.instance.assetsListenable.addListener(
      _onPurchasedAssetsChanged,
    );
    DesignWishlist.instance.savedDesignsListenable.addListener(
      _onWishlistChanged,
    );
  }

  void _onWishlistChanged() {
    if (mounted) setState(() {});
  }

  void _onPurchasedAssetsChanged() {
    if (mounted) setState(() {});
  }

  void _onHomeTabReselected() {
    if (!mounted) return;
    if (!_mainScrollController.hasClients) return;
    _mainScrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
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
    if (!mounted) return;
    if (_heavyBodyMounted) return;
    setState(() => _heavyBodyMounted = true);
    _heavyFadeController.forward(from: 0);
  }

  void _mountHeavyBodyAfterEntryTransition() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    final anim = route?.animation;
    if (anim == null) {
      _setHeavyBodyMounted();
      return;
    }
    if (anim.status == AnimationStatus.completed) {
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

  void _onAuthChanged(dynamic user) {
    final nextUid = user?.uid;
    if (nextUid == _uid) {
      if (mounted && user != null) {
        setState(() {
          if (user.displayName != null && user.displayName.trim().isNotEmpty) {
            _userDocDisplayName = user.displayName.trim();
          }
          if (user.photoURL != null && user.photoURL.trim().isNotEmpty) {
            _userDocPhotoUrl = user.photoURL.trim();
          }
        });
      }
      return;
    }
    _estimatesSub?.cancel();
    _estimatesSub = null;
    _userProfileSub?.cancel();
    _userProfileSub = null;
    _notifSub?.cancel();
    _notifSub = null;
    setState(() {
      _uid = nextUid;
      _userDocDisplayName = null;
      _userDocPhotoUrl = null;
      _notifHasUnread = false;
      if (nextUid == null) {
        _sessionSavedEstimatesCache = null;
        _sessionSavedEstimatesCacheUid = null;
        _sortedEstimates = [];
        _estimatesWaiting = false;
      } else if (_sessionSavedEstimatesCacheUid == nextUid &&
          _sessionSavedEstimatesCache != null) {
        _sortedEstimates = List<HomeownerSavedEstimateRecord>.from(
          _sessionSavedEstimatesCache!,
        );
        _estimatesWaiting = false;
      } else {
        _sortedEstimates = [];
        _estimatesWaiting = true;
      }
    });
    if (nextUid == null) return;

    _userProfileSub = _dashboardSupport
        .watchUserHeaderProfile(nextUid)
        .listen(
          (headerProfile) {
            if (!mounted) return;
            setState(() {
              _userDocDisplayName = headerProfile?.displayName;
              _userDocPhotoUrl = headerProfile?.photoUrl;
            });
          },
          onError: (Object e) {
            if (mounted) {
              setState(() {
                _userDocDisplayName = null;
                _userDocPhotoUrl = null;
              });
            }
            HomeownerLogger.error(
              'shell_home_header_profile_error',
              <String, Object?>{
                'feature': 'shell',
                'route': AppRouter.homeOwnerInterface,
                'traceId': HomeownerLogger.activeTraceId,
                'operation': 'watchUserHeaderProfile',
                'errorType': e.runtimeType.toString(),
              },
              error: e,
            );
          },
        );

    _notifSub = _dashboardSupport
        .watchHasUnreadNotifications(nextUid)
        .listen(
          (hasUnread) {
            if (mounted) {
              setState(() => _notifHasUnread = hasUnread);
            }
          },
          onError: (Object e) {
            if (mounted) {
              setState(() => _notifHasUnread = false);
            }
            HomeownerLogger.error(
              'shell_home_header_notification_error',
              <String, Object?>{
                'feature': 'shell',
                'route': AppRouter.homeOwnerInterface,
                'traceId': HomeownerLogger.activeTraceId,
                'operation': 'watchHasUnreadNotifications',
                'errorType': e.runtimeType.toString(),
              },
              error: e,
            );
          },
        );

    _estimatesSub = _dashboardSupport
        .watchSavedEstimates(nextUid)
        .listen(
          (records) {
            _applySavedEstimates(records);
          },
          onError: (_) {
            if (mounted) setState(() => _estimatesWaiting = false);
          },
        );

    unawaited(
      _dashboardSupport
          .fetchSavedEstimates(nextUid)
          .then(
            (records) {
              if (!mounted || _uid != nextUid) return;
              _applySavedEstimates(records);
            },
            onError: (Object e) {
              if (!mounted || _uid != nextUid) return;
              HomeownerLogger.warning(
                'shell_saved_estimates_fallback_error',
                <String, Object?>{
                  'feature': 'shell',
                  'route': AppRouter.homeOwnerInterface,
                  'traceId': HomeownerLogger.activeTraceId,
                  'operation': 'fetchSavedEstimatesFallback',
                  'uid': nextUid,
                  'errorType': e.runtimeType.toString(),
                },
                error: e,
              );
            },
          ),
    );
  }

  void _applySavedEstimates(List<HomeownerSavedEstimateRecord> records) {
    if (records.isEmpty) {
      if (!mounted) return;
      setState(() {
        _sortedEstimates = [];
        _estimatesWaiting = false;
        if (_uid != null) {
          _sessionSavedEstimatesCache = [];
          _sessionSavedEstimatesCacheUid = _uid;
        }
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _sortedEstimates = List<HomeownerSavedEstimateRecord>.from(records);
      _estimatesWaiting = false;
      if (_uid != null) {
        _sessionSavedEstimatesCache = List<HomeownerSavedEstimateRecord>.from(
          _sortedEstimates,
        );
        _sessionSavedEstimatesCacheUid = _uid;
      }
    });
  }

  @override
  void dispose() {
    HomeTabReselectScroll.clearHandler();
    if (_entryRouteAnimation != null && _entryRouteStatusListener != null) {
      _entryRouteAnimation!.removeStatusListener(_entryRouteStatusListener!);
    }
    _mainScrollController.removeListener(_tryAttachScrollBusyListener);
    if (_scrollIsBusyListenerAttached && _mainScrollController.hasClients) {
      _mainScrollController.position.isScrollingNotifier.removeListener(
        _onHomeScrollActivity,
      );
    }
    _mainScrollController.dispose();
    _homeListIsScrolling.dispose();
    _heavyFadeAnimation.dispose();
    _heavyFadeController.dispose();
    PurchasedAssetsStore.instance.assetsListenable.removeListener(
      _onPurchasedAssetsChanged,
    );
    DesignWishlist.instance.savedDesignsListenable.removeListener(
      _onWishlistChanged,
    );
    _authSub?.cancel();
    _estimatesSub?.cancel();
    _userProfileSub?.cancel();
    _notifSub?.cancel();
    super.dispose();
  }

  /// For the profile chip; does not run on the scroll path (parent reads once per frame).
  String _resolvedHeaderProfileName() {
    if (_uid == null) return 'Home Owner';
    final fromDoc = _userDocDisplayName;
    if (fromDoc != null && fromDoc.isNotEmpty) return fromDoc;
    final dn =
        HomeownerAuthSessionUseCase.instance.authenticatedUser?.displayName;
    if (dn != null && dn.trim().isNotEmpty) return dn.trim();
    return 'User';
  }

  String _resolvedHeaderProfilePhotoUrl() {
    final fromDoc = _userDocPhotoUrl?.trim() ?? '';
    if (fromDoc.isNotEmpty) {
      return fromDoc;
    }
    return HomeownerAuthSessionUseCase.instance.authenticatedUser?.photoURL
            ?.trim() ??
        '';
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final bottomInset = data.homeOwnerShellNavOverlayHeight(context);
    final hPad = widget.contentHorizontalPadding;
    final sep = data.sy(10).clamp(8.0, 14.0);

    final estH = _homeEstimatorSectionHeight(data, widget.isTablet);
    // Nudge the white block up 1px (device) so a gap doesn’t show the shell color under the hero.
    final heroToBodyHairline = (2.0 / MediaQuery.devicePixelRatioOf(context))
        .ceilToDouble();
    // Small overlap only — larger values pull the grid under the pinned hero and
    // crop the first row of category icons.
    final trayOverlapUp = data.sy(16).clamp(10.0, 26.0);
    final trayBottomRadius = data.sr(20).clamp(14.0, 24.0);
    return CustomScrollView(
      controller: _mainScrollController,
      physics: const ClampingScrollPhysics(),
      clipBehavior: Clip.none,
      scrollCacheExtent: ScrollCacheExtent.pixels(500),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _HeaderDelegate(
            maxHeight: widget.expandedHeight,
            minHeight: widget.collapsedHeight,
            radius: data.sr(24),
            data: data,
            profileDisplayName: _resolvedHeaderProfileName(),
            profilePhotoUrl: _resolvedHeaderProfilePhotoUrl(),
            hasUnreadNotifications: _notifHasUnread,
          ),
        ),
        SliverToBoxAdapter(
          child: Transform.translate(
            offset: Offset(0, -(heroToBodyHairline + trayOverlapUp)),
            child: RepaintBoundary(
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.black
                      : Colors.white,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(trayBottomRadius),
                    bottomRight: Radius.circular(trayBottomRadius),
                  ),
                ),
                clipBehavior: Clip.none,
                child: ClipRRect(
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(trayBottomRadius),
                    bottomRight: Radius.circular(trayBottomRadius),
                  ),
                  clipBehavior: Clip.hardEdge,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Deferred for future release: homeowner story strip UI.
                      // InstagramStoriesStrip(
                      //   repository: _storiesRepository,
                      //   ownerType: StoryOwnerType.homeowner,
                      //   // displayName: _resolvedHeaderProfileName(),
                      //   // avatarUrl: _resolvedHeaderProfilePhotoUrl(),
                      //   // brandColor: AppColors.primaryGrStart,
                      // ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          data.sx(10).clamp(8.0, 14.0),
                          data.sy(8).clamp(6.0, 12.0),
                          data.sx(10).clamp(8.0, 14.0),
                          0,
                        ),
                        child: _QuickTabs(
                          data: data,
                          onChanged: (item) async {
                            await _navigateHomeQuickTab(context, item);
                          },
                        ),
                      ),
                      // Deferred for future release: homeowner secondary story rail UI.
                      // Padding(
                      //   padding: EdgeInsets.fromLTRB(
                      //     hPad,
                      //     data.sy(18),
                      //     hPad,
                      //     0,
                      //   ),
                      //   child: InstagramStoriesStrip(
                      //     repository: _storiesRepository,
                      //     ownerType: StoryOwnerType.homeowner,
                      //   ),
                      // ),
                      Padding(
                        padding: EdgeInsets.only(top: data.sy(22)),
                        child: RepaintBoundary(
                          child: AnimatedSwitcher(
                            duration: _heavyFadeDuration,
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            child: _heavyBodyMounted
                                ? KeyedSubtree(
                                    key: const ValueKey<Object>(
                                      'estimator_loaded',
                                    ),
                                    child: _EstimatorCard(
                                      data: data,
                                      isTablet: widget.isTablet,
                                      galleryButtonHorizontalPadding: hPad,
                                      homeListIsScrolling: _homeListIsScrolling,
                                      dashboardSupport: _dashboardSupport,
                                    ),
                                  )
                                : SizedBox(
                                    key: const ValueKey<Object>(
                                      'estimator_placeholder',
                                    ),
                                    height: estH,
                                    child: ColoredBox(
                                      color:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.black
                                          : Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_heavyBodyMounted) ...[
          SliverFadeTransition(
            opacity: _heavyFadeAnimation,
            sliver: SliverPadding(
              padding: EdgeInsets.fromLTRB(hPad, data.sy(14), hPad, 0),
              sliver: SliverToBoxAdapter(
                child: _HomeFeatureCardsRow(data: data),
              ),
            ),
          ),
          ..._savedEstimatesSlivers(context, hPad, bottomInset, sep).map(
            (sliver) => SliverFadeTransition(
              opacity: _heavyFadeAnimation,
              sliver: sliver,
            ),
          ),
          ..._savedDesignsSlivers(context, hPad, bottomInset, sep).map(
            (sliver) => SliverFadeTransition(
              opacity: _heavyFadeAnimation,
              sliver: sliver,
            ),
          ),
          ..._savedAssetsSlivers(context, hPad, bottomInset, sep).map(
            (sliver) => SliverFadeTransition(
              opacity: _heavyFadeAnimation,
              sliver: sliver,
            ),
          ),
        ] else
          SliverToBoxAdapter(child: SizedBox(height: data.sy(12))),
      ],
    );
  }

  List<Widget> _savedEstimatesSlivers(
    BuildContext context,
    double hPad,
    double bottomInset,
    double sep,
  ) {
    final data = widget.data;
    final sectionBottomInset = data.sy(8);

    if (_uid == null) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            data.sy(14),
            hPad,
            sectionBottomInset,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'My Estimates',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(18).clamp(14.0, 18.0),
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkText
                            : const Color(0xFF101010),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: data.sy(8)),
                Text(
                  'Sign in to see your saved estimates here.',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkMutedText
                        : const Color(0xFF6B6B6B),
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    if (_estimatesWaiting) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            data.sy(14),
            hPad,
            sectionBottomInset,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'My Estimates',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(18).clamp(14.0, 18.0),
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkText
                            : const Color(0xFF101010),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: data.sy(16)),
                const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      color: Color(0xFF4C8F70),
                      strokeWidth: 2.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    final sorted = _sortedEstimates;
    final latestEstimates = sorted.length <= 3
        ? sorted
        : sorted.take(3).toList(growable: false);

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'My Estimates',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: data.sp(18).clamp(14.0, 18.0),
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkText
                    : const Color(0xFF101010),
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () =>
                  _openSavedTab(context, HomeOwnerSavedTab.estimates),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkMutedText
                    : const Color(0xFF4C8F70),
              ),
              child: Text(
                'Show more',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: data.sp(11).clamp(9.0, 11.0),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: data.sy(8)),
      ],
    );

    if (latestEstimates.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            data.sy(14),
            hPad,
            sectionBottomInset,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                Text(
                  'No saved estimates yet. Save one from the Estimates tab.',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkMutedText
                        : const Color(0xFF6B6B6B),
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(hPad, data.sy(14), hPad, 0),
        sliver: SliverToBoxAdapter(child: header),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(hPad, 0, hPad, sectionBottomInset),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (index.isOdd) {
                return SizedBox(height: sep);
              }
              final docIndex = index ~/ 2;
              return _EstimateListTile(
                data: data,
                document: latestEstimates[docIndex],
              );
            },
            childCount: latestEstimates.length * 2 - 1,
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: true,
          ),
        ),
      ),
    ];
  }

  Widget _buildSavedSectionHeader(
    BuildContext context,
    ResponsivePageData data, {
    required String title,
    required HomeOwnerSavedTab tab,
    double topPadding = 0,
  }) {
    return Padding(
      padding: EdgeInsets.only(top: topPadding),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: data.sp(18).clamp(14.0, 18.0),
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkText
                  : const Color(0xFF101010),
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: () => _openSavedTab(context, tab),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkMutedText
                  : const Color(0xFF4C8F70),
            ),
            child: Text(
              'Show more',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: data.sp(11).clamp(9.0, 11.0),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSavedTab(BuildContext context, HomeOwnerSavedTab tab) {
    final host = tryReadHomeOwnerDashboardShellHost(context);
    if (host != null) {
      host.showHomeOwnerSavedTab(tab);
      return;
    }
    AppRouter.push(
      context,
      AppRouter.homeOwnerEstimates,
      arguments: {kHomeOwnerSavedTabArg: tab.name},
    );
  }

  void _openSavedDesign(BuildContext context, HomeOwnerSavedDesignItem item) {
    final url = item.previewImageUrl.trim();
    AppRouter.push(
      context,
      AppRouter.homeOwnerInspirationProductDetails,
      arguments: {
        'designId': item.designId,
        'title': item.title,
        'previewImageUrl': url.isEmpty ? null : url,
        if (item.productId != null && item.productId!.trim().isNotEmpty)
          'productId': item.productId,
        'hideProductActions': true,
      },
    );
  }

  void _toggleSavedDesign(HomeOwnerSavedDesignItem item) {
    HomeownerInspirationFeatureAccess.toggleWishlist(
      designId: item.designId,
      title: item.title,
      previewImageUrl: item.previewImageUrl.trim(),
      productId: item.productId,
    );
  }

  void _openSavedAsset(BuildContext context, HomeOwnerSavedAssetItem item) {
    final url = item.previewImageUrl.trim();
    AppRouter.push(
      context,
      AppRouter.homeOwnerInspirationProductDetails,
      arguments: {
        'designId': item.productId,
        'title': item.title,
        'previewImageUrl': url.isEmpty ? null : url,
        'productId': item.productId,
        'hideProductActions': true,
      },
    );
  }

  List<Widget> _savedDesignsSlivers(
    BuildContext context,
    double hPad,
    double bottomInset,
    double sep,
  ) {
    final data = widget.data;
    final allDesigns = DesignWishlist
        .instance
        .savedDesignsListenable
        .value
        .entries
        .map(
          (entry) => HomeOwnerSavedDesignItem(
            designId: entry.key,
            title: entry.value.title,
            previewImageUrl: entry.value.previewImageUrl,
            productId: entry.value.productId,
          ),
        )
        .toList(growable: false);
    final latestDesigns = allDesigns.reversed.take(4).toList(growable: false);

    final header = _buildSavedSectionHeader(
      context,
      data,
      title: 'My Designs',
      tab: HomeOwnerSavedTab.designs,
      topPadding: data.sy(18),
    );

    if (latestDesigns.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                SizedBox(height: data.sy(8)),
                Text(
                  'No saved designs yet.',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkMutedText
                        : const Color(0xFF6B6B6B),
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 0),
        sliver: SliverToBoxAdapter(child: header),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(hPad, data.sy(10), hPad, 0),
        sliver: SliverToBoxAdapter(
          child: HomeOwnerSavedDesignGrid(
            data: data,
            items: latestDesigns,
            onItemTap: (item) => _openSavedDesign(context, item),
            onFavoriteTap: _toggleSavedDesign,
            horizontal: true,
          ),
        ),
      ),
    ];
  }

  List<Widget> _savedAssetsSlivers(
    BuildContext context,
    double hPad,
    double bottomInset,
    double sep,
  ) {
    final data = widget.data;
    final latestAssets =
        PurchasedAssetsStore.instance.assetsListenable.value.values.toList()
          ..sort(
            (a, b) => (b.purchasedAtMs ?? 0).compareTo(a.purchasedAtMs ?? 0),
          );
    final previewAssets = latestAssets
        .take(4)
        .map(
          (asset) => HomeOwnerSavedAssetItem(
            productId: asset.productId,
            title: asset.title,
            subtitle: asset.subtitle,
            previewImageUrl: asset.previewImageUrl,
            remainingLabel: purchasedAssetTerm2RemainingLabel(asset),
          ),
        )
        .toList(growable: false);

    final header = _buildSavedSectionHeader(
      context,
      data,
      title: 'My Assets',
      tab: HomeOwnerSavedTab.assets,
      topPadding: data.sy(18),
    );

    if (previewAssets.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(hPad, 0, hPad, bottomInset),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                SizedBox(height: data.sy(8)),
                Text(
                  'No saved assets yet.',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkMutedText
                        : const Color(0xFF6B6B6B),
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 0),
        sliver: SliverToBoxAdapter(child: header),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(hPad, data.sy(10), hPad, bottomInset),
        sliver: SliverToBoxAdapter(
          child: HomeOwnerSavedAssetGrid(
            data: data,
            items: previewAssets,
            onItemTap: (item) => _openSavedAsset(context, item),
          ),
        ),
      ),
    ];
  }
}

String _initialsForProfileName(String name) {
  var initials = '';
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isNotEmpty) {
    if (parts.first.isNotEmpty) {
      initials += parts.first[0].toUpperCase();
    }
    if (parts.length > 1) {
      final last = parts.last;
      if (last.isNotEmpty) {
        initials += last[0].toUpperCase();
      }
    }
  }
  if (initials.isEmpty) return 'U';
  return initials;
}

void _showVettingPopup(BuildContext context, ResponsivePageData data) {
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
                    onTap: () => Navigator.of(context).pop(),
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
                                  scrollPadding: EdgeInsets.only(
                                    bottom:
                                        MediaQuery.viewInsetsOf(
                                          context,
                                        ).bottom +
                                        data.sy(24),
                                  ),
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
                                      child: HomeownerDropdownField<String>(
                                        initialValue: selectedType,
                                        hintText: 'Select category',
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
                                                        child: Text(label),
                                                      ),
                                                )
                                                .toList(),
                                        onChanged: (value) {
                                          if (value == null) return;
                                          setModalState(
                                            () => selectedType = value,
                                          );
                                        },
                                        menuMaxHeight: data
                                            .sy(240)
                                            .clamp(180.0, 260.0),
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
                                Container(
                                  height: data.sy(98).clamp(92.0, 106.0),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: Colors.transparent,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      data.sr(16),
                                    ),
                                  ),
                                  child: TextField(
                                    controller: noteController,
                                    maxLines: null,
                                    expands: true,
                                    scrollPadding: EdgeInsets.only(
                                      bottom:
                                          MediaQuery.viewInsetsOf(
                                            context,
                                          ).bottom +
                                          data.sy(24),
                                    ),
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
                                      hintText:
                                          'Anything you want to say to our team',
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
                                        onTap: () =>
                                            Navigator.of(context).pop(),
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

/// Top safe inset for hero overlay. On iOS, [MediaQuery.removePadding] leaves
/// content edge-to-edge; we still use [viewPadding] here — if it is ever 0, use
/// a fallback so the icon row is not placed under the status bar / island.
/// On Android, also prefer [MediaQuery.padding] when [viewPadding] under-reports
/// in edge-to-edge mode.
double _resolveHeroTopSafeInset(BuildContext context) {
  final mq = MediaQuery.of(context);
  var t = max(mq.viewPadding.top, mq.padding.top);
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS && t < 0.5) {
    t = 47.0;
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && t < 0.5) {
    t = 24.0;
  }
  return t;
}

Color _applyScrollAlpha(Color color, double alpha) {
  final normalized = alpha.clamp(0.0, 1.0);
  return color.withValues(alpha: color.a * normalized);
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeaderDelegate({
    required this.maxHeight,
    required this.minHeight,
    required this.radius,
    required this.data,
    required this.profileDisplayName,
    required this.profilePhotoUrl,
    required this.hasUnreadNotifications,
  });

  final double maxHeight;
  final double minHeight;
  final double radius;
  final ResponsivePageData data;

  /// Resolved display name (Firestore + auth fallback) — from parent, not a stream.
  final String profileDisplayName;
  final String profilePhotoUrl;
  final bool hasUnreadNotifications;

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _HeaderDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight ||
        radius != oldDelegate.radius ||
        data.width != oldDelegate.data.width ||
        data.height != oldDelegate.data.height ||
        data.topOffset != oldDelegate.data.topOffset ||
        data.bottomOffset != oldDelegate.data.bottomOffset ||
        profileDisplayName != oldDelegate.profileDisplayName ||
        profilePhotoUrl != oldDelegate.profilePhotoUrl ||
        hasUnreadNotifications != oldDelegate.hasUnreadNotifications;
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final topInset = _resolveHeroTopSafeInset(context);
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: maxHeight,
                child: SizedBox(
                  height: maxHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: _HeroStaticBackground(
                          data: data,
                          heroHeight: maxHeight,
                          dpr: dpr,
                        ),
                      ),
                      _HeroTopIconsWithScroll(
                        data: data,
                        topInset: topInset,
                        shrinkOffset: shrinkOffset,
                        profileDisplayName: profileDisplayName,
                        profilePhotoUrl: profilePhotoUrl,
                        hasUnreadNotifications: hasUnreadNotifications,
                      ),
                      _HeroWelcomeWithScroll(
                        data: data,
                        topInset: topInset,
                        shrinkOffset: shrinkOffset,
                      ),
                      if (_kShowHeroPromoBanner)
                        _HeroNavSizedBox(data: data, topInset: topInset),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _HeaderArrowLayer(radius: radius, shrinkOffset: shrinkOffset),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: radius + 6,
            child: _HeaderWhiteCurtain(radius: radius),
          ),
        ],
      ),
    );
  }
}

/// Scroll-driven arrow fade only; keeps [shrinkOffset] out of the heavy hero subtree.
class _HeaderArrowLayer extends StatelessWidget {
  const _HeaderArrowLayer({required this.radius, required this.shrinkOffset});

  final double radius;
  final double shrinkOffset;

  @override
  Widget build(BuildContext context) {
    final alpha = (1.0 - (shrinkOffset / 30)).clamp(0.0, 1.0);
    if (alpha <= 0) {
      return const SizedBox.shrink();
    }
    return Positioned(
      bottom: radius + 4,
      left: 0,
      right: 0,
      child: RepaintBoundary(
        child: Center(
          child: _AnimatedUpArrow(
            color: _applyScrollAlpha(Colors.white, alpha),
          ),
        ),
      ),
    );
  }
}

class _HeaderWhiteCurtain extends StatelessWidget {
  const _HeaderWhiteCurtain({required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      ),
    );
  }
}

class _AnimatedUpArrow extends StatefulWidget {
  const _AnimatedUpArrow({this.color = Colors.black});
  final Color color;

  @override
  State<_AnimatedUpArrow> createState() => _AnimatedUpArrowState();
}

class _AnimatedUpArrowState extends State<_AnimatedUpArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _animation = Tween<double>(
      begin: 0,
      end: -8,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _animation.value),
          child: child,
        );
      },
      child: Icon(
        Icons.keyboard_arrow_up_rounded,
        color: widget.color,
        size: 28,
      ),
    );
  }
}

class _HeroStaticBackground extends StatelessWidget {
  const _HeroStaticBackground({
    required this.data,
    required this.heroHeight,
    required this.dpr,
  });

  final ResponsivePageData data;
  final double heroHeight;
  final double dpr;

  @override
  Widget build(BuildContext context) {
    final wPx = (data.width * dpr).round();
    final hPx = (heroHeight * dpr).round();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: isDark ? AppColors.darkBackground : const Color(0xFFF0F5F3),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/hero.png',
              width: data.width,
              height: heroHeight,
              fit: BoxFit.cover,
              cacheWidth: wPx,
              cacheHeight: hPx,
              gaplessPlayback: true,
            ),
          ),
          // Stronger scrim in dark mode so the hero reads as part of the dark theme.
          Positioned(
            top: data.sy(-8),
            left: 0,
            child: Container(
              width: data.width,
              height: data.sy(445),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.1105, 1],
                  colors: isDark
                      ? const [
                          Color.fromRGBO(0, 0, 0, 0.55),
                          Color.fromRGBO(0, 0, 0, 0.14),
                        ]
                      : const [
                          Color.fromRGBO(0, 0, 0, 0.28),
                          Color.fromRGBO(0, 0, 0, 0),
                        ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Only the icon row that depends on [shrinkOffset] (offset + opacity).
class _HeroTopIconsWithScroll extends StatefulWidget {
  const _HeroTopIconsWithScroll({
    required this.data,
    required this.topInset,
    required this.shrinkOffset,
    required this.profileDisplayName,
    required this.profilePhotoUrl,
    required this.hasUnreadNotifications,
  });

  final ResponsivePageData data;
  final double topInset;
  final double shrinkOffset;
  final String profileDisplayName;
  final String profilePhotoUrl;
  final bool hasUnreadNotifications;

  @override
  State<_HeroTopIconsWithScroll> createState() =>
      _HeroTopIconsWithScrollState();
}

class _HeroTopIconsWithScrollState extends State<_HeroTopIconsWithScroll> {
  bool _searchFocused = false;

  static const _expandAnimDuration = Duration(milliseconds: 260);

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final topInset = widget.topInset;
    final profileDisplayName = widget.profileDisplayName;
    final profilePhotoUrl = widget.profilePhotoUrl;
    final hasUnreadNotifications = widget.hasUnreadNotifications;

    final isIOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final topLeadGap = isIOS ? 10.0 : 8.0;
    final top = topInset + topLeadGap;

    const alpha = 1.0;
    final gap = data.sx(8).clamp(6.0, 12.0);
    final expanded = _searchFocused;

    return Positioned(
      left: data.sx(21).clamp(14.0, 24.0),
      right: data.sx(12),
      top: top,
      child: Row(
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
                  displayName: profileDisplayName,
                  photoUrl: profilePhotoUrl,
                  alpha: alpha,
                  onOpenProfile: () {
                    AppRouter.push(context, AppRouter.homeOwnerMyProfile);
                  },
                ),
                SizedBox(width: gap),
              ],
            ),
          ),
          Expanded(
            child: _HeroHeaderSearchStrip(
              data: data,
              alpha: alpha,
              onSearchFocusChanged: (hasFocus) {
                if (_searchFocused == hasFocus) {
                  return;
                }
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
                  hasUnreadNotifications: hasUnreadNotifications,
                  alpha: alpha,
                ),
              ],
            ),
          ),
        ],
      ),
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
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _pillKey = GlobalKey();

  /// Merges the pill and results panel so taps on the panel are not "outside".
  final Object _searchTapRegionGroup = Object();
  OverlayEntry? _overlayEntry;
  bool _isOpen = false;

  ResponsivePageData get data => widget.data;
  double get alpha => widget.alpha;

  void _onSearchTextChanged() {
    final hasQuery = _controller.text.trim().isNotEmpty;
    if (hasQuery) {
      if (!_isOpen) {
        _openDropdown();
      } else {
        _refreshOverlay();
      }
    } else {
      _overlayEntry?.remove();
      _overlayEntry = null;
      if (_isOpen) {
        setState(() {
          _isOpen = false;
        });
      }
    }
  }

  void _openDropdown() {
    if (_isOpen) {
      return;
    }
    setState(() => _isOpen = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isOpen || _overlayEntry != null) {
        return;
      }
      final box = _pillKey.currentContext?.findRenderObject() as RenderBox?;
      final dx = box?.localToGlobal(Offset.zero).dx ?? 0.0;
      _overlayEntry = OverlayEntry(
        builder: (context) => _HomeSearchDropdown(
          layerLink: _layerLink,
          panelTranslateX: dx,
          query: _controller.text,
          searchTapRegionGroup: _searchTapRegionGroup,
          onDismiss: _closeDropdown,
          onSeeMore: () {
            final q = _controller.text.trim();
            final mainIds = _homeSearchOrderedMatchedMainIds(q.toLowerCase());
            final categoryId = mainIds.length == 1 ? mainIds.first : null;
            _dismissOverlayKeepQuery();
            final args = <String, dynamic>{if (q.isNotEmpty) 'searchQuery': q};
            if (categoryId != null) {
              args['categoryId'] = categoryId;
            }
            unawaited(
              AppRouter.push(
                context,
                AppRouter.homeOwnerInspirationGallery,
                arguments: args.isEmpty ? null : args,
              ),
            );
          },
        ),
      );
      Overlay.of(context).insert(_overlayEntry!);
    });
  }

  void _refreshOverlay() {
    _overlayEntry?.markNeedsBuild();
  }

  void _dismissOverlayKeepQuery() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _isOpen = false;
    _focusNode.unfocus();
    if (mounted) {
      setState(() {});
    }
  }

  void _closeDropdown() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _isOpen = false;
    _focusNode.unfocus();
    setState(() {
      _controller.clear();
    });
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onSearchTextChanged);
    _focusNode.addListener(_onFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 800), () async {
          if (!mounted) return;
          await HomeownerInspirationGalleryFeatureAccess.getCachedGalleryItems();
          if (!mounted) return;
          await HomeownerInspirationGalleryFeatureAccess.refreshGalleryItems();
        }),
      );
    });
  }

  void _onFocusChanged() {
    widget.onSearchFocusChanged?.call(_focusNode.hasFocus);
  }

  @override
  void dispose() {
    _controller.removeListener(_onSearchTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _overlayEntry?.remove();
    _overlayEntry = null;
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final h = data.sr(38).clamp(34.0, 42.0);
    final r = data.sr(19).clamp(14.0, 22.0);
    final shadowColor = _applyScrollAlpha(
      const Color.fromRGBO(0, 0, 0, 0.35),
      alpha,
    );
    final iconColor = _applyScrollAlpha(
      isDark ? AppColors.darkText : const Color(0xFF5C5C5C),
      alpha,
    );
    final hintStyle = TextStyle(
      color: _applyScrollAlpha(
        isDark ? AppColors.darkMutedText : const Color(0xFF7A7A7A),
        alpha,
      ),
      fontSize: data.sp(13).clamp(12.0, 14.0),
      fontWeight: FontWeight.w500,
    );
    final hPad = data.sx(10).clamp(8.0, 14.0);
    final iconSz = data.sr(20).clamp(18.0, 22.0);
    final fillColor = _applyScrollAlpha(
      isDark ? Colors.black : const Color.fromRGBO(255, 255, 255, 0.94),
      alpha,
    );
    final strokeColor = _applyScrollAlpha(
      isDark ? Colors.transparent : Colors.white.withValues(alpha: 0.65),
      alpha,
    );
    return TapRegion(
      groupId: _searchTapRegionGroup,
      onTapOutside: (_) {
        if (_focusNode.hasFocus) {
          _focusNode.unfocus();
        }
      },
      child: CompositedTransformTarget(
        key: _pillKey,
        link: _layerLink,
        child: Material(
          color: fillColor,
          elevation: isDark ? 0 : 4,
          shadowColor: shadowColor,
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
                  Icon(Icons.search_rounded, size: iconSz, color: iconColor),
                  SizedBox(width: data.sx(6).clamp(4.0, 10.0)),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      textInputAction: TextInputAction.search,
                      style: TextStyle(
                        color: _applyScrollAlpha(
                          isDark ? AppColors.darkText : const Color(0xFF2E2D2D),
                          alpha,
                        ),
                        fontSize: data.sp(13).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        filled: false,
                        fillColor: Colors.transparent,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        hintText: 'Search',
                        hintStyle: hintStyle,
                      ),
                    ),
                  ),
                  if (_isOpen)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _closeDropdown,
                      child: Icon(
                        Icons.close_rounded,
                        size: iconSz,
                        color: iconColor,
                      ),
                    )
                  else
                    SizedBox(width: iconSz),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

bool _homeSearchItemMatchesCategoryRelevance(
  InspirationProduct item,
  String ql,
) {
  if (item.title.toLowerCase().contains(ql)) {
    return true;
  }
  if (item.category.toLowerCase().contains(ql)) {
    return true;
  }
  if (item.subcategory.toLowerCase().contains(ql)) {
    return true;
  }
  for (final t in item.allTags) {
    if (t.toLowerCase().contains(ql)) {
      return true;
    }
  }
  return false;
}

Set<String> _homeSearchMainCategoryIdSet(String ql) {
  final ids = <String>{};
  if (ql.isEmpty) {
    return ids;
  }
  for (final item in InspirationRepository.all) {
    if (!_homeSearchItemMatchesCategoryRelevance(item, ql)) {
      continue;
    }
    if (item.categoryId.isNotEmpty) {
      ids.add(item.categoryId);
    }
  }
  for (final c in HomeOwnerCategoryMap.homeownerMainCategories) {
    final label = c.label.toLowerCase();
    if (label.contains(ql) || c.id.toLowerCase().contains(ql)) {
      ids.add(c.id);
    }
  }
  return ids;
}

List<String> _homeSearchOrderedMatchedMainIds(String ql) {
  final idSet = _homeSearchMainCategoryIdSet(ql);
  if (idSet.isEmpty) {
    return [];
  }
  return HomeOwnerCategoryMap.homeownerMainCategories
      .where((c) => idSet.contains(c.id))
      .map((c) => c.id)
      .toList(growable: false);
}

class _HomeSearchDropdown extends StatelessWidget {
  const _HomeSearchDropdown({
    required this.layerLink,
    required this.panelTranslateX,
    required this.query,
    required this.searchTapRegionGroup,
    required this.onDismiss,
    required this.onSeeMore,
  });

  final LayerLink layerLink;
  final double panelTranslateX;
  final String query;
  final Object searchTapRegionGroup;
  final VoidCallback onDismiss;
  final VoidCallback onSeeMore;

  bool _categoryMatchesAnyMain(InspirationProduct item, List<String> mainIds) {
    if (mainIds.isEmpty) {
      return true;
    }
    if (item.categoryId.isNotEmpty) {
      return mainIds.contains(item.categoryId);
    }
    final catLower = item.category.toLowerCase();
    for (final mid in mainIds) {
      for (final c in HomeOwnerCategoryMap.homeownerMainCategories) {
        if (c.id == mid && catLower == c.label.toLowerCase()) {
          return true;
        }
      }
    }
    return mainIds.any(
      (mid) => item.category.toLowerCase() == mid.toLowerCase(),
    );
  }

  bool _itemMatchesProductSearch(InspirationProduct item, String ql) {
    if (ql.isEmpty) {
      return true;
    }
    if (item.title.toLowerCase().contains(ql)) {
      return true;
    }
    if (item.category.toLowerCase().contains(ql)) {
      return true;
    }
    if (item.subcategory.toLowerCase().contains(ql)) {
      return true;
    }
    return item.allTags.any((t) => t.toLowerCase().contains(ql));
  }

  List<InspirationProduct> _filteredProducts({
    required String ql,
    required List<String> matchedMainIds,
  }) {
    final showProducts = ql.isNotEmpty || matchedMainIds.isNotEmpty;
    if (!showProducts) {
      return [];
    }
    return InspirationRepository.all
        .where((item) {
          if (!_itemMatchesProductSearch(item, ql)) {
            return false;
          }
          if (matchedMainIds.isNotEmpty &&
              !_categoryMatchesAnyMain(item, matchedMainIds)) {
            return false;
          }
          return true;
        })
        .take(20)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final screenW = mq.size.width;
    final panelW = screenW - 2 * _kHomeSearchDropdownHMargin;
    final maxH = mq.size.height * 0.65;
    final ql = query.trim().toLowerCase();
    final matchedMainIds = _homeSearchOrderedMatchedMainIds(ql);
    final products = _filteredProducts(ql: ql, matchedMainIds: matchedMainIds);
    final showProductsSection = ql.isNotEmpty || matchedMainIds.isNotEmpty;
    final canSeeMore = query.trim().isNotEmpty;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onDismiss,
          ),
        ),
        CompositedTransformFollower(
          link: layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 54),
          child: Transform.translate(
            offset: Offset(_kHomeSearchDropdownHMargin - panelTranslateX, 0),
            child: TapRegion(
              groupId: searchTapRegionGroup,
              child: Material(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkSurface
                    : Colors.white,
                elevation: 16,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  width: panelW,
                  height: maxH,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showProductsSection) ...[
                        Expanded(
                          child: products.isEmpty
                              ? Center(
                                  child: Text(
                                    'No results found',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 15,
                                    ),
                                  ),
                                )
                              : GridView.builder(
                                  padding: const EdgeInsets.all(12),
                                  physics: const ClampingScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 10,
                                        mainAxisSpacing: 10,
                                        childAspectRatio: 0.78,
                                      ),
                                  itemCount: products.length,
                                  itemBuilder: (context, i) {
                                    return _HomeInspirationCard(
                                      item: products[i],
                                      onBeforeNavigate: onDismiss,
                                    );
                                  },
                                ),
                        ),
                        if (canSeeMore) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primaryGrStart,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: onSeeMore,
                                child: const Text(
                                  'See more',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeInspirationCard extends StatelessWidget {
  const _HomeInspirationCard({
    required this.item,
    required this.onBeforeNavigate,
  });

  final InspirationProduct item;
  final VoidCallback onBeforeNavigate;

  @override
  Widget build(BuildContext context) {
    final preferredImageUri = item.imageUrl.trim().isNotEmpty
        ? item.imageUrl
        : item.fallbackImageUrl.trim().isNotEmpty
        ? item.fallbackImageUrl
        : item.galleryImageUrls
              .map((uri) => uri.trim())
              .firstWhere((uri) => uri.isNotEmpty, orElse: () => '');
    return GestureDetector(
      onTap: () {
        onBeforeNavigate();
        AppRouter.push(
          context,
          AppRouter.homeOwnerInspirationGallery,
          arguments: <String, dynamic>{
            'categoryId': item.categoryId,
            'productId': item.id,
          },
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FirestoreImage(
              uri: preferredImageUri,
              fallbackUri: item.fallbackImageUrl.trim().isEmpty
                  ? null
                  : item.fallbackImageUrl,
              fit: BoxFit.cover,
              fadeInDuration: Duration.zero,
              placeholder: ColoredBox(
                color: Colors.grey.shade300,
                child: Icon(
                  Icons.image_not_supported_outlined,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black54, Colors.transparent],
                  ),
                ),
                child: Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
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

class _ProfileInitialChip extends StatelessWidget {
  const _ProfileInitialChip({
    required this.data,
    required this.displayName,
    required this.photoUrl,
    required this.onOpenProfile,
    required this.alpha,
  });

  final ResponsivePageData data;
  final String displayName;
  final String photoUrl;
  final VoidCallback onOpenProfile;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    final chipColor = _applyScrollAlpha(AppColors.primaryGrStart, alpha);
    final textColor = _applyScrollAlpha(Colors.white, alpha);
    final chipSide = data.sr(40).clamp(36.0, 44.0);
    return RepaintBoundary(
      child: InkWell(
        borderRadius: BorderRadius.circular(chipSide / 2),
        onTap: onOpenProfile,
        child: Container(
          width: chipSide,
          height: chipSide,
          alignment: Alignment.center,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: chipColor, shape: BoxShape.circle),
          child: photoUrl.trim().isNotEmpty
              ? FirestoreImage(
                  uri: photoUrl,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  placeholder: _initialsChild(textColor),
                )
              : _initialsChild(textColor),
        ),
      ),
    );
  }

  Widget _initialsChild(Color textColor) {
    return Center(
      child: Text(
        _initialsForProfileName(displayName),
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w700,
          fontSize: data.sp(12).clamp(11.0, 13.0),
          shadows: const [Shadow(color: Colors.black26, blurRadius: 6)],
        ),
      ),
    );
  }
}

class _HeroWelcomeWithScroll extends StatelessWidget {
  const _HeroWelcomeWithScroll({
    required this.data,
    required this.topInset,
    required this.shrinkOffset,
  });

  final ResponsivePageData data;
  final double topInset;
  final double shrinkOffset;

  @override
  Widget build(BuildContext context) {
    const Color textColor = Colors.white;
    final double textScrollProgress = (shrinkOffset / 100.0).clamp(0.0, 1.0);
    final double shadowOpacity = (1.0 - textScrollProgress) * 0.16;
    final textStyle = TextStyle(
      color: textColor,
      fontFamily: 'AloeveraSans',
      fontWeight: FontWeight.bold,
      fontSize: data.sp(22).clamp(18.0, 24.0),
      shadows: [
        Shadow(
          color: Color.fromRGBO(0, 0, 0, shadowOpacity),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );

    return Positioned(
      left: data.sx(21).clamp(14.0, 24.0),
      right: data.sx(32).clamp(20.0, 36.0),
      top: topInset + data.sy(74).clamp(60.0, 84.0) - 4.0,
      child: RepaintBoundary(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: _HeroTypoSequence(
            style: textStyle,
            animateActive: textScrollProgress < 0.35,
          ),
        ),
      ),
    );
  }
}

class _HeroNavSizedBox extends StatelessWidget {
  const _HeroNavSizedBox({required this.data, required this.topInset});

  final ResponsivePageData data;
  final double topInset;

  static const _promoLine = 'Get starting Discount upto 25%';
  static const _specialOfferAsset =
      'assets/images/hero_magnific_special_offer.png';

  /// Horizontal pill: blur reads through; tint stays subtle for transparency.
  static BoxDecoration _heroPillGlassDecoration(BorderRadius borderRadius) {
    return BoxDecoration(
      borderRadius: borderRadius,
      border: Border.all(color: Colors.white.withValues(alpha: 0.26), width: 1),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.07),
          Colors.white.withValues(alpha: 0.02),
        ],
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final navHeight = homeOwnerNavBarContentHeight(data.sy);
    final horizontal = data.sx(20).clamp(16.0, 32.0);
    final barRadius = data.sr(28).clamp(22.0, 34.0);
    // Linked width/height square; 4px smaller than the computed glass tile.
    final squareSideBase = (navHeight + data.sy(30).clamp(22.0, 42.0)).clamp(
      navHeight + 20.0,
      130.0,
    );
    final squareSide = (squareSideBase - 4).clamp(navHeight + 16.0, 126.0);
    final squareGap = data.sx(8).clamp(4.0, 10.0);
    final frostBorderRadius = BorderRadius.all(Radius.circular(barRadius));
    final textPadLeft = data.sx(12).clamp(8.0, 16.0);
    final textPadRight = squareSide + squareGap;
    final promoFontSize = data.sp(21).clamp(17.0, 26.0);
    final promoLineHeight = 1.15;
    final pillVerticalPad = data.sy(4).clamp(2.0, 6.0);
    final badgePastRight = data.sx(38).clamp(26.0, 58.0);
    final badgePastBottom = data.sy(38).clamp(28.0, 58.0);

    return Positioned(
      left: horizontal,
      right: horizontal,
      top:
          topInset +
          data.sy(74).clamp(60.0, 84.0) +
          data.sy(84).clamp(68.0, 104.0) -
          data.sy(38).clamp(28.0, 52.0) -
          (squareSide - navHeight),
      child: RepaintBoundary(
        child: SizedBox(
          height: squareSide,
          width: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: navHeight,
                child: ClipRRect(
                  borderRadius: frostBorderRadius,
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: DecoratedBox(
                      decoration: _heroPillGlassDecoration(frostBorderRadius),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          textPadLeft,
                          pillVerticalPad,
                          textPadRight,
                          pillVerticalPad,
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final textHeight = max(
                              0.0,
                              navHeight - pillVerticalPad * 2,
                            );
                            return SizedBox(
                              height: textHeight,
                              width: constraints.maxWidth,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: constraints.maxWidth,
                                    ),
                                    child: Text(
                                      _promoLine,
                                      maxLines: 2,
                                      softWrap: true,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: promoFontSize,
                                        height: promoLineHeight,
                                        shadows: const [
                                          Shadow(
                                            color: Color.fromRGBO(
                                              0,
                                              0,
                                              0,
                                              0.55,
                                            ),
                                            blurRadius: 10,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -badgePastRight,
                bottom: -badgePastBottom,
                width: squareSide,
                height: squareSide,
                child: Transform.scale(
                  scale: 1.48,
                  alignment: Alignment.bottomRight,
                  filterQuality: FilterQuality.high,
                  child: Image.asset(
                    _specialOfferAsset,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomRight,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lightweight looping typo sequence for the home hero.
///
/// Sequence:
/// 1) Welcome 👋🏻 (hand tilts twice)
/// 2) No. 1 Platform for your designs
/// 3) Get Smart, Get Estimates
///
/// Kept intentionally cheap: one controller + small text subtree rebuild.
class _HeroTypoSequence extends StatefulWidget {
  const _HeroTypoSequence({required this.style, required this.animateActive});

  final TextStyle style;
  final bool animateActive;

  @override
  State<_HeroTypoSequence> createState() => _HeroTypoSequenceState();
}

class _HeroTypoSequenceState extends State<_HeroTypoSequence>
    with SingleTickerProviderStateMixin {
  static const _charStepMs = 34;
  static const _pauseMs = 950;
  static const _welcomeWaveMs = 850;
  static const _emoji = '👋🏻';

  static const _line2 = 'No. 1 Platform for your designs';
  static const _line3 = 'Get Smart, Get Estimates';

  late final AnimationController _controller;
  late final int _welcomeChars;
  late final int _line2Chars;
  late final int _line3Chars;
  late final int _cycleMs;

  @override
  void initState() {
    super.initState();
    _welcomeChars = 'Welcome '.length;
    _line2Chars = _line2.length;
    _line3Chars = _line3.length;
    _cycleMs =
        (_welcomeChars * _charStepMs) +
        _welcomeWaveMs +
        _pauseMs +
        (_line2Chars * _charStepMs) +
        _pauseMs +
        (_line3Chars * _charStepMs) +
        _pauseMs;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _cycleMs),
    );
    _syncAnimationState();
  }

  @override
  void didUpdateWidget(covariant _HeroTypoSequence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animateActive == widget.animateActive) return;
    _syncAnimationState();
  }

  void _syncAnimationState() {
    if (widget.animateActive) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
      return;
    }
    _controller.stop(canceled: false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _takePrefix(String source, int count) =>
      source.substring(0, count.clamp(0, source.length));

  @override
  Widget build(BuildContext context) {
    if (!widget.animateActive) {
      return Text(_line3, maxLines: 2, softWrap: true, style: widget.style);
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final elapsedMs = (_controller.value * _cycleMs).round();
        final welcomeTypingEnd = _welcomeChars * _charStepMs;
        final welcomeWaveEnd = welcomeTypingEnd + _welcomeWaveMs;
        final welcomePauseEnd = welcomeWaveEnd + _pauseMs;
        final line2TypingEnd = welcomePauseEnd + (_line2Chars * _charStepMs);
        final line2PauseEnd = line2TypingEnd + _pauseMs;
        if (elapsedMs <= welcomePauseEnd) {
          final visibleWelcome = (elapsedMs / _charStepMs).ceil().clamp(
            0,
            _welcomeChars,
          );
          final typedWelcome = _takePrefix('Welcome ', visibleWelcome);
          final emojiVisible = visibleWelcome >= _welcomeChars;
          final waveProgress = elapsedMs <= welcomeTypingEnd
              ? 0.0
              : ((elapsedMs - welcomeTypingEnd) / _welcomeWaveMs).clamp(
                  0.0,
                  1.0,
                );
          final waveTurns = 2.0;
          final waveAngle = emojiVisible
              ? (0.36 *
                        sin(waveProgress * waveTurns * pi * 2) *
                        (1 - (waveProgress * 0.35)))
                    .clamp(-0.36, 0.36)
              : 0.0;
          return RichText(
            text: TextSpan(
              style: widget.style,
              children: [
                TextSpan(text: typedWelcome),
                if (emojiVisible)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Transform.rotate(
                      angle: waveAngle,
                      child: Text(_emoji, style: widget.style),
                    ),
                  ),
              ],
            ),
          );
        }

        if (elapsedMs <= line2PauseEnd) {
          final line2Elapsed = (elapsedMs - welcomePauseEnd).clamp(
            0,
            _line2Chars * _charStepMs,
          );
          final visibleLine2 = (line2Elapsed / _charStepMs).ceil().clamp(
            0,
            _line2Chars,
          );
          return Text(_takePrefix(_line2, visibleLine2), style: widget.style);
        }

        final line3Elapsed = (elapsedMs - line2PauseEnd).clamp(
          0,
          _line3Chars * _charStepMs,
        );
        final visibleLine3 = (line3Elapsed / _charStepMs).ceil().clamp(
          0,
          _line3Chars,
        );
        return Text(
          _takePrefix(_line3, visibleLine3),
          maxLines: 2,
          softWrap: true,
          style: widget.style,
        );
      },
    );
  }
}

class _QuickTabs extends StatelessWidget {
  const _QuickTabs({required this.data, required this.onChanged});

  final ResponsivePageData data;
  final Future<void> Function(HomeOwnerCategoryItem) onChanged;

  @override
  Widget build(BuildContext context) {
    final tabsData = HomeOwnerCategoryMap.homeownerMainCategories
        .where(
          (item) =>
              item.id != HomeOwnerCategoryMap.homeThirdRowFurnishing.id &&
              item.id != HomeOwnerCategoryMap.homeThirdRowMarbleTiles.id,
        )
        .toList(growable: false);

    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 3;
        final panelPadding = data.sx(6).clamp(5.0, 10.0);
        final gridGap = data.sx(4).clamp(3.0, 7.0);
        final cellWidth =
            (constraints.maxWidth -
                (panelPadding * 2) -
                (gridGap * (columns - 1))) /
            columns;

        return Padding(
          padding: EdgeInsets.only(top: data.sy(8).clamp(6.0, 12.0)),
          child: Container(
            padding: EdgeInsets.all(panelPadding),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkSurface
                  : const Color(0xFFE9ECEB),
              borderRadius: BorderRadius.circular(
                data.sr(14).clamp(12.0, 18.0),
              ),
            ),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: gridGap,
                mainAxisSpacing: gridGap,
                childAspectRatio: 1,
              ),
              itemCount: tabsData.length,
              itemBuilder: (context, index) {
                final item = tabsData[index];
                final showIcon =
                    (item.svgAsset != null && item.svgAsset!.isNotEmpty) ||
                    item.pngAsset != null;
                return RepaintBoundary(
                  key: ValueKey<String>('quick_tab_${item.id}'),
                  child: _TabChip(
                    data: data,
                    cellSide: cellWidth,
                    categoryId: item.id,
                    label: item.label,
                    svgAsset: item.svgAsset ?? '',
                    pngAsset: item.pngAsset,
                    preserveSvgColors: item.preserveSvgColors,
                    tabIconScale: item.tabIconScale,
                    showIcon: showIcon,
                    compact: true,
                    onTap: () async {
                      await onChanged(item);
                    },
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _HomeFeatureCardsRow extends StatelessWidget {
  const _HomeFeatureCardsRow({required this.data});

  final ResponsivePageData data;

  Future<void> _showComingSoon(BuildContext context, String title) {
    return AppMessagePopup.showFromBottom(
      context,
      title: title,
      message: 'Coming soon.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _HomeTexturedFeatureCard(
            data: data,
            title: 'Build Boards',
            subtitle: 'One place for whole project',
            imageAsset: 'assets/images/home_owner_build_boards_icon.png',
            imageSize: 76,
            imageTopOffset: -31,
            onTap: () =>
                AppRouter.push(context, AppRouter.homeOwnerBuildBoards),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF07172E), Color(0xFF12355F)],
            ),
          ),
        ),
        SizedBox(width: data.sx(10)),
        Expanded(
          child: _HomeTexturedFeatureCard(
            data: data,
            title: 'House Vetting',
            subtitle: 'Inspection to assure quality delivered',
            imageAsset: 'assets/images/home_owner_house_vetting_icon.png',
            imageSize: 92,
            imageTopOffset: -37,
            onTap: () => _showComingSoon(context, 'House Vetting'),
            gradient: AppColors.primaryGrGradient,
          ),
        ),
      ],
    );
  }
}

class _HomeTexturedFeatureCard extends StatelessWidget {
  const _HomeTexturedFeatureCard({
    required this.data,
    required this.title,
    required this.subtitle,
    required this.gradient,
    this.imageAsset,
    this.imageSize = 68,
    this.imageTopOffset = -28,
    this.onTap,
  });

  final ResponsivePageData data;
  final String title;
  final String subtitle;
  final String? imageAsset;
  final double imageSize;
  final double imageTopOffset;
  final VoidCallback? onTap;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(data.sr(18));
    final cardHeight = data.sy(94).clamp(88.0, 104.0);
    final subtitleFontSize = data.sp(8.8).clamp(7.8, 9.2);
    final subtitleLineHeight = subtitleFontSize * 1.15;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: cardHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: radius,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: radius,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x18000000),
                        blurRadius: 10,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _HomeFeatureTexturePainter(),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: data.sx(13),
                          vertical: data.sy(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Spacer(),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                title,
                                maxLines: 1,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: data.sp(15).clamp(13.0, 15.0),
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(4)),
                            SizedBox(
                              height: subtitleLineHeight * 2,
                              child: Text(
                                subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.84),
                                  fontSize: subtitleFontSize,
                                  fontWeight: FontWeight.w500,
                                  height: 1.15,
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
            if (imageAsset != null)
              Positioned(
                left: data.sx(8),
                top: data.sy(imageTopOffset),
                child: IgnorePointer(
                  child: Image.asset(
                    imageAsset!,
                    width: data.sr(imageSize),
                    height: data.sr(imageSize),
                    cacheWidth:
                        (data.sr(imageSize) *
                                MediaQuery.devicePixelRatioOf(context))
                            .ceil(),
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HomeFeatureTexturePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (double x = -size.height; x < size.width; x += 14) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        linePaint,
      );
    }

    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.10);
    const step = 18.0;
    for (double x = 8; x < size.width; x += step) {
      for (double y = 8; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HomeFeatureTexturePainter oldDelegate) => false;
}

Widget _tabChipSvg({
  required String svgAsset,
  required bool preserveSvgColors,
  required double side,
}) {
  return RepaintBoundary(
    child: EmbeddedSvgPicture.asset(
      svgAsset,
      width: side,
      height: side,
      fit: BoxFit.contain,
    ),
  );
}

/// Extra scale for Ceilings artwork only (legacy sparse art); new asset uses tabIconScale instead.
const double _kCeilingsTabIconPaintBoost = 1.0;

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.data,
    required this.cellSide,
    required this.categoryId,
    required this.label,
    required this.svgAsset,
    this.pngAsset,
    this.preserveSvgColors = false,
    this.tabIconScale = 1.0,
    this.showIcon = true,
    this.compact = false,
    required this.onTap,
  });

  final ResponsivePageData data;

  /// From one [LayoutBuilder] on the quick-tab grid (square cell side length).
  final double cellSide;
  final String categoryId;
  final String label;
  final String svgAsset;
  final String? pngAsset;
  final bool preserveSvgColors;
  final double tabIconScale;
  final bool compact;

  /// When false, the icon stack is omitted and the label uses the full tile height.
  final bool showIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dim = cellSide * 0.97;
    final isTablet = data.width >= 700;
    final topContentInset = compact
        ? (dim * 0.045).clamp(3.0, 5.0)
        : (dim * 0.065).clamp(5.0, 9.0);
    // Vertical budget slightly smaller than the tile so icon+gap+label never
    // exceed the inner box (border / rounding / subpixel layout ≈ 2px), with
    // a top inset so tall category artwork does not kiss the tile edge.
    final v = dim - (topContentInset * 2) - 2;
    final radius = compact
        ? (dim * 0.12).clamp(8.0, 12.0)
        : (dim * 0.14).clamp(12.0, 22.0);
    final baseIconSide = compact
        ? isTablet
              ? (dim * 0.68).clamp(64.0, 112.0)
              : (dim * 0.64).clamp(48.0, 76.0)
        : (dim * 0.56).clamp(42.0, 88.0);
    // Same icon slot for every tile so rows line up; must be >= largest tabIconScale.
    const maxTabIconScale = 1.48;
    final labelGap = showIcon
        ? compact
              ? 1.0
              : (dim * 0.028).clamp(2.0, 5.0)
        : 0.0;
    final minLabelSlot = compact
        ? isTablet
              ? (dim * 0.20).clamp(26.0, 34.0)
              : (dim * 0.28).clamp(22.0, 30.0)
        : (dim * 0.28).clamp(36.0, 56.0);
    var iconSlotSize = showIcon
        ? compact
              ? isTablet
                    ? (baseIconSide * maxTabIconScale).clamp(70.0, 126.0)
                    : (baseIconSide * maxTabIconScale).clamp(48.0, 82.0)
              : (baseIconSide * maxTabIconScale).clamp(52.0, 118.0)
        : 0.0;
    final maxIconSlot = v - labelGap - minLabelSlot;
    if (showIcon && iconSlotSize > maxIconSlot) {
      iconSlotSize = max(0.0, maxIconSlot);
    }
    final labelSlotHeight = showIcon ? v - iconSlotSize - labelGap : v;
    final iconDrawSize = showIcon
        ? compact
              ? isTablet
                    ? (baseIconSide * tabIconScale).clamp(64.0, 122.0)
                    : (baseIconSide * tabIconScale).clamp(48.0, 92.0)
              : (baseIconSide * tabIconScale).clamp(48.0, 118.0)
        : 0.0;
    final iconInnerSize = showIcon ? min(iconDrawSize, iconSlotSize) : 0.0;
    final fontSize = compact
        ? (dim * 0.105).clamp(8.0, 10.0)
        : (dim * 0.102).clamp(9.0, 14.0);
    final ceilingsPaintBoost = categoryId == 'ceilings'
        ? _kCeilingsTabIconPaintBoost
        : 1.0;
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final iconPx = (iconInnerSize * dpr).round().clamp(64, 768);
    Widget tabIconGraphic() {
      if (!showIcon) return const SizedBox.shrink();
      return pngAsset != null
          ? Image.asset(
              pngAsset!,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              isAntiAlias: true,
              cacheWidth: iconPx,
              cacheHeight: iconPx,
              color: null,
              colorBlendMode: null,
              errorBuilder: (context, error, stackTrace) {
                return _tabChipSvg(
                  svgAsset: svgAsset,
                  preserveSvgColors: true,
                  side: iconInnerSize,
                );
              },
            )
          : _tabChipSvg(
              svgAsset: svgAsset,
              preserveSvgColors: preserveSvgColors,
              side: iconInnerSize,
            );
    }

    final iconGraphicStack = SizedBox(
      width: iconInnerSize,
      height: iconInnerSize,
      child: Center(child: tabIconGraphic()),
    );

    final iconArea = showIcon
        ? SizedBox(
            width: dim,
            height: iconSlotSize,
            child: ClipRect(
              child: Center(
                child: ceilingsPaintBoost != 1.0
                    ? Transform.scale(
                        scale: ceilingsPaintBoost,
                        alignment: Alignment.center,
                        child: iconGraphicStack,
                      )
                    : iconGraphicStack,
              ),
            ),
          )
        : const SizedBox.shrink();
    final alignedIconArea = compact && categoryId == 'room_door'
        ? Transform.translate(offset: const Offset(0, 2), child: iconArea)
        : iconArea;

    final labelBlock = SizedBox(
      height: labelSlotHeight,
      width: dim,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: dim * 0.03),
        child: ClipRect(
          child: Align(
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 3,
              softWrap: true,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToLastDescent: false,
              ),
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF202020)
                    : const Color(0xFF202020),
                fontSize: fontSize,
                fontWeight: FontWeight.w400,
                height: 1.06,
              ),
            ),
          ),
        ),
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Center(
          child: Container(
            width: dim,
            height: dim,
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFFE9ECEB)
                  : compact
                  ? const Color(0xFFF8FAF9)
                  : const Color(0xFFF0F5F3),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkBorder
                    : const Color(0xFFE0E3E1),
              ),
              // Small blur: large shadows repaint expensively with the sliver.
              boxShadow: compact
                  ? null
                  : const [
                      BoxShadow(
                        color: Color(0x12000000),
                        blurRadius: 3,
                        offset: Offset(0, 2),
                      ),
                    ],
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: topContentInset),
              child: Align(
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    alignedIconArea,
                    if (showIcon) SizedBox(height: labelGap),
                    labelBlock,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EstimatorCard extends StatefulWidget {
  const _EstimatorCard({
    required this.data,
    required this.isTablet,
    required this.galleryButtonHorizontalPadding,
    required this.homeListIsScrolling,
    required this.dashboardSupport,
  });

  final ResponsivePageData data;
  final bool isTablet;

  /// Keeps “Inspiration Gallery” inset while the image carousel is edge-to-edge.
  final double galleryButtonHorizontalPadding;

  /// When true, pauses the carousel auto-advance [Timer] (home list is scrolling).
  final ValueNotifier<bool> homeListIsScrolling;
  final HomeownerDashboardSupport dashboardSupport;

  @override
  State<_EstimatorCard> createState() => _EstimatorCardState();
}

class _EstimatorCardState extends State<_EstimatorCard>
    with WidgetsBindingObserver {
  static const int _carouselPrefetchCount = 2;

  late PageController _pageController;
  Timer? _timer;
  int _currentIndex = 0;
  List<String> _slides = const [];
  List<HomeownerInspirationCarouselItem> _carouselItems = const [];
  bool _galleryLoading = true;
  bool _carouselBatchLoading = false;
  bool _carouselHasMore = false;
  String _carouselCursor = '';
  int _carouselTotalCount = 0;
  String _lastCarouselWarmupSignature = '';

  void _warmUpcomingCarouselImages({int? fromIndex}) {
    if (!mounted || _slides.isEmpty) return;
    final startIndex = ((fromIndex ?? _currentIndex) + 1).clamp(
      0,
      _slides.length,
    );
    final urls = _slides
        .skip(startIndex)
        .where((url) => url.trim().isNotEmpty)
        .take(_carouselPrefetchCount)
        .toList(growable: false);
    if (urls.isEmpty) return;
    final signature = '$startIndex|${urls.join('|')}';
    if (signature == _lastCarouselWarmupSignature) return;
    _lastCarouselWarmupSignature = signature;
    unawaited(
      warmInspirationGalleryUris(
        context,
        urls,
        limit: _carouselPrefetchCount,
        logicalTileSize: 220,
      ),
    );
  }

  void _onHomeListScrollActivity() {
    if (!mounted) return;
    if (widget.homeListIsScrolling.value) {
      _timer?.cancel();
    } else {
      _configureAutoSlide();
    }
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
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _timer?.cancel();
    } else if (state == AppLifecycleState.resumed) {
      _configureAutoSlide();
    }
  }

  Future<void> _loadRandomGallerySlides() async {
    try {
      final page = await fetchHomeownerInspirationCarouselPage();
      final items = page.items;
      final urls = items
          .map((item) => item.imageUrl)
          .where((url) => url.isNotEmpty)
          .toList(growable: false);

      if (!mounted) return;
      if (urls.isEmpty) {
        setState(() {
          _slides = const [];
          _carouselItems = const [];
          _galleryLoading = false;
        });
        return;
      }

      setState(() {
        _slides = urls;
        _carouselItems = items;
        _currentIndex = 0;
        _galleryLoading = false;
        _carouselCursor = page.nextCursor;
        _carouselHasMore = page.hasMore;
        _carouselTotalCount = page.totalCount;
      });
      _configureAutoSlide();
      _warmUpcomingCarouselImages(fromIndex: 0);
    } catch (e, st) {
      HomeownerLogger.error(
        'shell_home_carousel_load_error',
        <String, Object?>{
          'feature': 'shell',
          'route': AppRouter.homeOwnerInterface,
          'traceId': HomeownerLogger.activeTraceId,
          'operation': 'loadInspirationGalleryCarousel',
          'errorType': e.runtimeType.toString(),
        },
        error: e,
        stackTrace: st,
      );
      if (mounted) {
        setState(() {
          _slides = const [];
          _carouselItems = const [];
          _galleryLoading = false;
        });
      }
    }
  }

  Future<void> _loadNextCarouselBatch() async {
    if (_carouselBatchLoading || !_carouselHasMore) return;
    setState(() => _carouselBatchLoading = true);
    try {
      final page = await fetchHomeownerInspirationCarouselPage(
        cursor: _carouselCursor,
      );
      if (!mounted) return;
      final existingIds = _carouselItems.map((item) => item.id).toSet();
      final additions = page.items
          .where((item) => existingIds.add(item.id))
          .toList(growable: false);
      setState(() {
        _carouselItems = [..._carouselItems, ...additions];
        _slides = _carouselItems.map((item) => item.imageUrl).toList();
        _carouselCursor = page.nextCursor;
        _carouselHasMore = page.hasMore;
        _carouselTotalCount = page.totalCount;
        _carouselBatchLoading = false;
      });
      _warmUpcomingCarouselImages();
      _configureAutoSlide();
    } catch (_) {
      if (mounted) setState(() => _carouselBatchLoading = false);
    }
  }

  @override
  void didUpdateWidget(covariant _EstimatorCard oldWidget) {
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
      if (_pageController.hasClients) {
        final nextPage = _currentIndex + 1;
        if (nextPage >= _carouselItems.length) {
          unawaited(_loadNextCarouselBatch());
          return;
        }
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeInOutQuart,
        );
      }
    });
  }

  @override
  void dispose() {
    widget.homeListIsScrolling.removeListener(_onHomeListScrollActivity);
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    // Height scales with full-width carousel (~15:9 phone, similar balance on tablet).
    final carouselH = widget.isTablet
        ? (data.width * 0.36).clamp(300.0, 440.0)
        : (data.width * 0.62).clamp(232.0, 300.0);
    final gapBelowCarousel = data.sy(12);
    final verifiedGap = data.sy(20).clamp(16.0, 24.0);
    final verifiedSectionH = data.sy(190).clamp(170.0, 214.0);
    final cardW = (data.width - 2 * widget.galleryButtonHorizontalPadding)
        .clamp(1.0, double.infinity);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: widget.galleryButtonHorizontalPadding,
          ),
          child: RepaintBoundary(
            child: SizedBox(
              height: carouselH,
              child: _galleryLoading || _slides.isEmpty
                  ? _buildCarouselLoadingPreview(data, carouselH)
                  : Stack(
                      alignment: Alignment.center,
                      children: [
                        PageView.builder(
                          controller: _pageController,
                          // Same physics as the main list so vertical scroll isn’t fighting this page view.
                          physics: const ClampingScrollPhysics(),
                          onPageChanged: (index) {
                            setState(() => _currentIndex = index);
                            if (index >= _carouselItems.length - 3) {
                              unawaited(_loadNextCarouselBatch());
                            }
                            _warmUpcomingCarouselImages(fromIndex: index);
                            _configureAutoSlide();
                          },
                          itemCount: _carouselTotalCount,
                          // One card per page; keep builder light for scroll and timer updates.
                          itemBuilder: (context, index) {
                            if (index >= _carouselItems.length) {
                              return _buildCarouselLoadingPreview(
                                data,
                                carouselH,
                              );
                            }
                            final carouselItem = _carouselItems[index];
                            return RepaintBoundary(
                              child: _buildCarouselCard(
                                data,
                                carouselItem.imageUrl,
                                carouselItem: carouselItem,
                                cardWidth: cardW,
                                cardHeight: carouselH,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
            ),
          ),
        ),
        SizedBox(height: gapBelowCarousel),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: widget.galleryButtonHorizontalPadding,
          ),
          child: _buildCalculateButton(context, data),
        ),
        SizedBox(height: verifiedGap),
        _VerifiedFabricatorsSection(
          data: data,
          height: verifiedSectionH,
          horizontalPadding: widget.galleryButtonHorizontalPadding,
          dashboardSupport: widget.dashboardSupport,
        ),
        SizedBox(height: verifiedGap),
        _VerifiedArchitectsSection(
          data: data,
          height: verifiedSectionH,
          horizontalPadding: widget.galleryButtonHorizontalPadding,
          dashboardSupport: widget.dashboardSupport,
        ),
        const SizedBox(height: _kEstimatorCardBottomGapPx),
      ],
    );
  }

  Widget _buildCarouselCard(
    ResponsivePageData data,
    String imageAsset, {
    HomeownerInspirationCarouselItem? carouselItem,
    required double cardWidth,
    required double cardHeight,
  }) {
    return _CarouselCardItem(
      data: data,
      imageAsset: imageAsset,
      cardWidth: cardWidth,
      cardHeight: cardHeight,
      onDoubleTap: carouselItem == null
          ? null
          : () => _openCarouselGalleryItem(context, carouselItem),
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

  void _openCarouselGalleryItem(
    BuildContext context,
    HomeownerInspirationCarouselItem item,
  ) {
    AppRouter.push(
      context,
      AppRouter.homeOwnerInspirationProductDetails,
      arguments: {
        'designId': item.id,
        'productId': item.productId,
        'title': item.title,
        'previewImageUrl': item.imageUrl,
        'fallbackImageUrl': item.fallbackImageUrl,
        'galleryImageUrls': item.galleryImageUrls,
        'architectureImageKinds': item.architectureImageKinds,
        'architectureLayoutLocked': item.architectureLayoutLocked,
        'description': item.description,
        'displayTags': item.displayTags,
        'hideProductActions': true,
        'forceGalleryBackRoute': true,
        'galleryExitRoute': AppRouter.homeOwnerInterface,
      },
    );
  }

  Widget _buildCalculateButton(BuildContext context, ResponsivePageData data) {
    return InkWell(
      onTap: () {
        AppRouter.push(context, AppRouter.homeOwnerInspirationGallery);
      },
      borderRadius: BorderRadius.circular(data.sr(10)),
      child: Container(
        height: data.sy(40).clamp(36.0, 44.0),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGrGradient,
          borderRadius: BorderRadius.circular(data.sr(10)),
          // Small shadow on the main CTA; heavy blurs stutter a bit on some devices.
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
            SizedBox(
              width: data.sr(20).clamp(18.0, 22.0),
              height: data.sr(20).clamp(18.0, 22.0),
              child: EmbeddedSvgPicture.asset(
                'assets/images/inspiration_gallery_button_icon.svg',
                fit: BoxFit.contain,
                alignment: Alignment.center,
                allowDrawingOutsideViewBox: true,
              ),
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
    );
  }
}

class _VerifiedFabricatorsSection extends StatefulWidget {
  const _VerifiedFabricatorsSection({
    required this.data,
    required this.height,
    required this.horizontalPadding,
    required this.dashboardSupport,
  });

  final ResponsivePageData data;
  final double height;
  final double horizontalPadding;
  final HomeownerDashboardSupport dashboardSupport;

  @override
  State<_VerifiedFabricatorsSection> createState() =>
      _VerifiedFabricatorsSectionState();
}

class _VerifiedFabricatorsSectionState
    extends State<_VerifiedFabricatorsSection>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  Timer? _autoAdvanceTimer;
  late Stream<List<HomeownerVerifiedFabricatorRecord>> _fabricatorsStream;
  DateTime _lastManualScrollAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _autoAdvanceEnabled = false;

  ResponsivePageData get data => widget.data;
  double get height => widget.height;
  double get horizontalPadding => widget.horizontalPadding;
  HomeownerDashboardSupport get dashboardSupport => widget.dashboardSupport;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fabricatorsStream = dashboardSupport.watchVerifiedFabricators();
    _startAutoAdvance();
  }

  @override
  void didUpdateWidget(covariant _VerifiedFabricatorsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dashboardSupport != widget.dashboardSupport) {
      _fabricatorsStream = dashboardSupport.watchVerifiedFabricators();
    }
  }

  void _startAutoAdvance() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_autoAdvanceEnabled || !_scrollController.hasClients) return;
      if (DateTime.now().difference(_lastManualScrollAt) <
          const Duration(seconds: 3)) {
        return;
      }
      final position = _scrollController.position;
      if (position.maxScrollExtent <= 1) return;
      if (position.pixels >= position.maxScrollExtent - 1) {
        _scrollController.jumpTo(0);
        return;
      }
      final step = (data.width * 0.4).clamp(112.0, 190.0);
      unawaited(
        _scrollController.animateTo(
          min(position.pixels + step, position.maxScrollExtent),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  void _setAutoAdvanceEnabled(bool enabled) {
    if (_autoAdvanceEnabled == enabled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _autoAdvanceEnabled = enabled;
    });
  }

  bool _trackManualScroll(ScrollNotification notification) {
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _lastManualScrollAt = DateTime.now();
    } else if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      _lastManualScrollAt = DateTime.now();
    } else if (notification is ScrollEndNotification) {
      _lastManualScrollAt = DateTime.now();
    }
    return false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startAutoAdvance();
    } else {
      _autoAdvanceTimer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoAdvanceTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titleH = data.sy(24).clamp(22.0, 28.0);
    final gap = data.sy(10).clamp(8.0, 12.0);
    final cardGap = data.sx(10).clamp(8.0, 12.0);
    final heightDrivenSide = height - titleH - gap;
    final visibleRowWidth = (data.width - horizontalPadding).clamp(
      1.0,
      double.infinity,
    );
    final widthDrivenSide = (visibleRowWidth - (cardGap * 2)) / 2.5;
    final cardSide = min(heightDrivenSide, widthDrivenSide).clamp(104.0, 178.0);
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: SizedBox(
              height: titleH,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Fabricators',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkText
                            : const Color(0xFF111827),
                        fontSize: data.sp(18).clamp(16.0, 19.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => AppRouter.push(
                      context,
                      AppRouter.homeOwnerVerifiedFabricators,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints.tightFor(
                      width: titleH,
                      height: titleH,
                    ),
                    tooltip: 'View all verified fabricators',
                    icon: Icon(
                      Icons.arrow_forward_rounded,
                      size: data.sr(20).clamp(18.0, 22.0),
                      color: AppColors.primaryGrStart,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: gap),
          Expanded(
            child: StreamBuilder<List<HomeownerVerifiedFabricatorRecord>>(
              stream: _fabricatorsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _VerifiedFabricatorsLoadingRow(
                    data: data,
                    cardSide: cardSide,
                    horizontalPadding: horizontalPadding,
                  );
                }
                final records =
                    snapshot.data ??
                    const <HomeownerVerifiedFabricatorRecord>[];
                _setAutoAdvanceEnabled(records.length > 2);
                if (records.isEmpty) {
                  return _VerifiedFabricatorsEmptyState(
                    data: data,
                    horizontalPadding: horizontalPadding,
                    message: snapshot.hasError
                        ? 'Verified fabricators are unavailable right now.'
                        : 'Verified fabricators will appear here soon.',
                  );
                }
                return Directionality(
                  textDirection: TextDirection.ltr,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _trackManualScroll,
                    child: ListView.separated(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                      ),
                      itemCount: records.length,
                      separatorBuilder: (_, _) => SizedBox(width: cardGap),
                      itemBuilder: (context, index) {
                        return _VerifiedFabricatorCard(
                          data: data,
                          fabricator: records[index],
                          side: cardSide,
                          onTap: () {
                            AppRouter.push(
                              context,
                              AppRouter.homeOwnerFabricatorProfile,
                              arguments: {
                                'vendorId': records[index].vendorId,
                                'vendorName': records[index].name,
                                'companyName': records[index].companyName,
                                'avatarUrl': records[index].avatarUrl,
                                'openStoryOnLoad': true,
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedFabricatorsLoadingRow extends StatelessWidget {
  const _VerifiedFabricatorsLoadingRow({
    required this.data,
    required this.cardSide,
    required this.horizontalPadding,
  });

  final ResponsivePageData data;
  final double cardSide;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      itemCount: 3,
      separatorBuilder: (_, _) => SizedBox(width: data.sx(10).clamp(8.0, 12.0)),
      itemBuilder: (context, index) {
        return Container(
          width: cardSide,
          height: cardSide,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F5F3),
            borderRadius: BorderRadius.circular(data.sr(18).clamp(16.0, 22.0)),
            border: Border.all(color: const Color(0xFFE0E3E1)),
          ),
        );
      },
    );
  }
}

class _VerifiedArchitectsSection extends StatefulWidget {
  const _VerifiedArchitectsSection({
    required this.data,
    required this.height,
    required this.horizontalPadding,
    required this.dashboardSupport,
  });

  final ResponsivePageData data;
  final double height;
  final double horizontalPadding;
  final HomeownerDashboardSupport dashboardSupport;

  @override
  State<_VerifiedArchitectsSection> createState() =>
      _VerifiedArchitectsSectionState();
}

class _VerifiedArchitectsSectionState
    extends State<_VerifiedArchitectsSection> {
  late Stream<List<HomeownerVerifiedArchitectRecord>> _architectsStream;

  ResponsivePageData get data => widget.data;
  double get height => widget.height;
  double get horizontalPadding => widget.horizontalPadding;

  @override
  void initState() {
    super.initState();
    _architectsStream = widget.dashboardSupport.watchVerifiedArchitects();
  }

  @override
  void didUpdateWidget(covariant _VerifiedArchitectsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dashboardSupport != widget.dashboardSupport) {
      _architectsStream = widget.dashboardSupport.watchVerifiedArchitects();
    }
  }

  @override
  Widget build(BuildContext context) {
    final titleH = data.sy(24).clamp(22.0, 28.0);
    final gap = data.sy(10).clamp(8.0, 12.0);
    final cardGap = data.sx(10).clamp(8.0, 12.0);
    final cardSide = min(
      height - titleH - gap,
      (data.width - horizontalPadding - cardGap * 2) / 2.5,
    ).clamp(104.0, 178.0);
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: SizedBox(
              height: titleH,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Designers',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkText
                            : const Color(0xFF111827),
                        fontSize: data.sp(18).clamp(16.0, 19.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () =>
                        AppRouter.push(context, AppRouter.homeOwnerDesigners),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints.tightFor(
                      width: titleH,
                      height: titleH,
                    ),
                    tooltip: 'View all designers',
                    icon: Icon(
                      Icons.arrow_forward_rounded,
                      size: data.sr(20).clamp(18.0, 22.0),
                      color: AppColors.primaryGrStart,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: gap),
          Expanded(
            child: StreamBuilder<List<HomeownerVerifiedArchitectRecord>>(
              stream: _architectsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    itemCount: 3,
                    separatorBuilder: (_, _) => SizedBox(width: cardGap),
                    itemBuilder: (_, _) => Container(
                      width: cardSide,
                      height: cardSide,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F5F3),
                        borderRadius: BorderRadius.circular(data.sr(20)),
                        border: Border.all(color: const Color(0xFFE0E3E1)),
                      ),
                    ),
                  );
                }
                final records =
                    snapshot.data ?? const <HomeownerVerifiedArchitectRecord>[];
                if (records.isEmpty) {
                  return Container(
                    margin: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F5F3),
                      borderRadius: BorderRadius.circular(data.sr(18)),
                      border: Border.all(color: const Color(0xFFE0E3E1)),
                    ),
                    child: Center(
                      child: Text(
                        snapshot.hasError
                            ? 'Verified designers are unavailable right now.'
                            : 'Verified designers will appear here soon.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFF647067),
                          fontSize: data.sp(13).clamp(12.0, 14.0),
                        ),
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  itemCount: records.length,
                  separatorBuilder: (_, _) => SizedBox(width: cardGap),
                  itemBuilder: (context, index) {
                    final architect = records[index];
                    return _VerifiedArchitectCard(
                      data: data,
                      architect: architect,
                      side: cardSide,
                      onTap: () => AppRouter.push(
                        context,
                        AppRouter.homeOwnerArchitectProfile,
                        arguments: {
                          'architectUid': architect.architectUid,
                          'architectName': architect.name,
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedArchitectCard extends StatelessWidget {
  const _VerifiedArchitectCard({
    required this.data,
    required this.architect,
    required this.side,
    required this.onTap,
  });

  final ResponsivePageData data;
  final HomeownerVerifiedArchitectRecord architect;
  final double side;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(20).clamp(16.0, 24.0);
    final imageSize = (side * MediaQuery.devicePixelRatioOf(context)).round();
    return Semantics(
      button: true,
      label: 'View ${architect.name} designer profile',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: Ink(
            width: side,
            height: side,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: const Color(0xFFE0E3E1)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FirestoreImage(
                    uri: architect.avatarUrl,
                    fit: BoxFit.cover,
                    width: side,
                    height: side,
                    memCacheWidth: imageSize,
                    memCacheHeight: imageSize,
                    placeholder: _FabricatorAvatarFallback(
                      name: architect.name,
                      fontSize: data.sp(34).clamp(26.0, 38.0),
                    ),
                    progressPlaceholder: const ColoredBox(
                      color: Color(0xFFE9EFEC),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x05000000),
                          Color(0x05000000),
                          Color(0x99000000),
                        ],
                        stops: [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: data.sx(10).clamp(8.0, 12.0),
                    right: data.sx(10).clamp(8.0, 12.0),
                    bottom: data.sy(10).clamp(8.0, 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                architect.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: data.sp(13).clamp(12.0, 14.0),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            SizedBox(width: data.sx(4).clamp(3.0, 5.0)),
                            const Icon(
                              Icons.verified_rounded,
                              size: 15,
                              color: Color(0xFF37D67A),
                            ),
                          ],
                        ),
                        SizedBox(height: data.sy(2).clamp(1.0, 3.0)),
                        Text(
                          architect.role,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xFFE8F0EA),
                            fontSize: data.sp(10).clamp(9.0, 11.0),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: data.sy(8).clamp(6.0, 9.0)),
                        Align(
                          alignment: Alignment.centerRight,
                          child: _ArchitectProfileButton(
                            data: data,
                            architect: architect,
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
      ),
    );
  }
}

class _ArchitectProfileButton extends StatelessWidget {
  const _ArchitectProfileButton({required this.data, required this.architect});

  final ResponsivePageData data;
  final HomeownerVerifiedArchitectRecord architect;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => AppRouter.push(
          context,
          AppRouter.homeOwnerArchitectProfile,
          arguments: {
            'architectUid': architect.architectUid,
            'architectName': architect.name,
            'avatarUrl': architect.avatarUrl,
          },
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(10).clamp(8.0, 12.0),
            vertical: data.sy(6).clamp(5.0, 7.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_rounded,
                size: data.sr(14).clamp(13.0, 15.0),
                color: const Color(0xFF111827),
              ),
              SizedBox(width: data.sx(4).clamp(3.0, 5.0)),
              Text(
                'Profile',
                style: TextStyle(
                  color: const Color(0xFF111827),
                  fontSize: data.sp(10).clamp(9.0, 11.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerifiedFabricatorsEmptyState extends StatelessWidget {
  const _VerifiedFabricatorsEmptyState({
    required this.data,
    required this.horizontalPadding,
    required this.message,
  });

  final ResponsivePageData data;
  final double horizontalPadding;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F5F3),
          borderRadius: BorderRadius.circular(data.sr(18).clamp(16.0, 22.0)),
          border: Border.all(color: const Color(0xFFE0E3E1)),
        ),
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
            child: Text(
              message,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: const Color(0xFF647067),
                fontSize: data.sp(13).clamp(12.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VerifiedFabricatorCard extends StatelessWidget {
  const _VerifiedFabricatorCard({
    required this.data,
    required this.fabricator,
    required this.side,
    required this.onTap,
  });

  final ResponsivePageData data;
  final HomeownerVerifiedFabricatorRecord fabricator;
  final double side;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(20).clamp(16.0, 24.0);
    final content = _VerifiedFabricatorCardContent(
      data: data,
      fabricator: fabricator,
      side: side,
      radius: radius,
    );
    if (!fabricator.hasActiveStory) {
      return _tappableCard(
        child: Container(
          width: side,
          height: side,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F5F3),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: const Color(0xFFE0E3E1)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: content,
          ),
        ),
      );
    }
    return _tappableCard(
      child: AnimatedStoryRing(
        side: side,
        radius: radius,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius - 4),
          child: content,
        ),
      ),
    );
  }

  Widget _tappableCard({required Widget child}) {
    return Semantics(
      button: true,
      label: 'View ${fabricator.name} status',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(data.sr(20).clamp(16.0, 24.0)),
          onTap: onTap,
          child: child,
        ),
      ),
    );
  }
}

class _VerifiedFabricatorCardContent extends StatelessWidget {
  const _VerifiedFabricatorCardContent({
    required this.data,
    required this.fabricator,
    required this.side,
    required this.radius,
  });

  final ResponsivePageData data;
  final HomeownerVerifiedFabricatorRecord fabricator;
  final double side;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final imageSize = (side * MediaQuery.devicePixelRatioOf(context)).round();
    return Stack(
      fit: StackFit.expand,
      children: [
        FirestoreImage(
          uri: fabricator.avatarUrl,
          fit: BoxFit.cover,
          width: side,
          height: side,
          memCacheWidth: imageSize,
          memCacheHeight: imageSize,
          placeholder: _FabricatorAvatarFallback(
            name: fabricator.name,
            fontSize: data.sp(34).clamp(26.0, 38.0),
          ),
          progressPlaceholder: const ColoredBox(color: Color(0xFFE9EFEC)),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x05000000), Color(0x05000000), Color(0x99000000)],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        ),
        Positioned(
          left: data.sx(10).clamp(8.0, 12.0),
          right: data.sx(10).clamp(8.0, 12.0),
          bottom: data.sy(10).clamp(8.0, 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      fabricator.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(13).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: data.sx(4).clamp(3.0, 5.0)),
                  const Icon(
                    Icons.verified_rounded,
                    size: 15,
                    color: Color(0xFF37D67A),
                  ),
                ],
              ),
              if (fabricator.companyName.isNotEmpty) ...[
                SizedBox(height: data.sy(2).clamp(1.0, 3.0)),
                Text(
                  fabricator.companyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFFE8F0EA),
                    fontSize: data.sp(10).clamp(9.0, 11.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              SizedBox(height: data.sy(8).clamp(6.0, 9.0)),
              Align(
                alignment: Alignment.centerRight,
                child: _FabricatorProfileButton(
                  data: data,
                  fabricator: fabricator,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FabricatorAvatarFallback extends StatelessWidget {
  const _FabricatorAvatarFallback({required this.name, required this.fontSize});

  final String name;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? 'F' : name.trim()[0].toUpperCase();
    return ColoredBox(
      color: const Color(0xFFE7F0EB),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: AppColors.primaryGrStart,
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _FabricatorProfileButton extends StatelessWidget {
  const _FabricatorProfileButton({
    required this.data,
    required this.fabricator,
  });

  final ResponsivePageData data;
  final HomeownerVerifiedFabricatorRecord fabricator;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () {
          AppRouter.push(
            context,
            AppRouter.homeOwnerFabricatorProfile,
            arguments: {
              'vendorId': fabricator.vendorId,
              'vendorName': fabricator.name,
              'companyName': fabricator.companyName,
              'avatarUrl': fabricator.avatarUrl,
            },
          );
        },
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(10).clamp(8.0, 12.0),
            vertical: data.sy(6).clamp(5.0, 7.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_rounded,
                size: data.sr(14).clamp(13.0, 15.0),
                color: const Color(0xFF111827),
              ),
              SizedBox(width: data.sx(4).clamp(3.0, 5.0)),
              Text(
                'Profile',
                style: TextStyle(
                  color: const Color(0xFF111827),
                  fontSize: data.sp(11).clamp(10.0, 12.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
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
    required this.cardWidth,
    required this.cardHeight,
    this.onDoubleTap,
  });

  final ResponsivePageData data;
  final String imageAsset;
  final double cardWidth;
  final double cardHeight;
  final VoidCallback? onDoubleTap;

  static const _loadPlaceholder = ColoredBox(color: Color(0xFFF2F4F3));

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final wPx = (cardWidth * dpr).round().clamp(400, 2048);
    final hPx = (cardHeight * dpr).round().clamp(300, 2048);

    // Hairline border (DPR-based) to avoid a harsh line when scrolling past the tiles.
    return GestureDetector(
      onDoubleTap: onDoubleTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: EdgeInsets.zero,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(data.sr(20)),
          border: Border.all(
            color: const Color(0x1A0F172A),
            width: (1.0 / dpr).clamp(0.5, 1.0),
          ),
          // Light shadow for depth; keep blur small for smoother scrolling.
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EstimateListTile extends StatelessWidget {
  const _EstimateListTile({required this.data, required this.document});

  final ResponsivePageData data;
  final HomeownerSavedEstimateRecord document;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tile = EstimateTileData.fromSnapshot(document, () {
      if (!context.mounted) return;
      final d = document.data;
      AppRouter.push(
        context,
        savedEstimateDetailRoute(d),
        arguments: savedEstimateOpenArguments(
          d,
          firestoreDocId: document.firestoreDocId,
        ),
      );
    });
    return Container(
      padding: EdgeInsets.all(data.sr(13)),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: data.sr(48),
            height: data.sr(48),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Icon(
              tile.useBuildingIcon
                  ? Icons.apartment_outlined
                  : Icons.folder_rounded,
              color: const Color(0xFF4C8F70),
              size: data.sr(22),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tile.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF4A5565),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  tile.dateLabel,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF6A7282),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: tile.onView,
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Container(
              height: data.sy(30).clamp(28.0, 32.0),
              padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                borderRadius: BorderRadius.circular(data.sr(8)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.remove_red_eye_outlined,
                    color: Colors.white,
                    size: data.sr(14),
                  ),
                  SizedBox(width: data.sx(4)),
                  Text(
                    'View',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: data.sp(12).clamp(10.0, 12.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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
  final double alpha;

  /// Injected from the scroll parent (Firestore subscription), not a [StreamBuilder].
  final bool hasUnreadNotifications;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Chat Icon — uses the shared scheme below.
        ListenableBuilder(
          listenable: HomeownerMessagingCenter.instance,
          builder: (context, _) {
            return _headerCircleIcon(
              context,
              icon: Icons.chat_bubble_rounded,
              hasUnread: HomeownerMessagingCenter.instance.chatHeaderUnread,
              onTap: () {
                HomeownerMessagingCenter.instance.clearChatHeaderUnread();
                AppRouter.push(context, AppRouter.homeOwnerChatThreads);
              },
            );
          },
        ),
        SizedBox(width: data.sx(10)),
        _headerCircleIcon(
          context,
          icon: Icons.notifications_rounded,
          hasUnread: hasUnreadNotifications,
          onTap: () => AppRouter.push(context, AppRouter.homeOwnerNotification),
        ),
      ],
    );
  }

  /// Circular header action shared by the chat and notification icons so both
  /// always use the exact same color scheme: a neutral surface circle with a
  /// dark glyph, switching to the primary green gradient + white glyph (with a
  /// red unread dot) when [hasUnread] is true.
  Widget _headerCircleIcon(
    BuildContext context, {
    required IconData icon,
    required bool hasUnread,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = _applyScrollAlpha(
      isDark ? AppColors.darkSurface : Colors.white,
      alpha,
    );
    final circleSize = data.sr(36).clamp(34.0, 38.0);
    final iconSize = data.sr(19).clamp(18.0, 20.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(24)),
      child: Container(
        width: circleSize,
        height: circleSize,
        decoration: BoxDecoration(
          gradient: hasUnread ? AppColors.primaryGrGradient : null,
          color: hasUnread ? null : surfaceColor,
          shape: BoxShape.circle,
        ),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Icon(
              icon,
              color: hasUnread
                  ? _applyScrollAlpha(Colors.white, alpha)
                  : _applyScrollAlpha(
                      isDark ? AppColors.darkText : const Color(0xFF2E2D2D),
                      alpha,
                    ),
              size: iconSize,
            ),
            if (hasUnread)
              Positioned(
                right: data.sr(2),
                top: data.sr(2),
                child: Container(
                  width: data.sr(7).clamp(5.0, 9.0),
                  height: data.sr(7).clamp(5.0, 9.0),
                  decoration: BoxDecoration(
                    color: _applyScrollAlpha(Colors.red, alpha),
                    shape: BoxShape.circle,
                    border: Border.all(color: surfaceColor, width: 1.25),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
