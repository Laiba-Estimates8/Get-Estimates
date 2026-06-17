import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/fabricator_bid_chat_navigation.dart';
import 'package:app/core/fabricator/fabricator_bid_projects_repository.dart';
import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:app/core/fabricator/fabricator_submitted_bids_store.dart';
import 'package:app/core/fabricator/inspiration_gallery_active_query.dart';
import 'package:app/core/fabricator/inspiration_repository.dart';
import 'package:app/core/fabricator/saved_projects_store.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/fabricator_my_project_card.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/app_coming_soon_sheet.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class FabricatorInterfacePage extends StatelessWidget {
  const FabricatorInterfacePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: AppColors.pageBackgroundAlt(context),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final isTablet = data.width >= 700;
        final contentHorizontalPadding = isTablet
            ? (data.width * 0.06).clamp(24.0, 64.0).toDouble()
            : data.sx(32).clamp(20.0, 32.0).toDouble();
        final expandedHeight = data.sy(286).clamp(252.0, 298.0);
        final collapsedHeight = data.sy(148).clamp(128.0, 168.0);

        return Stack(
          children: [
            _FabricatorDashboardScroll(
              data: data,
              isTablet: isTablet,
              contentHorizontalPadding: contentHorizontalPadding,
              expandedHeight: expandedHeight,
              collapsedHeight: collapsedHeight,
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FabricatorBottomNav(
                data: data,
                activeTab: FabricatorNavTab.home,
              ),
            ),
          ],
        );
      },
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
    required this.expandedHeight,
    required this.collapsedHeight,
  });

  final ResponsivePageData data;
  final bool isTablet;
  final double contentHorizontalPadding;
  final double expandedHeight;
  final double collapsedHeight;

  @override
  State<_FabricatorDashboardScroll> createState() =>
      _FabricatorDashboardScrollState();
}

class _FabricatorDashboardScrollState extends State<_FabricatorDashboardScroll>
    with SingleTickerProviderStateMixin {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userProfileSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notifSub;
  String? _uid;
  String? _userDocDisplayName;
  bool _notifHasUnread = false;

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

  void _onAuthChanged(User? user) {
    final nextUid = user?.uid;
    if (nextUid == _uid) return;

    _userProfileSub?.cancel();
    _userProfileSub = null;
    _notifSub?.cancel();
    _notifSub = null;

    setState(() {
      _uid = nextUid;
      _userDocDisplayName = user?.displayName?.trim();
      _notifHasUnread = false;
    });

    if (nextUid == null) return;

    _userProfileSub = FirebaseFirestore.instance
        .collection('users')
        .doc(nextUid)
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            final userData = snap.data();
            final rawName =
                (userData?['fullName'] ??
                        userData?['name'] ??
                        userData?['firstName'] ??
                        FirebaseAuth.instance.currentUser?.displayName)
                    ?.toString();
            setState(() {
              _userDocDisplayName =
                  (rawName != null && rawName.trim().isNotEmpty)
                  ? rawName.trim()
                  : 'User';
            });
          },
          onError: (Object e) {
            debugPrint('Fabricator home profile listen error: $e');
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
            debugPrint('Fabricator home notification listen error: $e');
          },
        );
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
    _authSub?.cancel();
    _userProfileSub?.cancel();
    _notifSub?.cancel();
    _mainScrollController.removeListener(_tryAttachScrollBusyListener);
    _mainScrollController.dispose();
    _homeListIsScrolling.dispose();
    _heavyFadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final hPad = widget.contentHorizontalPadding;
    final bottomInset = data.fabricatorNavOverlayHeight(context) + data.sy(12);
    final trayBottomRadius = data.sr(28).clamp(24.0, 34.0);
    final heroToBodyHairline = data.sy(1).clamp(0.5, 1.0);
    final trayOverlapUp = data.sy(22).clamp(16.0, 28.0);
    final quickTabsPlaceholderHeight = (data.width * 0.46).clamp(128.0, 170.0);
    final galleryPlaceholderHeight = _fabricatorGallerySectionHeight(
      data,
      widget.isTablet,
    );

    return CustomScrollView(
      controller: _mainScrollController,
      physics: const ClampingScrollPhysics(),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _HeaderDelegate(
            maxHeight: widget.expandedHeight,
            minHeight: widget.collapsedHeight,
            radius: trayBottomRadius,
            data: data,
            profileDisplayName:
                (_userDocDisplayName == null || _userDocDisplayName!.isEmpty)
                ? 'User'
                : _userDocDisplayName!,
            hasUnreadNotifications: _notifHasUnread,
          ),
        ),
        SliverToBoxAdapter(
          child: Transform.translate(
            offset: Offset(0, -(heroToBodyHairline + trayOverlapUp)),
            child: RepaintBoundary(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceFor(context),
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
                        child: SizedBox(
                          height: quickTabsPlaceholderHeight,
                          child: _FabricatorQuickActions(
                            data: data,
                            onBidsTap: () => Navigator.of(
                              context,
                            ).pushNamed(AppRouter.fabricatorProjectBids),
                            onLetsCalculateTap: () => showComingSoonSheet(
                              context,
                              message:
                                  'Let\'s Calculate is not available for fabricator users yet.',
                            ),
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
                                      'fabricator_gallery_loaded',
                                    ),
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: hPad,
                                      ),
                                      child: _InspirationGalleryCard(
                                        data: data,
                                        isTablet: widget.isTablet,
                                        homeListIsScrolling:
                                            _homeListIsScrolling,
                                      ),
                                    ),
                                  )
                                : SizedBox(
                                    key: const ValueKey<Object>(
                                      'fabricator_gallery_placeholder',
                                    ),
                                    height: galleryPlaceholderHeight,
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
        SliverPadding(
          padding: EdgeInsets.fromLTRB(hPad, data.sy(14), hPad, bottomInset),
          sliver: SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _heavyBodyMounted
                  ? _heavyFadeAnimation
                  : const AlwaysStoppedAnimation<double>(0),
              child: _ActiveProjectsSection(data: data),
            ),
          ),
        ),
      ],
    );
  }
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
                        profileDisplayName: profileDisplayName,
                        hasUnreadNotifications: hasUnreadNotifications,
                      ),
                      _HeroWelcomeWithScroll(
                        data: data,
                        topInset: topInset,
                        shrinkOffset: shrinkOffset,
                      ),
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
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      ),
    );
  }
}

class _AnimatedUpArrow extends StatefulWidget {
  const _AnimatedUpArrow({this.color = Colors.white});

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
      color: AppColors.pageBackground(context),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/fabricator_header_bg.png',
              width: data.width,
              height: heroHeight,
              fit: BoxFit.cover,
              cacheWidth: wPx,
              cacheHeight: hPx,
              gaplessPlayback: true,
            ),
          ),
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
                    Color.fromRGBO(0, 0, 0, 0.32),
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

class _HeroTopIconsWithScroll extends StatefulWidget {
  const _HeroTopIconsWithScroll({
    required this.data,
    required this.topInset,
    required this.profileDisplayName,
    required this.hasUnreadNotifications,
  });

  final ResponsivePageData data;
  final double topInset;
  final String profileDisplayName;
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
    final top = widget.topInset + 8.0;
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
                  displayName: widget.profileDisplayName,
                  alpha: 1.0,
                  onOpenProfile: () => Navigator.of(
                    context,
                  ).pushNamed(
                    AppRouter.fabricatorProfile,
                    arguments: {
                      AppRouter.fabricatorProfilePopRouteKey:
                          AppRouter.fabricatorInterface,
                    },
                  ),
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

  void _submitSearch() {
    final q = _controller.text.trim();
    _focusNode.unfocus();
    if (!mounted) return;
    Navigator.of(context).pushNamed(
      AppRouter.fabricatorInspirationGallery,
      arguments: q.isEmpty ? null : <String, dynamic>{'searchQuery': q},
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
          ? AppColors.darkSurfaceElevated.withValues(alpha: 0.96)
          : const Color.fromRGBO(255, 255, 255, 0.94),
      alpha,
    );
    final strokeColor = _applyScrollAlpha(
      (isDark ? AppColors.darkBorder : Colors.white.withValues(alpha: 0.65)),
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
    final textScrollProgress = (shrinkOffset / 100.0).clamp(0.0, 1.0);
    final shadowOpacity = (1.0 - textScrollProgress) * 0.16;
    final greetingStyle = TextStyle(
      color: Colors.white.withValues(alpha: 0.92),
      fontWeight: FontWeight.w600,
      fontSize: data.sp(14).clamp(12.0, 16.0),
      height: 1.2,
    );
    final titleStyle = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w800,
      fontSize: data.sp(22).clamp(18.0, 24.0),
      height: 1.08,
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Welcome back, fabricator', style: greetingStyle),
            SizedBox(height: data.sy(10).clamp(8.0, 12.0)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _FabricatorHeroTypoSequence(
                style: titleStyle,
                animateActive: textScrollProgress < 0.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FabricatorHeroTypoSequence extends StatefulWidget {
  const _FabricatorHeroTypoSequence({
    required this.style,
    this.animateActive = true,
  });

  final TextStyle style;
  final bool animateActive;

  @override
  State<_FabricatorHeroTypoSequence> createState() =>
      _FabricatorHeroTypoSequenceState();
}

class _FabricatorHeroTypoSequenceState
    extends State<_FabricatorHeroTypoSequence>
    with SingleTickerProviderStateMixin {
  static const _charStepMs = 38;
  static const _pauseMs = 1200;
  static const _waveMs = 800;
  static const _emoji = '🔨';

  static const _line1 = 'No. 1 Platform for your designs';
  static const _line2 = 'Bid, Build & Deliver';
  static const _line3 = 'Turn Estimates into Projects';

  late final AnimationController _controller;
  late final int _line1Chars;
  late final int _line2Chars;
  late final int _line3Chars;
  late final int _cycleMs;

  @override
  void initState() {
    super.initState();
    _line1Chars = _line1.length;
    _line2Chars = _line2.length;
    _line3Chars = _line3.length;
    _cycleMs =
        (_line1Chars * _charStepMs) +
        _pauseMs +
        (_line2Chars * _charStepMs) +
        _waveMs +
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
  void didUpdateWidget(covariant _FabricatorHeroTypoSequence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animateActive != widget.animateActive) {
      _syncAnimationState();
    }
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

  String _prefix(String src, int count) =>
      src.substring(0, count.clamp(0, src.length));

  @override
  Widget build(BuildContext context) {
    if (!widget.animateActive) {
      return Text(_line3, maxLines: 2, softWrap: true, style: widget.style);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final ms = (_controller.value * _cycleMs).round();
        final line1End = _line1Chars * _charStepMs;
        final pause1End = line1End + _pauseMs;
        final line2End = pause1End + (_line2Chars * _charStepMs);
        final waveEnd = line2End + _waveMs;
        final pause2End = waveEnd + _pauseMs;

        if (ms <= line1End) {
          final visible = (ms / _charStepMs).ceil().clamp(0, _line1Chars);
          return Text(
            _prefix(_line1, visible),
            maxLines: 2,
            softWrap: true,
            style: widget.style,
          );
        }

        if (ms <= pause1End) {
          return Text(_line1, maxLines: 2, softWrap: true, style: widget.style);
        }

        if (ms <= waveEnd) {
          final elapsed = ms - pause1End;
          final typeEnd = _line2Chars * _charStepMs;
          final visible = (elapsed / _charStepMs).ceil().clamp(0, _line2Chars);
          final typed = _prefix(_line2, visible);
          final emojiVisible = visible >= _line2Chars;
          final waveProgress = !emojiVisible
              ? 0.0
              : ((elapsed - typeEnd) / _waveMs).clamp(0.0, 1.0);
          final waveAngle = emojiVisible
              ? (0.32 *
                        sin(waveProgress * 2.5 * pi) *
                        (1.0 - waveProgress * 0.4))
                    .clamp(-0.32, 0.32)
              : 0.0;

          return RichText(
            text: TextSpan(
              style: widget.style,
              children: [
                TextSpan(text: typed),
                if (emojiVisible) ...[
                  const TextSpan(text: ' '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Transform.rotate(
                      angle: waveAngle,
                      child: Text(_emoji, style: widget.style),
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        if (ms <= pause2End) {
          return RichText(
            text: TextSpan(
              style: widget.style,
              children: [
                TextSpan(text: _line2),
                const TextSpan(text: ' '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Text(_emoji, style: widget.style),
                ),
              ],
            ),
          );
        }

        final elapsed3 = ms - pause2End;
        final visible3 = (elapsed3 / _charStepMs).ceil().clamp(0, _line3Chars);
        return Text(
          _prefix(_line3, visible3),
          maxLines: 2,
          softWrap: true,
          style: widget.style,
        );
      },
    );
  }
}

class _FabricatorQuickActions extends StatelessWidget {
  const _FabricatorQuickActions({
    required this.data,
    required this.onBidsTap,
    required this.onLetsCalculateTap,
  });

  final ResponsivePageData data;
  final VoidCallback onBidsTap;
  final VoidCallback onLetsCalculateTap;

  @override
  Widget build(BuildContext context) {
    final tabGap = data.sx(8).clamp(6.0, 10.0);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: AspectRatio(
            aspectRatio: 1.16,
            child: _ActionChip(
              data: data,
              label: 'Bids on Estimate',
              svgAsset: 'assets/images/bottom_nav_bids_icon.svg',
              onTap: onBidsTap,
            ),
          ),
        ),
        SizedBox(width: tabGap),
        Expanded(
          child: AspectRatio(
            aspectRatio: 1.16,
            child: _ActionChip(
              data: data,
              label: 'Let\'s Calculate',
              svgAsset: 'assets/images/fabricator_lets_calculate_icon.svg',
              onTap: onLetsCalculateTap,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.data,
    required this.label,
    required this.svgAsset,
    required this.onTap,
  });

  final ResponsivePageData data;
  final String label;
  final String svgAsset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(18).clamp(14.0, 22.0);
    final iconSide = data.sr(52).clamp(42.0, 64.0);
    final fontSize = data.sp(12).clamp(10.0, 14.0);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF0F5F3),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: const Color(0xFFE0E3E1)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 3,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(12).clamp(10.0, 14.0),
              vertical: data.sy(12).clamp(10.0, 14.0),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: iconSide,
                  height: iconSide,
                  child: SvgPicture.asset(
                    svgAsset,
                    fit: BoxFit.contain,
                    colorFilter: const ColorFilter.mode(
                      Color(0xFF202020),
                      BlendMode.srcIn,
                    ),
                  ),
                ),
                SizedBox(height: data.sy(8).clamp(6.0, 10.0)),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFF202020),
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                    height: 1.1,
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

class _ActiveProjectsSection extends StatelessWidget {
  const _ActiveProjectsSection({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FabricatorProjectCardData>>(
      stream: FabricatorBidProjectsRepository.instance.watchMyBidProjectCards(),
      builder: (context, fsSnap) {
        final firestoreBids =
            fsSnap.data ?? const <FabricatorProjectCardData>[];
        return ValueListenableBuilder<List<FabricatorProjectCardData>>(
          valueListenable:
              FabricatorSubmittedBidsStore.instance.projectsListenable,
          builder: (context, submittedFromBid, _) {
            return ValueListenableBuilder<List<SavedProjectEntry>>(
              valueListenable: SavedProjectsStore.instance.projectsListenable,
              builder: (context, savedProjects, _) {
                final mergedProjects = buildFabricatorProjectFeed(
                  savedProjects,
                  submittedFromBid,
                  firestoreBids,
                );
                final allActiveProjects = mergedProjects
                    .where(isFabricatorProjectActive)
                    .toList();
                final activeProjects = allActiveProjects.take(4).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'My Projects',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: data.sp(18).clamp(14.0, 18.0),
                          color: AppColors.textFor(context),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${allActiveProjects.length} Active',
                          style: TextStyle(
                            fontWeight: FontWeight.w400,
                            fontSize: data.sp(11).clamp(9.0, 11.0),
                            color: AppColors.mutedFor(context),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: data.sy(8)),
                    if (activeProjects.isEmpty)
                      Padding(
                        padding: EdgeInsets.only(
                          top: data.sy(4),
                          bottom: data.sy(4),
                        ),
                        child: Text(
                          'No Active Projects',
                          style: TextStyle(
                            fontWeight: FontWeight.w400,
                            fontSize: data.sp(14).clamp(12.0, 14.0),
                            color: AppColors.mutedFor(context),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: activeProjects.length,
                        separatorBuilder: (context, index) =>
                            SizedBox(height: data.sy(10).clamp(8.0, 14.0)),
                        itemBuilder: (context, index) {
                          final item = activeProjects[index];
                          return FabricatorMyProjectCard(
                            data: data,
                            item: item,
                            statusLabel: 'Active',
                            showChat: true,
                            compact: true,
                            onChatTap: () => openFabricatorBidVendorChat(
                              context,
                              bidProjectId: item.designId,
                              peerTitle:
                                  (item.customerName != null &&
                                      item.customerName!.trim().isNotEmpty)
                                  ? item.customerName!
                                  : item.title,
                            ),
                          );
                        },
                      ),
                  ],
                );
              },
            );
          },
        );
      },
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
  static const _virtualItemCount = 1000000;
  final Random _random = Random();
  late PageController _pageController;
  Timer? _timer;
  int _currentIndex = 0;
  List<String> _slides = const [];
  bool _loadedFromGallery = false;
  bool _galleryLoading = true;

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
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeInOutQuart,
      );
    });
  }

  Future<void> _loadRandomGallerySlides() async {
    try {
      final sources = await fetchActiveInspirationSources();
      final docs = [...sources.galleryDocs, ...sources.productDocs];
      final urls = docs
          .map((doc) => doc.data())
          .where((data) {
            final targetApps = data['targetApps'];
            if (targetApps is! List) return true;
            final normalized = targetApps
                .map((entry) => entry.toString().trim().toLowerCase())
                .where((entry) => entry.isNotEmpty)
                .toSet();
            return normalized.isEmpty ||
                normalized.contains('fabricator') ||
                normalized.contains('homeowner');
          })
          .where((data) {
            final category = (data['category'] ?? '').toString().trim();
            final categoryId = (data['categoryId'] ?? '').toString().trim();
            final subCategory = (data['subCategory'] ?? '').toString().trim();
            final subCategoryId = (data['subCategoryId'] ?? '')
                .toString()
                .trim();
            final rawTags = data['tags'];
            final singleTag = (data['tag'] ?? '').toString().trim();
            final allTags = <String>[
              if (rawTags is List)
                ...rawTags
                    .map((entry) => entry.toString().trim())
                    .where((entry) => entry.isNotEmpty),
              if (singleTag.isNotEmpty) singleTag,
              if (category.isNotEmpty) category,
              if (subCategory.isNotEmpty) subCategory,
            ];
            return !inspirationRowIsArchitectureCategory(
              category: category,
              categoryId: categoryId,
              subCategory: subCategory,
              subCategoryId: subCategoryId,
              allTags: allTags,
            );
          })
          .map((data) {
            final galleryUris = collectFirestoreImageUris(data);
            final hero = InspirationRepository.heroAndFallbackForGalleryTile(
              data,
              galleryUris,
            );
            final originalUri = galleryUris
                .map((uri) => uri.trim())
                .firstWhere(
                  (uri) =>
                      uri.isNotEmpty && !isFirestoreResizedThumbnailUri(uri),
                  orElse: () => '',
                );
            if (originalUri.isNotEmpty) {
              return originalUri;
            }
            final fullSizeUri = hero.fallbackUri.trim();
            if (fullSizeUri.isNotEmpty) {
              return fullSizeUri;
            }
            return hero.displayUri.trim();
          })
          .where((url) => url.isNotEmpty)
          .toSet()
          .toList();

      if (!mounted) return;
      if (urls.isEmpty) {
        setState(() {
          _slides = const [];
          _loadedFromGallery = false;
          _galleryLoading = false;
        });
        return;
      }

      urls.shuffle(_random);
      final midpoint = _virtualItemCount ~/ 2;
      final newInitial = midpoint - (midpoint % urls.length);

      setState(() {
        _slides = urls;
        _loadedFromGallery = true;
        _currentIndex = newInitial;
        _galleryLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;
        _pageController.jumpToPage(newInitial);
      });
      _configureAutoSlide();
      unawaited(
        FirestoreImagePrecache.warmUris(
          context,
          urls,
          limit: 12,
          logicalTileSize: 220,
        ),
      );
    } catch (e, st) {
      debugPrint('Fabricator home carousel load failed: $e\n$st');
      if (!mounted) return;
      setState(() {
        _slides = const [];
        _loadedFromGallery = false;
        _galleryLoading = false;
      });
    }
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
            child: _galleryLoading
                ? Container(
                    width: double.infinity,
                    height: carouselH,
                    decoration: BoxDecoration(
                      color: AppColors.pageBackgroundAlt(context),
                      borderRadius: BorderRadius.circular(data.sr(20)),
                    ),
                  )
                : _slides.isEmpty
                ? Container(
                    width: double.infinity,
                    height: carouselH,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceFor(context),
                      borderRadius: BorderRadius.circular(data.sr(20)),
                      border: Border.all(color: AppColors.borderFor(context)),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: data.sx(24)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.photo_library_outlined,
                          size: data.sr(34).clamp(28.0, 36.0),
                          color: AppColors.mutedFor(context),
                        ),
                        SizedBox(height: data.sy(10)),
                        Text(
                          'No inspiration images yet',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textFor(context),
                            fontWeight: FontWeight.w600,
                            fontSize: data.sp(15).clamp(13.0, 15.0),
                          ),
                        ),
                        SizedBox(height: data.sy(4)),
                        Text(
                          'Only storage images from the gallery will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.mutedFor(context),
                            fontWeight: FontWeight.w400,
                            fontSize: data.sp(12).clamp(10.0, 12.0),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(data.sr(20)),
                    child: PageView.builder(
                      controller: _pageController,
                      physics: const ClampingScrollPhysics(),
                      itemCount: _virtualItemCount,
                      onPageChanged: (index) {
                        _currentIndex = index;
                        _configureAutoSlide();
                      },
                      itemBuilder: (context, index) {
                        if (_slides.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return _CarouselCardItem(
                          data: data,
                          imageAsset: _slides[index % _slides.length],
                          isNetwork: _loadedFromGallery,
                          cardWidth: cardWidth,
                          cardHeight: carouselH,
                        );
                      },
                    ),
                  ),
          ),
          SizedBox(height: gapBelowCarousel),
          InkWell(
            onTap: () => Navigator.of(
              context,
            ).pushNamed(AppRouter.fabricatorInspirationGallery),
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
      isDark ? AppColors.darkSurfaceElevated : Colors.white,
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
          onTap: () => Navigator.of(context).pushNamed(
            AppRouter.fabricatorLiveChat,
            arguments: {
              AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorInterface,
            },
          ),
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
          onTap: () => Navigator.of(context).pushNamed(
            AppRouter.fabricatorNotification,
            arguments: {
              AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorInterface,
            },
          ),
          borderRadius: BorderRadius.circular(data.sr(24)),
          child: Container(
            padding: EdgeInsets.all(data.sr(6)),
            decoration: BoxDecoration(
              gradient: hasUnreadNotifications
                  ? AppColors.primaryGrGradient
                  : null,
              color: hasUnreadNotifications
                  ? null
                  : actionFill,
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
