import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/home_owner/home_tab_reselect_scroll.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/home_owner/inspiration_gallery_active_query.dart';
import 'package:app/core/home_owner/homeowner_messaging_center.dart';
import 'package:app/core/navigation/route_to_frame_instrumentation.dart';
import 'package:app/core/home_owner/saved_estimate_navigation.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/presentation/widgets/home_owner_nav_bar_metrics.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/responsive_page.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'
    show
        ValueListenable,
        compute,
        defaultTargetPlatform,
        kIsWeb,
        TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;

/// Background-isolate sort: document ids, newest [updatedAt] first (nulls last).
List<String> _sortSavedEstimateDocIdsByUpdatedAt(
  Map<String, List<dynamic>> payload,
) {
  final ids = List<String>.from(payload['ids']!);
  final millisRaw = List<dynamic>.from(payload['millis']!);
  final millis = millisRaw.map((e) => e as int?).toList();
  final order = List<int>.generate(ids.length, (i) => i);
  order.sort((a, b) {
    final ma = millis[a];
    final mb = millis[b];
    if (ma == null && mb == null) return 0;
    if (ma == null) return 1;
    if (mb == null) return -1;
    return mb.compareTo(ma);
  });
  return [for (final i in order) ids[i]];
}

/// When `false`, the hero promo pill + badge ([_HeroNavSizedBox]) are not built.
const bool _kShowHeroPromoBanner = false;

/// Space below the Inspiration Gallery button before the white tray’s bottom edge.
const double _kEstimatorCardBottomGapPx = 10.0;

/// Same total height as [_EstimatorCard] (carousel + gap + gallery button + bottom gap).
/// Used to reserve space while the heavy body is deferred to after the route transition.
double _homeEstimatorSectionHeight(ResponsivePageData data, bool isTablet) {
  final carouselH = isTablet
      ? (data.width * 0.36).clamp(300.0, 440.0)
      : (data.width * 0.62).clamp(232.0, 300.0);
  final gapBelowCarousel = data.sy(12);
  final buttonH = data.sy(40).clamp(36.0, 44.0);
  return carouselH + gapBelowCarousel + buttonH + _kEstimatorCardBottomGapPx;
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
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    VoidCallback onView,
  ) {
    final d = doc.data();
    final rawTitle = d['title']?.toString() ?? 'Estimate';
    final displayTitle = _titleCaseEstimateTitle(rawTitle);
    final lower = rawTitle.toLowerCase();
    final useBuilding =
        lower.contains('residential') || lower.contains('commercial');
    final ts = d['updatedAt'] as Timestamp?;
    return EstimateTileData(
      designId: d['designId']?.toString() ?? doc.id,
      title: displayTitle,
      dateLabel: formatSavedEstimateListDate(ts),
      useBuildingIcon: useBuilding,
      onView: onView,
    );
  }
}

Future<void> _navigateHomeQuickTab(BuildContext context, int index) async {
  if (index == 0) {
    await Navigator.of(
      context,
    ).pushNamed(AppRouter.homeOwnerLetsCalculateDoorsGate);
  } else if (index == 1) {
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerWindowEstimate);
  } else if (index == 2) {
    await Navigator.of(context).pushNamed(
      AppRouter.homeOwnerSafetyGrills,
      arguments: const {
        'flowKind': 'safetyGrills',
        'flowLabel': 'Railings & Grills',
        'materialType': 'UPVC',
      },
    );
  } else if (index == 3) {
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerWardrobePanels);
  } else if (index == 4) {
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerSpaceDesigner);
  } else if (index == 5) {
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerCeilings);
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
    return RouteToFrameLogScope(
      label: 'HomeOwnerInterfacePage',
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: const Color(0xFFF2F4F3),
        statusBarForegroundColor: Colors.white,
        resizeToAvoidBottomInset: false,
        builder: (context, data) {
          final isTablet = data.width >= 700;
          final contentHorizontalPadding = isTablet
              ? (data.width * 0.06).clamp(24.0, 64.0).toDouble()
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
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _estimatesSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userProfileSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notifSub;
  String? _uid;
  String? _userDocDisplayName;
  bool _notifHasUnread = false;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _sortedEstimates = [];
  bool _estimatesWaiting = false;

  /// Firestore is still the source of truth, but this avoids an empty list flash when
  /// the home tab is re-created (tab dispose) and the same user returns before a new snapshot.
  static List<QueryDocumentSnapshot<Map<String, dynamic>>>?
  _sessionSavedEstimatesCache;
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
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onAuthChanged);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _mountHeavyBodyAfterEntryTransition(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryAttachScrollBusyListener();
    });
    HomeTabReselectScroll.registerHandler(_onHomeTabReselected);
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

  void _onAuthChanged(User? user) {
    final nextUid = user?.uid;
    if (nextUid == _uid) return;
    _estimatesSub?.cancel();
    _estimatesSub = null;
    _userProfileSub?.cancel();
    _userProfileSub = null;
    _notifSub?.cancel();
    _notifSub = null;
    setState(() {
      _uid = nextUid;
      _userDocDisplayName = null;
      _notifHasUnread = false;
      if (nextUid == null) {
        _sessionSavedEstimatesCache = null;
        _sessionSavedEstimatesCacheUid = null;
        _sortedEstimates = [];
        _estimatesWaiting = false;
      } else if (_sessionSavedEstimatesCacheUid == nextUid &&
          _sessionSavedEstimatesCache != null) {
        _sortedEstimates =
            List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
              _sessionSavedEstimatesCache!,
            );
        _estimatesWaiting = false;
      } else {
        _sortedEstimates = [];
        _estimatesWaiting = true;
      }
    });
    if (nextUid == null) return;

    _userProfileSub = FirebaseFirestore.instance
        .collection('users')
        .doc(nextUid)
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            if (!snap.exists) {
              setState(() => _userDocDisplayName = null);
              return;
            }
            final userData = snap.data();
            if (userData == null) {
              setState(() => _userDocDisplayName = null);
              return;
            }
            final n =
                (userData['fullName'] ??
                        userData['name'] ??
                        userData['firstName'])
                    ?.toString();
            setState(
              () => _userDocDisplayName = (n != null && n.trim().isNotEmpty)
                  ? n.trim()
                  : null,
            );
          },
          onError: (Object e) {
            if (mounted) {
              setState(() => _userDocDisplayName = null);
            }
            debugPrint('Home header profile listen error: $e');
          },
        );

    _notifSub = FirebaseFirestore.instance
        .collection('notifications')
        .where('targetUserId', isEqualTo: nextUid)
        .where('isRead', isEqualTo: false)
        .limit(1)
        .snapshots()
        .listen(
          (snap) {
            if (mounted) {
              setState(() => _notifHasUnread = snap.docs.isNotEmpty);
            }
          },
          onError: (Object e) {
            if (mounted) {
              setState(() => _notifHasUnread = false);
            }
            debugPrint('Home header notification listen error: $e');
          },
        );

    _estimatesSub = FirebaseFirestore.instance
        .collection('saved_estimates')
        .where('userId', isEqualTo: nextUid)
        .snapshots()
        .listen(
          (snap) {
            unawaited(_applySavedEstimatesSnapshot(snap));
          },
          onError: (_) {
            if (mounted) setState(() => _estimatesWaiting = false);
          },
        );

    unawaited(
      FirebaseFirestore.instance
          .collection('saved_estimates')
          .where('userId', isEqualTo: nextUid)
          .get()
          .then(
            (s) {
              if (!mounted || _uid != nextUid) return;
              unawaited(_applySavedEstimatesSnapshot(s));
            },
            onError: (Object e) {
              if (!mounted || _uid != nextUid) return;
              debugPrint('saved_estimates get fallback: $e');
            },
          ),
    );
  }

  Future<void> _applySavedEstimatesSnapshot(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) async {
    final raw = snap.docs;
    if (raw.isEmpty) {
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
    final payload = <String, List<dynamic>>{
      'ids': [for (final d in raw) d.id],
      'millis': [
        for (final d in raw)
          (d.data()['updatedAt'] as Timestamp?)?.millisecondsSinceEpoch,
      ],
    };
    final orderedIds = await compute(
      _sortSavedEstimateDocIdsByUpdatedAt,
      payload,
    );
    if (!mounted) return;
    final byId = {for (final d in raw) d.id: d};
    setState(() {
      _sortedEstimates = [for (final id in orderedIds) byId[id]!];
      _estimatesWaiting = false;
      if (_uid != null) {
        _sessionSavedEstimatesCache =
            List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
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
    _authSub?.cancel();
    _estimatesSub?.cancel();
    _userProfileSub?.cancel();
    _notifSub?.cancel();
    super.dispose();
  }

  /// For the profile chip; does not run on the scroll path (parent reads once per frame).
  String _resolvedHeaderProfileName() {
    if (_uid == null) return 'User';
    final fromDoc = _userDocDisplayName;
    if (fromDoc != null && fromDoc.isNotEmpty) return fromDoc;
    final dn = FirebaseAuth.instance.currentUser?.displayName;
    if (dn != null && dn.trim().isNotEmpty) return dn.trim();
    return 'User';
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
      cacheExtent: 500,
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _HeaderDelegate(
            maxHeight: widget.expandedHeight,
            minHeight: widget.collapsedHeight,
            radius: data.sr(24),
            data: data,
            profileDisplayName: _resolvedHeaderProfileName(),
            hasUnreadNotifications: _notifHasUnread,
          ),
        ),
        SliverToBoxAdapter(
          child: Transform.translate(
            offset: Offset(0, -(heroToBodyHairline + trayOverlapUp)),
            child: RepaintBoundary(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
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
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          data.sx(10).clamp(8.0, 14.0),
                          data.sy(22).clamp(16.0, 30.0),
                          data.sx(10).clamp(8.0, 14.0),
                          0,
                        ),
                        child: ScrollBitmapCache(
                          isScrolling: _homeListIsScrolling,
                          child: _QuickTabs(
                            data: data,
                            onChanged: (index) async {
                              if (index != null) {
                                await _navigateHomeQuickTab(context, index);
                              }
                            },
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: data.sy(26)),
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
                                    ),
                                  )
                                : SizedBox(
                                    key: const ValueKey<Object>(
                                      'estimator_placeholder',
                                    ),
                                    height: estH,
                                    child: const ColoredBox(
                                      color: Colors.white,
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
        if (_heavyBodyMounted)
          ..._savedEstimatesSlivers(context, hPad, bottomInset, sep).map(
            (sliver) => SliverFadeTransition(
              opacity: _heavyFadeAnimation,
              sliver: sliver,
            ),
          )
        else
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

    if (_uid == null) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(hPad, data.sy(14), hPad, bottomInset),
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
                        color: const Color(0xFF101010),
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
                    color: const Color(0xFF6B6B6B),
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
          padding: EdgeInsets.fromLTRB(hPad, data.sy(14), hPad, bottomInset),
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
                        color: const Color(0xFF101010),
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
    final folderLabel = sorted.isEmpty
        ? 'No folders yet'
        : (sorted.length == 1 ? '1 Folder' : '${sorted.length} Folders');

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
                color: const Color(0xFF101010),
              ),
            ),
            const Spacer(),
            Text(
              folderLabel,
              style: TextStyle(
                fontWeight: FontWeight.w400,
                fontSize: data.sp(11).clamp(9.0, 11.0),
                color: const Color(0xFF6B6B6B),
              ),
            ),
          ],
        ),
        SizedBox(height: data.sy(8)),
      ],
    );

    if (sorted.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(hPad, data.sy(14), hPad, bottomInset),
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
                    color: const Color(0xFF6B6B6B),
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
        padding: EdgeInsets.fromLTRB(hPad, 0, hPad, bottomInset),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (index.isOdd) {
                return SizedBox(height: sep);
              }
              final docIndex = index ~/ 2;
              return _EstimateListTile(data: data, document: sorted[docIndex]);
            },
            childCount: sorted.length * 2 - 1,
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: true,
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
                                        autofocus: false,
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
                                        style: TextStyle(
                                          color: const Color(0xFF646464),
                                          fontSize: data
                                              .sp(14)
                                              .clamp(13.0, 14.0),
                                          fontWeight: FontWeight.w400,
                                        ),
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
    required this.hasUnreadNotifications,
  });

  final double maxHeight;
  final double minHeight;
  final double radius;
  final ResponsivePageData data;

  /// Resolved display name (Firestore + auth fallback) — from parent, not a stream.
  final String profileDisplayName;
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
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

    return ColoredBox(
      color: const Color(0xFFF0F5F3),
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
          // Light scrim so white hero copy stays readable on varied photos.
          Positioned(
            top: data.sy(-8),
            left: 0,
            child: Container(
              width: data.width,
              height: data.sy(445),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.1105, 1],
                  colors: [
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
class _HeroTopIconsWithScroll extends StatelessWidget {
  const _HeroTopIconsWithScroll({
    required this.data,
    required this.topInset,
    required this.shrinkOffset,
    required this.profileDisplayName,
    required this.hasUnreadNotifications,
  });

  final ResponsivePageData data;
  final double topInset;
  final double shrinkOffset;
  final String profileDisplayName;
  final bool hasUnreadNotifications;

  @override
  Widget build(BuildContext context) {
    final isIOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    // Android: sit just under the status bar. iOS: clear status bar + island area.
    final topLeadGap = isIOS ? 10.0 : 8.0;
    final top = topInset + topLeadGap;

    const alpha = 1.0;

    return Positioned(
      left: data.sx(21).clamp(14.0, 24.0),
      right: data.sx(12),
      top: top,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _ProfileInitialChip(
            data: data,
            displayName: profileDisplayName,
            alpha: alpha,
            onOpenProfile: () {
              final shell = tryReadHomeOwnerDashboardShellHost(context);
              if (shell != null) {
                shell.selectHomeOwnerMainTab(3);
              } else {
                Navigator.of(context).pushNamed(AppRouter.homeOwnerProfile);
              }
            },
          ),
          SizedBox(width: data.sx(8).clamp(6.0, 12.0)),
          Expanded(
            child: _HeroHeaderSearchStrip(data: data, alpha: alpha),
          ),
          SizedBox(width: data.sx(8).clamp(6.0, 12.0)),
          _HeaderIcons(
            data: data,
            hasUnreadNotifications: hasUnreadNotifications,
            alpha: alpha,
          ),
        ],
      ),
    );
  }
}

class _HeroHeaderSearchStrip extends StatelessWidget {
  const _HeroHeaderSearchStrip({
    required this.data,
    required this.alpha,
  });

  final ResponsivePageData data;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    final h = data.sr(38).clamp(34.0, 42.0);
    final r = data.sr(19).clamp(14.0, 22.0);
    final shadowAlpha = _applyScrollAlpha(
      const Color.fromRGBO(0, 0, 0, 0.35),
      alpha,
    );
    final iconColor = _applyScrollAlpha(
      const Color(0xFF5C5C5C),
      alpha,
    );
    final hintStyle = TextStyle(
      color: _applyScrollAlpha(const Color(0xFF7A7A7A), alpha),
      fontSize: data.sp(13).clamp(12.0, 14.0),
      fontWeight: FontWeight.w500,
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(r),
        onTap: () {
          Navigator.of(context).pushNamed(AppRouter.homeOwnerInspirationGallery);
        },
        child: Ink(
          height: h,
          decoration: BoxDecoration(
            color: _applyScrollAlpha(
              const Color.fromRGBO(255, 255, 255, 0.94),
              alpha,
            ),
            borderRadius: BorderRadius.circular(r),
            border: Border.all(
              color: _applyScrollAlpha(
                Colors.white.withValues(alpha: 0.65),
                alpha,
              ),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: shadowAlpha,
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: EdgeInsets.symmetric(horizontal: data.sx(10).clamp(8.0, 14.0)),
          child: Row(
            children: [
              Icon(
                Icons.search_rounded,
                size: data.sr(20).clamp(18.0, 22.0),
                color: iconColor,
              ),
              SizedBox(width: data.sx(6).clamp(4.0, 10.0)),
              Expanded(
                child: Text(
                  'Search inspiration…',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: hintStyle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileInitialChip extends StatelessWidget {
  const _ProfileInitialChip({
    required this.data,
    required this.displayName,
    required this.onOpenProfile,
    required this.alpha,
  });

  final ResponsivePageData data;
  final String displayName;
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
          decoration: BoxDecoration(color: chipColor, shape: BoxShape.circle),
          child: Text(
            _initialsForProfileName(displayName),
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: data.sp(12).clamp(11.0, 13.0),
            ),
          ),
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
      fontFamily: 'Poppins',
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
  static const _specialOfferAsset = 'assets/images/hero_magnific_special_offer.png';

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
                                            color: Color.fromRGBO(0, 0, 0, 0.55),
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

/// Category grid is stateless so tapping one tile doesn’t rebuild all six SVGs.
class _QuickTabs extends StatelessWidget {
  const _QuickTabs({required this.data, required this.onChanged});

  final ResponsivePageData data;
  final Future<void> Function(int?) onChanged;

  @override
  Widget build(BuildContext context) {
    final tabGap = data.sx(6).clamp(4.0, 8.0);
    final rowGap = data.sy(8).clamp(6.0, 10.0);
    final tabsData = HomeOwnerCategoryMap.mainCategories;
    final extraRowTabs = <({HomeOwnerCategoryItem item, int index})>[
      (item: tabsData[0], index: 0),
      (item: tabsData[1], index: 1),
      (item: tabsData[2], index: 2),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final cellSide = (maxW - 2 * tabGap) / 3;

        Widget chip(
          HomeOwnerCategoryItem item, {
          required int index,
          String keySuffix = '',
        }) {
          return Expanded(
            child: RepaintBoundary(
              key: ValueKey<String>('quick_tab_${item.id}$keySuffix'),
              child: AspectRatio(
                aspectRatio: 1,
                child: _TabChip(
                  data: data,
                  cellSide: cellSide,
                  categoryId: item.id,
                  label: item.label,
                  svgAsset: item.svgAsset ?? '',
                  pngAsset: item.pngAsset,
                  preserveSvgColors: item.preserveSvgColors,
                  tabIconScale: item.tabIconScale,
                  onTap: () async {
                    await onChanged(index);
                  },
                ),
              ),
            ),
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                chip(tabsData[0], index: 0),
                SizedBox(width: tabGap),
                chip(tabsData[1], index: 1),
                SizedBox(width: tabGap),
                chip(tabsData[2], index: 2),
              ],
            ),
            SizedBox(height: rowGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                chip(tabsData[3], index: 3),
                SizedBox(width: tabGap),
                chip(tabsData[4], index: 4),
                SizedBox(width: tabGap),
                chip(tabsData[5], index: 5),
              ],
            ),
            SizedBox(height: rowGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                chip(
                  extraRowTabs[0].item,
                  index: extraRowTabs[0].index,
                  keySuffix: '_extra_0',
                ),
                SizedBox(width: tabGap),
                chip(
                  extraRowTabs[1].item,
                  index: extraRowTabs[1].index,
                  keySuffix: '_extra_1',
                ),
                SizedBox(width: tabGap),
                chip(
                  extraRowTabs[2].item,
                  index: extraRowTabs[2].index,
                  keySuffix: '_extra_2',
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Freezes a static snapshot of [child] while scrolling to reduce raster load.
///
/// Behavior:
/// - Idle: paints the live [child] widget tree.
/// - Scrolling: captures one [ui.Image] from a [RepaintBoundary] and displays
///   it via [RawImage], so the GPU composites a single texture instead of
///   repainting complex vector content every frame.
class ScrollBitmapCache extends StatefulWidget {
  const ScrollBitmapCache({
    super.key,
    required this.isScrolling,
    required this.child,
  });

  final ValueListenable<bool> isScrolling;
  final Widget child;

  @override
  State<ScrollBitmapCache> createState() => _ScrollBitmapCacheState();
}

class _ScrollBitmapCacheState extends State<ScrollBitmapCache> {
  final GlobalKey _boundaryKey = GlobalKey();
  ui.Image? _snapshot;
  bool _captureInProgress = false;
  bool _captureQueued = false;

  @override
  void initState() {
    super.initState();
    widget.isScrolling.addListener(_onScrollChanged);
  }

  @override
  void didUpdateWidget(covariant ScrollBitmapCache oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isScrolling != widget.isScrolling) {
      oldWidget.isScrolling.removeListener(_onScrollChanged);
      widget.isScrolling.addListener(_onScrollChanged);
    }
    if (oldWidget.child != widget.child) {
      _disposeSnapshot();
    }
  }

  void _onScrollChanged() {
    if (!mounted) return;
    if (widget.isScrolling.value) {
      _queueCapture();
      return;
    }
    if (_snapshot != null) {
      setState(() {});
    }
  }

  void _queueCapture() {
    if (_snapshot != null || _captureInProgress || _captureQueued) return;
    _captureQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _captureQueued = false;
      await _captureSnapshot();
    });
  }

  Future<void> _captureSnapshot() async {
    if (!mounted || _snapshot != null || _captureInProgress) return;
    _captureInProgress = true;
    try {
      final current = _boundaryKey.currentContext;
      if (current == null) return;
      final boundary = current.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null || boundary.debugNeedsPaint) return;
      final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
      final image = await boundary.toImage(pixelRatio: dpr);
      if (!mounted) {
        image.dispose();
        return;
      }
      _disposeSnapshot();
      setState(() => _snapshot = image);
    } catch (_) {
      // Keep the live child if snapshot capture fails.
    } finally {
      _captureInProgress = false;
    }
  }

  void _disposeSnapshot() {
    _snapshot?.dispose();
    _snapshot = null;
  }

  @override
  void dispose() {
    widget.isScrolling.removeListener(_onScrollChanged);
    _disposeSnapshot();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final useSnapshot = widget.isScrolling.value && _snapshot != null;
    return RepaintBoundary(
      key: _boundaryKey,
      child: useSnapshot
          ? RawImage(
              image: _snapshot,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              isAntiAlias: false,
            )
          : widget.child,
    );
  }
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

/// Doors & Gate artwork is wide/landscape in the viewBox; stretch Y so it matches other tiles.
const double _kDoorsGateTabIconVerticalStretch = 1.16;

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
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dim = cellSide * 0.97;
    // Vertical budget slightly smaller than the tile so icon+gap+label never
    // exceed the inner box (border / rounding / subpixel layout ≈ 2px).
    final v = dim - 2;
    final radius = (dim * 0.14).clamp(12.0, 22.0);
    final baseIconSide = (dim * 0.56).clamp(42.0, 88.0);
    // Same icon slot for every tile so rows line up; must be >= largest tabIconScale.
    const maxTabIconScale = 1.22;
    final labelGap = (dim * 0.028).clamp(2.0, 5.0);
    final minLabelSlot = (dim * 0.28).clamp(36.0, 56.0);
    var iconSlotSize = (baseIconSide * maxTabIconScale).clamp(52.0, 118.0);
    final maxIconSlot = v - labelGap - minLabelSlot;
    if (iconSlotSize > maxIconSlot) {
      iconSlotSize = maxIconSlot.clamp(48.0, 118.0);
    }
    final labelSlotHeight = v - iconSlotSize - labelGap;
    final iconDrawSize = (baseIconSide * tabIconScale).clamp(48.0, 118.0);
    final iconInnerSize = min(iconDrawSize, iconSlotSize);
    final fontSize = (dim * 0.102).clamp(9.0, 14.0);
    final ceilingsPaintBoost = categoryId == 'ceilings'
        ? _kCeilingsTabIconPaintBoost
        : 1.0;
    final doorsGateStretchY = categoryId == 'doors_gate'
        ? _kDoorsGateTabIconVerticalStretch
        : 1.0;
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final iconPx = (iconInnerSize * dpr).round().clamp(64, 768);
    Widget tabIconGraphic() {
      final raw = pngAsset != null
          ? Image.asset(
              pngAsset!,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.low,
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
      if (doorsGateStretchY == 1.0) return raw;
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(1.0, doorsGateStretchY, 1.0),
        child: raw,
      );
    }

    final iconStack = SizedBox(
      width: iconInnerSize,
      height: iconInnerSize,
      child: Stack(
        clipBehavior: categoryId == 'doors_gate' ? Clip.hardEdge : Clip.none,
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: iconInnerSize * 0.04),
              child: IgnorePointer(
                child: Container(
                  width: iconInnerSize * 0.32,
                  height: (iconInnerSize * 0.028).clamp(2.0, 4.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const RadialGradient(
                      center: Alignment(0, -0.5),
                      radius: 1.15,
                      colors: [Color(0x12000000), Color(0x00000000)],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Center(child: tabIconGraphic()),
        ],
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
              color: const Color(0xFFF0F5F3),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: const Color(0xFFE0E3E1)),
              // Small blur: large shadows repaint expensively with the sliver.
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 3,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: dim,
                    height: iconSlotSize,
                    child: ClipRect(
                      child: Center(
                        child: ceilingsPaintBoost != 1.0
                            ? Transform.scale(
                                scale: ceilingsPaintBoost,
                                alignment: Alignment.center,
                                child: iconStack,
                              )
                            : iconStack,
                      ),
                    ),
                  ),
                  SizedBox(height: labelGap),
                  SizedBox(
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
                              color: const Color(0xFF202020),
                              fontSize: fontSize,
                              fontWeight: FontWeight.w400,
                              height: 1.06,
                            ),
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
    );
  }
}

class _EstimatorCard extends StatefulWidget {
  const _EstimatorCard({
    required this.data,
    required this.isTablet,
    required this.galleryButtonHorizontalPadding,
    required this.homeListIsScrolling,
  });

  final ResponsivePageData data;
  final bool isTablet;

  /// Keeps “Inspiration Gallery” inset while the image carousel is edge-to-edge.
  final double galleryButtonHorizontalPadding;

  /// When true, pauses the carousel auto-advance [Timer] (home list is scrolling).
  final ValueNotifier<bool> homeListIsScrolling;

  @override
  State<_EstimatorCard> createState() => _EstimatorCardState();
}

class _EstimatorCardState extends State<_EstimatorCard>
    with WidgetsBindingObserver {
  static const _virtualItemCount = 1000000;
  static const _fallbackSlides = [
    'assets/images/home_owner_estimate_slide_a.png',
    'assets/images/home_owner_estimate_slide_b.png',
    'assets/images/home_owner_estimate_slide_c.png',
    'assets/images/window_type_gallery_1.png',
    'assets/images/window_type_gallery_2.png',
    'assets/images/window_type_gallery_3.png',
    'assets/images/window_type_gallery_4.png',
    'assets/images/window_type_gallery_5.png',
    'assets/images/window_type_gallery_6.png',
    'assets/images/window_type_gallery_7.png',
    'assets/images/window_type_gallery_8.png',
    'assets/images/window_type_gallery_9.png',
    'assets/images/front_elevation_italian.png',
    'assets/images/front_elevation_spanish.png',
    'assets/images/front_elevation_victorian.png',
    'assets/images/front_elevation_straight.png',
    'assets/images/frame_12_aluminum_preview.png',
    'assets/images/frame_upvc_preview.png',
  ];

  final Random _random = Random();
  late PageController _pageController;
  Timer? _timer;
  int _currentIndex = 0;
  List<String> _slides = const [];
  bool _loadedFromGallery = false;
  bool _galleryLoading = true;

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
    // Warm a few local slide assets so the first [PageView] frames decode off the hot path.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final path in _fallbackSlides.take(4)) {
        unawaited(precacheImage(AssetImage(path), context));
      }
    });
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
      final docs = await fetchActiveInspirationGalleryDocuments();

      final urls = docs
          .map((doc) => doc.data())
          .where((data) {
            final targetApps = data['targetApps'];
            if (targetApps is! List) return true;
            final normalized = targetApps
                .map((e) => e.toString().trim().toLowerCase())
                .where((e) => e.isNotEmpty)
                .toSet();
            return normalized.isEmpty || normalized.contains('homeowner');
          })
          .map((data) => resolveFirestoreImageUri(data) ?? '')
          .where((url) => url.isNotEmpty)
          .toSet()
          .toList();

      if (!mounted || urls.isEmpty) return;

      urls.shuffle(_random);
      final midpoint = _virtualItemCount ~/ 2;
      final newInitial = midpoint - (midpoint % urls.length);

      setState(() {
        _slides = urls;
        _loadedFromGallery = true;
        _currentIndex = newInitial;
        _galleryLoading = false;
      });

      _pageController.jumpToPage(newInitial);
      _configureAutoSlide();
    } catch (e, st) {
      debugPrint('Home carousel: could not load inspiration_gallery ($e)\n$st');
      // Keep shuffled local [_fallbackSlides] from [initState].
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
    final buttonH = data.sy(40).clamp(36.0, 44.0);
    final totalH =
        carouselH + gapBelowCarousel + buttonH + _kEstimatorCardBottomGapPx;
    final cardW = (data.width - 2 * widget.galleryButtonHorizontalPadding)
        .clamp(1.0, double.infinity);
    return Container(
      height: totalH,
      color: Colors.transparent,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: widget.galleryButtonHorizontalPadding,
            ),
            child: RepaintBoundary(
              child: SizedBox(
                height: carouselH,
                child: _galleryLoading
                    ? Container(
                        width: double.infinity,
                        height: carouselH,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F4F3),
                          borderRadius: BorderRadius.circular(data.sr(20)),
                        ),
                      )
                    : Stack(
                        alignment: Alignment.center,
                        children: [
                          PageView.builder(
                            controller: _pageController,
                            // Same physics as the main list so vertical scroll isn’t fighting this page view.
                            physics: const ClampingScrollPhysics(),
                            onPageChanged: (index) {
                              _currentIndex = index;
                              _configureAutoSlide();
                            },
                            itemCount: _virtualItemCount,
                            // One card per page; keep builder light for scroll and timer updates.
                            itemBuilder: (context, index) {
                              return RepaintBoundary(
                                child: _buildCarouselCard(
                                  data,
                                  _slides[index % _slides.length],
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
          const SizedBox(height: _kEstimatorCardBottomGapPx),
        ],
      ),
    );
  }

  Widget _buildCarouselCard(
    ResponsivePageData data,
    String imageAsset, {
    required double cardWidth,
    required double cardHeight,
  }) {
    return _CarouselCardItem(
      data: data,
      imageAsset: imageAsset,
      isNetwork: _loadedFromGallery,
      cardWidth: cardWidth,
      cardHeight: cardHeight,
    );
  }

  Widget _buildCalculateButton(BuildContext context, ResponsivePageData data) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pushNamed(AppRouter.homeOwnerInspirationGallery);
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

    // Hairline border (DPR-based) to avoid a harsh line when scrolling past the tiles.
    return Container(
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
        child: isNetwork
            ? FirestoreImage(
                uri: imageAsset,
                fit: BoxFit.cover,
                width: cardWidth,
                height: cardHeight,
                fadeInDuration: Duration.zero,
                progressPlaceholder: _loadPlaceholder,
                placeholder: _loadPlaceholder,
              )
            : Image.asset(
                imageAsset,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.low,
                isAntiAlias: false,
                cacheWidth: wPx,
                cacheHeight: hPx,
                gaplessPlayback: true,
              ),
      ),
    );
  }
}

class _EstimateListTile extends StatelessWidget {
  const _EstimateListTile({required this.data, required this.document});

  final ResponsivePageData data;
  final QueryDocumentSnapshot<Map<String, dynamic>> document;

  @override
  Widget build(BuildContext context) {
    final tile = EstimateTileData.fromSnapshot(document, () {
      if (!context.mounted) return;
      final d = document.data();
      Navigator.of(context).pushNamed(
        savedEstimateDetailRoute(d),
        arguments: savedEstimateDetailArguments(d),
      );
    });
    return Container(
      padding: EdgeInsets.all(data.sr(13)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: data.sr(48),
            height: data.sr(48),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F5F3),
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
                    color: const Color(0xFF4A5565),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  tile.dateLabel,
                  style: TextStyle(
                    color: const Color(0xFF6A7282),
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
        // Chat Icon — primary green + red dot when a new inbound message arrives.
        ListenableBuilder(
          listenable: HomeownerMessagingCenter.instance,
          builder: (context, _) {
            final hasUnread =
                HomeownerMessagingCenter.instance.chatHeaderUnread;
            return InkWell(
              onTap: () {
                HomeownerMessagingCenter.instance.clearChatHeaderUnread();
                Navigator.of(context).pushNamed(AppRouter.homeOwnerChatThreads);
              },
              borderRadius: BorderRadius.circular(data.sr(24)),
              child: Container(
                padding: EdgeInsets.all(data.sr(6)),
                decoration: BoxDecoration(
                  gradient: hasUnread ? AppColors.primaryGrGradient : null,
                  color: hasUnread
                      ? null
                      : _applyScrollAlpha(Colors.white, alpha),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _applyScrollAlpha(
                        const Color.fromRGBO(0, 0, 0, 0.4),
                        alpha,
                      ),
                      blurRadius: 10,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      Icons.chat_bubble_rounded,
                      color: hasUnread
                          ? _applyScrollAlpha(Colors.white, alpha)
                          : _applyScrollAlpha(const Color(0xFF2E2D2D), alpha),
                      size: data.sr(20).clamp(18.0, 22.0),
                      shadows: hasUnread
                          ? null
                          : [
                              Shadow(
                                color: _applyScrollAlpha(
                                  const Color.fromRGBO(0, 0, 0, 0.4),
                                  alpha,
                                ),
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                    ),
                    if (hasUnread)
                      Positioned(
                        right: -data.sr(2),
                        top: -data.sr(2),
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
            );
          },
        ),
        SizedBox(width: data.sx(10)),
        InkWell(
          onTap: () =>
              Navigator.of(context).pushNamed(AppRouter.homeOwnerNotification),
          borderRadius: BorderRadius.circular(data.sr(24)),
          child: Container(
            padding: EdgeInsets.all(data.sr(6)),
            decoration: BoxDecoration(
              color: _applyScrollAlpha(Colors.white, alpha),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _applyScrollAlpha(
                    const Color.fromRGBO(0, 0, 0, 0.4),
                    alpha,
                  ),
                  blurRadius: 10,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications,
                  color: hasUnreadNotifications
                      ? _applyScrollAlpha(const Color(0xFF4B8F6F), alpha)
                      : _applyScrollAlpha(const Color(0xFF2E2D2D), alpha),
                  size: data.sr(20).clamp(18.0, 22.0),
                  shadows: [
                    Shadow(
                      color: _applyScrollAlpha(
                        const Color.fromRGBO(0, 0, 0, 0.4),
                        alpha,
                      ),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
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
