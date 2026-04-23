import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/home_owner/homeowner_messaging_center.dart';
import 'package:app/core/navigation/route_to_frame_instrumentation.dart';
import 'package:app/core/home_owner/saved_estimate_navigation.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/responsive_page.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';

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

/// Hero headline typing animation (`Welcome.` / trending lines). Set to `true` to show it again.
const bool _kHeroWelcomeSequenceVisible = true;

/// Same total height as [_EstimatorCard] (carousel + gap + gallery button + padding below).
/// Used to reserve space while the heavy body is deferred to after the route transition.
double _homeEstimatorSectionHeight(ResponsivePageData data, bool isTablet) {
  final carouselH = isTablet
      ? (data.width * 0.36).clamp(300.0, 440.0)
      : (data.width * 0.62).clamp(232.0, 300.0);
  final gapBelowCarousel = data.sy(12);
  final buttonH = data.sy(40).clamp(36.0, 44.0);
  final paddingBelowGalleryButton = data.sy(16).clamp(12.0, 22.0);
  return carouselH + gapBelowCarousel + buttonH + paddingBelowGalleryButton;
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
          final collapsedHeight = data.sy(180).clamp(160.0, 200.0);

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

  /// Drives header parallax/opacity; [SliverPersistentHeader] still calls [build] each
  /// frame, but [ValueListenableBuilder] children only rebuild when the value changes.
  late final ValueNotifier<double> _headerShrinkOffset;
  late final ScrollController _mainScrollController;

  /// True while the home [Scrollable] is actively scrolling (including fling).
  late final ValueNotifier<bool> _homeListIsScrolling;
  bool _scrollIsBusyListenerAttached = false;

  @override
  void initState() {
    super.initState();
    _headerShrinkOffset = ValueNotifier<double>(0);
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
    _headerShrinkOffset.dispose();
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
    return CustomScrollView(
      controller: _mainScrollController,
      physics: const ClampingScrollPhysics(),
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
            shrinkOffsetNotifier: _headerShrinkOffset,
          ),
        ),
        SliverToBoxAdapter(
          child: ClipRRect(
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(data.sr(20).clamp(14.0, 24.0)),
              bottomRight: Radius.circular(data.sr(20).clamp(14.0, 24.0)),
            ),
            child: ColoredBox(
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(10).clamp(8.0, 14.0),
                      data.sy(8),
                      data.sx(10).clamp(8.0, 14.0),
                      0,
                    ),
                    child: _QuickTabs(
                      data: data,
                      onChanged: (index) async {
                        if (index != null) {
                          await _navigateHomeQuickTab(context, index);
                        }
                      },
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: data.sy(26)),
                    child: AnimatedSwitcher(
                      duration: _heavyFadeDuration,
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: _heavyBodyMounted
                          ? KeyedSubtree(
                              key: const ValueKey<Object>('estimator_loaded'),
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
                              child: const ColoredBox(color: Colors.white),
                            ),
                    ),
                  ),
                ],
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
            addAutomaticKeepAlives: true,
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
                      filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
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

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeaderDelegate({
    required this.maxHeight,
    required this.minHeight,
    required this.radius,
    required this.data,
    required this.profileDisplayName,
    required this.hasUnreadNotifications,
    required this.shrinkOffsetNotifier,
  });

  final double maxHeight;
  final double minHeight;
  final double radius;
  final ResponsivePageData data;

  /// Resolved display name (Firestore + auth fallback) — from parent, not a stream.
  final String profileDisplayName;
  final bool hasUnreadNotifications;
  final ValueNotifier<double> shrinkOffsetNotifier;

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _HeaderDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight ||
        radius != oldDelegate.radius ||
        data != oldDelegate.data ||
        profileDisplayName != oldDelegate.profileDisplayName ||
        hasUnreadNotifications != oldDelegate.hasUnreadNotifications ||
        shrinkOffsetNotifier != oldDelegate.shrinkOffsetNotifier;
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    shrinkOffsetNotifier.value = shrinkOffset;
    final dpr = MediaQuery.of(context).devicePixelRatio;
    return RepaintBoundary(
      child: ValueListenableBuilder<double>(
        valueListenable: shrinkOffsetNotifier,
        child: RepaintBoundary(
          child: _HeroStaticBackground(
            data: data,
            heroHeight: maxHeight,
            dpr: dpr,
          ),
        ),
        builder: (context, shrink, staticBg) {
          final topInset = MediaQuery.viewPaddingOf(context).top;
          return Stack(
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
                          Positioned.fill(child: staticBg!),
                          _HeroTopIconsWithScroll(
                            data: data,
                            topInset: topInset,
                            shrinkOffset: shrink,
                            profileDisplayName: profileDisplayName,
                            hasUnreadNotifications: hasUnreadNotifications,
                          ),
                          _HeroWelcomeWithScroll(
                            data: data,
                            topInset: topInset,
                            shrinkOffset: shrink,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _HeaderArrowLayer(radius: radius, shrinkOffset: shrink),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: radius + 2,
                child: RepaintBoundary(
                  child: _HeaderWhiteCurtain(radius: radius),
                ),
              ),
            ],
          );
        },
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
    final arrowOpacity = (1.0 - (shrinkOffset / 30)).clamp(0.0, 1.0);
    if (arrowOpacity <= 0) {
      return const SizedBox.shrink();
    }
    return Positioned(
      bottom: radius + 4,
      left: 0,
      right: 0,
      child: RepaintBoundary(
        // Scroll-driven alpha: [AnimatedOpacity] is for time-based tweens; a plain [Opacity]
        // with an explicit value avoids scheduling extra implicit animations each frame.
        child: Opacity(
          opacity: arrowOpacity,
          child: const Center(child: _AnimatedUpArrow(color: Colors.white)),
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
    final double iconScrollProgress = (shrinkOffset / 40.0).clamp(0.0, 1.0);
    final double iconOffsetY = -20.0 * (1.0 - iconScrollProgress);

    return Positioned(
      left: data.sx(21).clamp(14.0, 24.0),
      right: data.sx(12),
      top: topInset + data.sy(30).clamp(20.0, 38.0),
      child: Transform.translate(
        offset: Offset(0, iconOffsetY),
        // Scroll-driven; see note on [_HeaderArrowLayer] re: Opacity vs AnimatedOpacity.
        child: Opacity(
          opacity: iconScrollProgress,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _ProfileInitialChip(
                data: data,
                displayName: profileDisplayName,
                onOpenProfile: () {
                  final shell = tryReadHomeOwnerDashboardShellHost(context);
                  if (shell != null) {
                    shell.selectHomeOwnerMainTab(3);
                  } else {
                    Navigator.of(context).pushNamed(AppRouter.homeOwnerProfile);
                  }
                },
              ),
              const Spacer(),
              _HeaderIcons(
                data: data,
                hasUnreadNotifications: hasUnreadNotifications,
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
  });

  final ResponsivePageData data;
  final String displayName;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final initials = _initialsForProfileName(displayName);
    return InkWell(
      onTap: onOpenProfile,
      borderRadius: BorderRadius.circular(data.sr(20)),
      child: Container(
        width: data.sr(40).clamp(36.0, 44.0),
        height: data.sr(40).clamp(36.0, 44.0),
        decoration: const BoxDecoration(
          color: Color(0xFF4B8F6F),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: data.sp(16).clamp(14.0, 18.0),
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

    return Positioned(
      left: data.sx(21).clamp(14.0, 24.0),
      right: data.sx(32).clamp(20.0, 36.0),
      top: topInset + data.sy(85).clamp(70.0, 95.0),
      child: RepaintBoundary(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Visibility(
              visible: _kHeroWelcomeSequenceVisible,
              maintainState: true,
              maintainAnimation: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: _AnimatedWelcomeSequence(
                  style: TextStyle(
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

class _QuickTabs extends StatefulWidget {
  const _QuickTabs({required this.data, required this.onChanged});

  final ResponsivePageData data;
  final Future<void> Function(int?) onChanged;

  @override
  State<_QuickTabs> createState() => _QuickTabsState();
}

class _QuickTabsState extends State<_QuickTabs> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final tabGap = data.sx(8).clamp(6.0, 12.0);
    final rowGap = data.sy(12).clamp(10.0, 16.0);
    final tabsData = HomeOwnerCategoryMap.mainCategories;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final cellSide = (maxW - 2 * tabGap) / 3;

        Widget chip(int index) {
          final item = tabsData[index];
          return Expanded(
            child: RepaintBoundary(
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
                selected: _selectedIndex == index,
                onTap: () async {
                  setState(() => _selectedIndex = index);
                  await widget.onChanged(_selectedIndex);
                  if (!mounted) return;
                  setState(() => _selectedIndex = null);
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
                chip(0),
                SizedBox(width: tabGap),
                chip(1),
                SizedBox(width: tabGap),
                chip(2),
              ],
            ),
            SizedBox(height: rowGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                chip(3),
                SizedBox(width: tabGap),
                chip(4),
                SizedBox(width: tabGap),
                chip(5),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _AnimatedWelcomeSequence extends StatefulWidget {
  const _AnimatedWelcomeSequence({required this.style});

  final TextStyle style;

  @override
  State<_AnimatedWelcomeSequence> createState() =>
      _AnimatedWelcomeSequenceState();
}

class _AnimatedWelcomeSequenceState extends State<_AnimatedWelcomeSequence>
    with TickerProviderStateMixin {
  late final AnimationController _waveController;
  late final Animation<double> _waveAnimation;

  int _textIndex = -1; // -1 means "Welcome.", 0, 1, 2 for repeating text
  int _visibleChars = 0;
  Timer? _typingTimer;

  final List<String> _sequenceTexts = [
    "Trending designs of 2026.",
    "Give soul to your dream.",
    "Get smarter, Get estimates",
  ];

  @override
  void initState() {
    super.initState();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    // 0.0 to 0.4 represents a wave rotation
    _waveAnimation = Tween<double>(begin: 0.0, end: 0.4).animate(
      CurvedAnimation(parent: _waveController, curve: Curves.easeInOut),
    );

    _startSequence();
  }

  void _typeText(String text, VoidCallback onComplete) {
    _typingTimer?.cancel();
    setState(() => _visibleChars = 0);
    _typingTimer = Timer.periodic(const Duration(milliseconds: 120), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_visibleChars >= text.length) {
        timer.cancel();
        onComplete();
        return;
      }
      setState(() {
        _visibleChars++;
      });
    });
  }

  void _eraseText(VoidCallback onComplete) {
    _typingTimer?.cancel();
    _typingTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_visibleChars <= 0) {
        timer.cancel();
        onComplete();
        return;
      }
      setState(() {
        _visibleChars--;
      });
    });
  }

  void _startSequence() {
    if (!mounted) return;

    setState(() => _textIndex = -1);
    _typeText("Welcome.", () async {
      if (!mounted) return;

      // Wave two times
      for (int i = 0; i < 2; i++) {
        if (!mounted) return;
        await _waveController.forward();
        if (!mounted) return;
        await _waveController.reverse();
      }

      // Small pause after welcome
      await Future.delayed(const Duration(milliseconds: 800));

      if (!mounted) return;

      _eraseText(() {
        if (!mounted) return;
        _nextSequence();
      });
    });
  }

  void _nextSequence() {
    setState(() {
      _textIndex = (_textIndex + 1) % _sequenceTexts.length;
    });
    final text = _sequenceTexts[_textIndex];

    _typeText(text, () async {
      if (!mounted) return;
      // Pause to read the text
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return;

      _eraseText(() {
        if (!mounted) return;
        _nextSequence();
      });
    });
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fullText = _textIndex == -1 ? "Welcome." : _sequenceTexts[_textIndex];
    final safeChars = _visibleChars.clamp(0, fullText.length).toInt();
    final visibleText = fullText.substring(0, safeChars);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(visibleText, style: widget.style),
        if (_textIndex == -1 && _visibleChars >= fullText.length)
          AnimatedBuilder(
            animation: _waveAnimation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _waveAnimation.value,
                alignment: Alignment.bottomRight,
                child: child,
              );
            },
            child: Padding(
              padding: const EdgeInsets.only(left: 6.0),
              child: Text('👋🏻', style: widget.style),
            ),
          ),
      ],
    );
  }
}

Widget _tabChipSvg({
  required String svgAsset,
  required bool selected,
  required bool preserveSvgColors,
}) {
  if (preserveSvgColors) {
    return EmbeddedSvgPicture.asset(svgAsset, fit: BoxFit.contain);
  }
  return EmbeddedSvgPicture.asset(
    svgAsset,
    fit: BoxFit.contain,
    colorFilter: ColorFilter.mode(
      selected ? Colors.white : const Color(0xFF4B8F6F),
      BlendMode.srcIn,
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
    this.selected = false,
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
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final dim = cellSide;
    // Vertical budget slightly smaller than the tile so icon+gap+label never
    // exceed the inner box (border / rounding / subpixel layout ≈ 2px).
    final v = dim - 2;
    final radius = (dim * 0.14).clamp(12.0, 22.0);
    final baseIconSide = (dim * 0.64).clamp(48.0, 96.0);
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
    final fontSize = (dim * 0.118).clamp(10.0, 16.0);
    final ceilingsPaintBoost = categoryId == 'ceilings'
        ? _kCeilingsTabIconPaintBoost
        : 1.0;
    final doorsGateStretchY = categoryId == 'doors_gate'
        ? _kDoorsGateTabIconVerticalStretch
        : 1.0;
    Widget tabIconGraphic() {
      final raw = pngAsset != null
          ? Image.asset(
              pngAsset!,
              fit: BoxFit.contain,
              color: preserveSvgColors
                  ? null
                  : (selected ? Colors.white : const Color(0xFF4B8F6F)),
              colorBlendMode: BlendMode.srcIn,
              errorBuilder: (context, error, stackTrace) {
                return _tabChipSvg(
                  svgAsset: svgAsset,
                  selected: selected,
                  preserveSvgColors: preserveSvgColors,
                );
              },
            )
          : _tabChipSvg(
              svgAsset: svgAsset,
              selected: selected,
              preserveSvgColors: preserveSvgColors,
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
        child: Container(
          width: dim,
          height: dim,
          decoration: BoxDecoration(
            color: selected ? null : const Color(0xFFF0F5F3),
            gradient: selected ? AppColors.primaryGrGradient : null,
            borderRadius: BorderRadius.circular(radius),
            border: selected
                ? null
                : Border.all(color: const Color(0xFFE0E3E1)),
            boxShadow: [
              if (!selected)
                const BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 5,
                  offset: Offset(0, 3),
                ),
              if (selected)
                BoxShadow(
                  color: AppColors.primaryGrStart.withValues(alpha: 0.28),
                  blurRadius: 6,
                  offset: const Offset(0, 4),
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
                            color: selected
                                ? Colors.white
                                : const Color(0xFF202020),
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
    _slides = List<String>.from(_fallbackSlides)..shuffle(_random);
    final midpoint = _virtualItemCount ~/ 2;
    _currentIndex = midpoint - (midpoint % _slides.length);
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
      final snapshot = await FirebaseFirestore.instance
          .collection('inspiration_gallery')
          .where('status', isEqualTo: 'active')
          .orderBy('updatedAt', descending: true)
          .limit(200)
          .get();

      final urls = snapshot.docs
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
      });

      _pageController.jumpToPage(newInitial);
      _configureAutoSlide();
    } catch (_) {
      // Keep local fallback slides if gallery fetch fails.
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
    final paddingBelowGalleryButton = data.sy(16).clamp(12.0, 22.0);
    final totalH =
        carouselH + gapBelowCarousel + buttonH + paddingBelowGalleryButton;
    return Container(
      height: totalH,
      color: Colors.transparent,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: widget.galleryButtonHorizontalPadding,
            ),
            child: SizedBox(
              height: carouselH,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PageView.builder(
                    controller: _pageController,
                    physics: const BouncingScrollPhysics(),
                    onPageChanged: (index) {
                      setState(() => _currentIndex = index);
                      _configureAutoSlide();
                    },
                    itemCount: _virtualItemCount,
                    itemBuilder: (context, index) {
                      return AnimatedBuilder(
                        animation: _pageController,
                        builder: (context, child) {
                          double distance = (_currentIndex - index)
                              .abs()
                              .toDouble();
                          if (_pageController.hasClients &&
                              _pageController.position.hasContentDimensions) {
                            final page =
                                _pageController.page ??
                                _currentIndex.toDouble();
                            distance = (page - index).abs();
                          }
                          final isFocused = distance < 0.45;
                          final scale = (1 - (distance * 0.12)).clamp(
                            0.86,
                            1.0,
                          );
                          final opacity = isFocused ? 1.0 : 0.42;
                          // Page-scroll–driven; [Opacity] is appropriate (see header notes).
                          return Transform.scale(
                            scale: scale,
                            child: Opacity(opacity: opacity, child: child),
                          );
                        },
                        child: RepaintBoundary(
                          child: _buildCarouselCard(
                            data,
                            _slides[index % _slides.length],
                          ),
                        ),
                      );
                    },
                  ),
                ],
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
          SizedBox(height: paddingBelowGalleryButton),
        ],
      ),
    );
  }

  Widget _buildCarouselCard(ResponsivePageData data, String imageAsset) {
    return _CarouselCardItem(
      data: data,
      imageAsset: imageAsset,
      isNetwork: _loadedFromGallery,
      fallbackSlides: _fallbackSlides,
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
          // Tight shadow (low blur) — large blurs are costly on mid-range GPUs at mount.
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

class _CarouselCardItem extends StatefulWidget {
  const _CarouselCardItem({
    required this.data,
    required this.imageAsset,
    required this.isNetwork,
    required this.fallbackSlides,
  });

  final ResponsivePageData data;
  final String imageAsset;
  final bool isNetwork;
  final List<String> fallbackSlides;

  @override
  State<_CarouselCardItem> createState() => _CarouselCardItemState();
}

class _CarouselCardItemState extends State<_CarouselCardItem>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final data = widget.data;

    return Container(
      margin: EdgeInsets.zero,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(data.sr(20)),
        border: Border.all(color: const Color(0x220F172A), width: 1),
        // Border carries most of the edge definition; keep shadow minimal for scroll performance.
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(data.sr(20)),
        clipBehavior: Clip.hardEdge,
        child: widget.isNetwork
            ? FirestoreImage(
                uri: widget.imageAsset,
                fit: BoxFit.cover,
                placeholder: Container(
                  color: const Color(0xFFF2F4F3),
                  child: const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Color(0xFF4B8F6F),
                      ),
                    ),
                  ),
                ),
              )
            : Image.asset(widget.imageAsset, fit: BoxFit.cover),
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
  });

  final ResponsivePageData data;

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
                  color: hasUnread ? null : Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.4),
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
                      color: hasUnread ? Colors.white : const Color(0xFF2E2D2D),
                      size: data.sr(20).clamp(18.0, 22.0),
                      shadows: hasUnread
                          ? null
                          : const [
                              Shadow(
                                color: Color.fromRGBO(0, 0, 0, 0.4),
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
                            color: Colors.red,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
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
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.4),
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
                      ? const Color(0xFF4B8F6F)
                      : const Color(0xFF2E2D2D),
                  size: data.sr(20).clamp(18.0, 22.0),
                  shadows: const [
                    Shadow(
                      color: Color.fromRGBO(0, 0, 0, 0.4),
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
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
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
