import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:app/core/theme/app_colors.dart';
<<<<<<< HEAD
import 'package:app/core/router/app_router.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
=======
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_carousel_page_usecase.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

const _dashboardPrimary = Color(0xFF4F9672);
const _dashboardPrimaryDark = Color(0xFF3F7F62);
const _dashboardSurface = Color(0xFFFFFFFF);
const _dashboardText = Color(0xFF16222A);
const _dashboardMuted = Color(0xFF5F7380);

List<ArchitectProjectItem> latestArchitectDashboardProjects(
  Iterable<ArchitectProjectItem> projects,
) => projects.toList(growable: false).reversed.take(2).toList(growable: false);

class ArchitectDashboardScreen extends StatefulWidget {
  const ArchitectDashboardScreen({
    super.key,
    this.onMenuTap,
    this.onOpenDesigns,
    this.onOpenProjects,
    this.onOpenProfile,
    this.onOpenServices,
    this.onOpenInspiration,
    this.onOpenMessages,
  });

  final VoidCallback? onMenuTap;
  final VoidCallback? onOpenDesigns;
  final VoidCallback? onOpenProjects;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenServices;
  final VoidCallback? onOpenInspiration;
  final VoidCallback? onOpenMessages;

  @override
  State<ArchitectDashboardScreen> createState() =>
      _ArchitectDashboardScreenState();
}

class _ArchitectDashboardScreenState extends State<ArchitectDashboardScreen> {
  final _store = ArchitectWorkspaceStore.instance;

  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) => ResponsivePage(
        designWidth: 375,
        designHeight: 812,
        backgroundColor: AppColors.pageBackgroundAlt(context),
        statusBarForegroundColor: Colors.white,
        builder: (context, data) {
          final isTablet = data.width >= 700;
          final horizontalPadding = isTablet
              ? (data.width * 0.06).clamp(24.0, 64.0).toDouble()
              : data.sx(32).clamp(20.0, 32.0).toDouble();
          final carouselHorizontalPadding = isTablet
              ? (data.width * 0.05).clamp(20.0, 56.0).toDouble()
              : data.sx(24).clamp(16.0, 24.0).toDouble();
          final expandedHeight = data.sy(286).clamp(252.0, 298.0);
          final collapsedHeight = data.sy(148).clamp(128.0, 168.0);
          final trayRadius = data.sr(28).clamp(24.0, 34.0);
          final bottomInset =
              data.fabricatorNavOverlayHeight(context) + data.sy(12);
          return CustomScrollView(
            physics: const ClampingScrollPhysics(),
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _ArchitectDashboardHeaderDelegate(
                  maxHeight: expandedHeight,
                  minHeight: collapsedHeight,
                  radius: trayRadius,
                  data: data,
                  profileName: _store.profileName,
                  profilePhotoUrl: _store.profilePhotoUrl,
                  onOpenProfile: widget.onOpenProfile ?? () {},
                  onOpenDesigns: widget.onOpenDesigns ?? () {},
                  onNotifications: () => _showNotifications(context),
                  onMessages: widget.onOpenMessages ?? () {},
                ),
              ),
              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: Offset(0, -(data.sy(1) + data.sy(22))),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceFor(context),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(trayRadius),
                      ),
                    ),
                    padding: EdgeInsets.fromLTRB(
                      data.sx(10).clamp(8.0, 14.0),
                      data.sy(46).clamp(42.0, 52.0),
                      data.sx(10).clamp(8.0, 14.0),
                      0,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: data.sy(96).clamp(90.0, 104.0),
                          child: _ArchitectFabricatorQuickActions(
                            data: data,
                            onDesigns: widget.onOpenDesigns ?? () {},
                            onInspiration: widget.onOpenInspiration ?? () {},
                            onServices: widget.onOpenServices ?? () {},
                          ),
                        ),
                        SizedBox(height: data.sy(22)),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: carouselHorizontalPadding,
                          ),
                          child: _ArchitectInspirationCarousel(
                            onOpen: widget.onOpenInspiration ?? () {},
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    14,
                    horizontalPadding,
                    0,
                  ),
                  child: _RecentProjectsCarousel(projects: _store.projects),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  14,
                  horizontalPadding,
                  bottomInset,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Projects',
                            style: TextStyle(
                              color: AppColors.textFor(context),
                              fontSize: data.sp(18).clamp(14, 18),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Latest 2',
                            style: TextStyle(
                              color: AppColors.mutedFor(context),
                              fontSize: data.sp(11).clamp(9, 11),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _DashboardProjectList(
                        projects: _store.projects,
                        onOpen: widget.onOpenProjects ?? () {},
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showNotifications(BuildContext context) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _dashboardSurface,
      builder: (_) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('targetUserId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snapshot) {
          final docs = [...?snapshot.data?.docs]
            ..sort(
              (a, b) => _notificationTime(b).compareTo(_notificationTime(a)),
            );
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notifications',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _dashboardText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (snapshot.hasError)
                    const Text('Notifications are temporarily unavailable.'),
                  if (!snapshot.hasError && docs.isEmpty)
                    const Text(
                      'No notifications yet.',
                      style: TextStyle(color: _dashboardMuted),
                    ),
                  ...docs.take(5).map((doc) {
                    final data = doc.data();
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFEAF4EF),
                        child: Icon(
                          Icons.verified,
                          color: _dashboardPrimaryDark,
                        ),
                      ),
                      title: Text(
                        (data['title'] ?? 'Account update').toString(),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        (data['body'] ?? data['message'] ?? '').toString(),
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static DateTime _notificationTime(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final value = doc.data()['createdAt'];
    return value is Timestamp
        ? value.toDate()
        : DateTime.fromMillisecondsSinceEpoch(0);
  }
}

class _ArchitectDashboardHeaderDelegate extends SliverPersistentHeaderDelegate {
  _ArchitectDashboardHeaderDelegate({
    required this.maxHeight,
    required this.minHeight,
    required this.radius,
    required this.data,
    required this.profileName,
    required this.profilePhotoUrl,
    required this.onOpenProfile,
    required this.onOpenDesigns,
    required this.onNotifications,
    required this.onMessages,
  });

  final double maxHeight;
  final double minHeight;
  final double radius;
  final ResponsivePageData data;
  final String profileName;
  final String profilePhotoUrl;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenDesigns;
  final VoidCallback onNotifications;
  final VoidCallback onMessages;

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _ArchitectDashboardHeaderDelegate oldDelegate) =>
      maxHeight != oldDelegate.maxHeight ||
      minHeight != oldDelegate.minHeight ||
      radius != oldDelegate.radius ||
      data.width != oldDelegate.data.width ||
      data.height != oldDelegate.data.height ||
      profileName != oldDelegate.profileName ||
      profilePhotoUrl != oldDelegate.profilePhotoUrl;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final collapsed = maxHeight - shrinkOffset < 220;
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: maxHeight,
                child: SizedBox(
                  height: maxHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/architect_dashboard_banner.png',
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x70000000), Color(0x12000000)],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(data.sx(21), 8, data.sx(12), 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _ArchitectHeroAvatar(
                        name: profileName,
                        imageUrl: profilePhotoUrl,
                        onTap: onOpenProfile,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ArchitectHeroSearch(onSubmitted: onOpenDesigns),
                      ),
                      const SizedBox(width: 8),
                      _ArchitectHeroIcon(
                        data: data,
                        icon: Icons.chat_bubble_rounded,
                        onTap: onMessages,
                      ),
                      SizedBox(width: data.sx(10)),
                      _ArchitectHeroIcon(
                        data: data,
                        icon: Icons.notifications,
                        onTap: onNotifications,
                      ),
                    ],
                  ),
                  if (!collapsed) ...[
                    const SizedBox(height: 40),
                    Text(
<<<<<<< HEAD
                      'Welcome back, architect',
=======
                      'Welcome back, designer',
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .92),
                        fontSize: data.sp(14).clamp(12, 16),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 25),
                    _ArchitectHeroTypoSequence(
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(22).clamp(18, 24),
                        height: 1.08,
                        fontWeight: FontWeight.w800,
                        shadows: const [
                          Shadow(
                            color: Color(0x40000000),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      animateActive: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
          _ArchitectHeaderArrowLayer(
            radius: radius,
            shrinkOffset: shrinkOffset,
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: -1,
            height: radius + 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceFor(context),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(radius),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchitectHeaderArrowLayer extends StatelessWidget {
  const _ArchitectHeaderArrowLayer({
    required this.radius,
    required this.shrinkOffset,
  });

  final double radius;
  final double shrinkOffset;

  @override
  Widget build(BuildContext context) {
    final alpha = (1.0 - (shrinkOffset / 30)).clamp(0.0, 1.0);
    if (alpha <= 0) return const SizedBox.shrink();
    return Positioned(
      bottom: radius + 4,
      left: 0,
      right: 0,
      child: Center(
        child: _ArchitectAnimatedUpArrow(
          color: Colors.white.withValues(alpha: alpha),
        ),
      ),
    );
  }
}

class _ArchitectAnimatedUpArrow extends StatefulWidget {
  const _ArchitectAnimatedUpArrow({required this.color});

  final Color color;

  @override
  State<_ArchitectAnimatedUpArrow> createState() =>
      _ArchitectAnimatedUpArrowState();
}

class _ArchitectAnimatedUpArrowState extends State<_ArchitectAnimatedUpArrow>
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
      builder: (context, child) => Transform.translate(
        offset: Offset(0, _animation.value),
        child: child,
      ),
      child: Icon(
        Icons.keyboard_arrow_up_rounded,
        color: widget.color,
        size: 28,
      ),
    );
  }
}

class _ArchitectHeroAvatar extends StatelessWidget {
  const _ArchitectHeroAvatar({
    required this.name,
    required this.imageUrl,
    required this.onTap,
  });

  final String name;
  final String imageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return RepaintBoundary(
      child: Semantics(
        button: true,
<<<<<<< HEAD
        label: 'Open architect profile',
=======
        label: 'Open designer profile',
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
        child: Material(
          color: AppColors.primaryGrStart,
          shape: const CircleBorder(),
          elevation: 3,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
<<<<<<< HEAD
            child: CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primaryGrStart,
              backgroundImage: imageUrl.trim().isEmpty
                  ? null
                  : NetworkImage(imageUrl),
              child: imageUrl.trim().isEmpty
                  ? Text(
                      initials.isEmpty ? 'A' : initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : null,
=======
            child: ClipOval(
              child: SizedBox.square(
                dimension: 40,
                child: imageUrl.trim().isEmpty
                    ? Center(
                        child: Text(
                          initials.isEmpty ? 'A' : initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : FirestoreImage(
                        uri: imageUrl,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        placeholder: Center(
                          child: Text(
                            initials.isEmpty ? 'A' : initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
              ),
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
            ),
          ),
        ),
      ),
    );
  }
}

class _ArchitectHeroSearch extends StatelessWidget {
  const _ArchitectHeroSearch({required this.onSubmitted});

  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: .94),
    elevation: 4,
    shadowColor: const Color(0x59000000),
    borderRadius: BorderRadius.circular(19),
    child: SizedBox(
      height: 38,
      child: TextField(
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => onSubmitted(),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: 'Search',
          hintStyle: const TextStyle(
            color: Color(0xFF7A7A7A),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFF5C5C5C),
            size: 20,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    ),
  );
}

class _ArchitectHeroIcon extends StatelessWidget {
  const _ArchitectHeroIcon({
    required this.data,
    required this.icon,
    required this.onTap,
  });

  final ResponsivePageData data;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(data.sr(24)),
    child: Container(
      padding: EdgeInsets.all(data.sr(6)),
      decoration: BoxDecoration(
        color: AppColors.isDark(context)
            ? AppColors.darkSurfaceElevated
            : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.isDark(context)
              ? AppColors.darkBorder
              : Colors.white.withValues(alpha: .7),
        ),
      ),
      child: Icon(
        icon,
        color: AppColors.isDark(context)
            ? AppColors.darkText
            : const Color(0xFF2E2D2D),
        size: data.sr(20).clamp(18.0, 22.0),
      ),
    ),
  );
}

class _ArchitectHeroTypoSequence extends StatefulWidget {
  const _ArchitectHeroTypoSequence({
    required this.style,
    this.animateActive = true,
  });

  final TextStyle style;
  final bool animateActive;

  @override
  State<_ArchitectHeroTypoSequence> createState() =>
      _ArchitectHeroTypoSequenceState();
}

class _ArchitectHeroTypoSequenceState extends State<_ArchitectHeroTypoSequence>
    with SingleTickerProviderStateMixin {
  static const _charStepMs = 38;
  static const _pauseMs = 1200;
  static const _waveMs = 800;
  static const _emoji = '📐';
  static const _line1 = 'No. 1 studio for remarkable spaces';
  static const _line2 = 'Design, Present & Deliver';
  static const _line3 = 'Bring remarkable spaces to life';

  late final AnimationController _controller;
  late final int _cycleMs;

  @override
  void initState() {
    super.initState();
    _cycleMs =
        (_line1.length * _charStepMs) +
        _pauseMs +
        (_line2.length * _charStepMs) +
        _waveMs +
        _pauseMs +
        (_line3.length * _charStepMs) +
        _pauseMs;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _cycleMs),
    );
    _syncAnimationState();
  }

  @override
  void didUpdateWidget(covariant _ArchitectHeroTypoSequence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animateActive != widget.animateActive) {
      _syncAnimationState();
    }
  }

  void _syncAnimationState() {
    if (widget.animateActive) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop(canceled: false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _prefix(String source, int count) =>
      source.substring(0, count.clamp(0, source.length));

  @override
  Widget build(BuildContext context) {
    if (!widget.animateActive) {
      return Text(_line3, maxLines: 2, softWrap: true, style: widget.style);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final ms = (_controller.value * _cycleMs).round();
        final line1End = _line1.length * _charStepMs;
        final pause1End = line1End + _pauseMs;
        final line2End = pause1End + (_line2.length * _charStepMs);
        final waveEnd = line2End + _waveMs;
        final pause2End = waveEnd + _pauseMs;

        if (ms <= line1End) {
          return Text(
            _prefix(_line1, (ms / _charStepMs).ceil()),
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
          final visible = (elapsed / _charStepMs).ceil().clamp(
            0,
            _line2.length,
          );
          final typed = _prefix(_line2, visible);
          final emojiVisible = visible >= _line2.length;
          final waveProgress = emojiVisible
              ? ((elapsed - (_line2.length * _charStepMs)) / _waveMs).clamp(
                  0.0,
                  1.0,
                )
              : 0.0;
          final waveAngle = emojiVisible
              ? 0.32 *
                    math.sin(waveProgress * 2.5 * math.pi) *
                    (1.0 - waveProgress * 0.4)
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
        final visible3 = ((ms - pause2End) / _charStepMs).ceil().clamp(
          0,
          _line3.length,
        );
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

class _ArchitectFabricatorQuickActions extends StatelessWidget {
  const _ArchitectFabricatorQuickActions({
    required this.data,
    required this.onDesigns,
    required this.onInspiration,
    required this.onServices,
  });

  final ResponsivePageData data;
  final VoidCallback onDesigns;
  final VoidCallback onInspiration;
  final VoidCallback onServices;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: data.sy(96).clamp(90, 104),
    child: Row(
      children: [
        Expanded(
          child: _ArchitectTexturedAction(
            data: data,
            title: 'Design Library',
            subtitle: 'Manage uploaded design work',
            imageAsset: 'assets/images/architect_design_library_3d.png',
            imageSize: 70,
            imageLeftOffset: 8,
            imageTopOffset: -24,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF07172E), Color(0xFF12355F)],
            ),
            onTap: onDesigns,
          ),
        ),
        SizedBox(width: data.sx(8).clamp(8, 12)),
        Expanded(
          child: _ArchitectTexturedAction(
            data: data,
            title: "Let's Calculate",
            subtitle: 'Estimate tools coming soon',
            imageAsset: 'assets/images/fabricator_calculate_action_icon.png',
            imageSize: 116,
            imageLeftOffset: -12,
            imageTopOffset: -44,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3D8D67), Color(0xFF5DB184)],
            ),
            onTap: onServices,
          ),
        ),
      ],
    ),
  );
}

class _ArchitectTexturedAction extends StatelessWidget {
  const _ArchitectTexturedAction({
    required this.data,
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    required this.imageSize,
    required this.imageLeftOffset,
    required this.imageTopOffset,
    required this.gradient,
    required this.onTap,
  });

  final ResponsivePageData data;
  final String title;
  final String subtitle;
  final String imageAsset;
  final double imageSize;
  final double imageLeftOffset;
  final double imageTopOffset;
  final Gradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(data.sr(18).clamp(14, 20));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(13),
                  vertical: data.sy(11),
                ),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Spacer(),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(14).clamp(12, 14),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .84),
                        fontSize: data.sp(8.8).clamp(7.8, 9.2),
                        height: 1.15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: data.sx(imageLeftOffset),
              top: data.sy(imageTopOffset),
              child: IgnorePointer(
                child: Image.asset(
                  imageAsset,
                  width: data.sr(imageSize),
                  height: data.sr(imageSize),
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

class _DashboardProjectList extends StatelessWidget {
  const _DashboardProjectList({required this.projects, required this.onOpen});

  final List<ArchitectProjectItem> projects;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final recent = latestArchitectDashboardProjects(projects);
    if (recent.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(18),
          child: const Padding(
            padding: EdgeInsets.all(18),
            child: Row(
              children: [
                Icon(
                  Icons.add_circle_outline_rounded,
                  color: _dashboardPrimary,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No projects yet. Add your first project.',
                    style: TextStyle(color: _dashboardMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var index = 0; index < recent.length; index++) ...[
          _DashboardProjectCard(project: recent[index], onTap: onOpen),
          if (index < recent.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _DashboardProjectCard extends StatelessWidget {
  const _DashboardProjectCard({required this.project, required this.onTap});

  final ArchitectProjectItem project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasVisual = project.assetUrls.isNotEmpty;
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox(
                  width: 58,
                  height: 58,
                  child: hasVisual
<<<<<<< HEAD
                      ? Image.network(
                          project.assetUrls.first,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const _ProjectFallback(),
=======
                      ? FirestoreImage(
                          uri: project.assetUrls.first,
                          width: 58,
                          height: 58,
                          fit: BoxFit.cover,
                          placeholder: const _ProjectFallback(),
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
                        )
                      : const _ProjectFallback(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _dashboardText,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      project.client.trim().isEmpty
                          ? '${project.assetUrls.length} visual assets'
                          : project.client,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _dashboardMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4EF),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  project.status,
                  style: const TextStyle(
                    color: _dashboardPrimaryDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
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

class _ProjectFallback extends StatelessWidget {
  const _ProjectFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFEAF4EF),
      child: Icon(Icons.architecture_rounded, color: _dashboardPrimary),
    );
  }
}

class _ArchitectInspirationCarousel extends StatefulWidget {
  const _ArchitectInspirationCarousel({required this.onOpen});

  final VoidCallback onOpen;

  @override
  State<_ArchitectInspirationCarousel> createState() =>
      _ArchitectInspirationCarouselState();
}

class _ArchitectInspirationCarouselState
    extends State<_ArchitectInspirationCarousel> {
  static const _virtualItemCount = 1000000;
  final _controller = PageController(viewportFraction: 1.0);
  Timer? _autoSlideTimer;
  int _currentIndex = 0;
  bool _hasPositionedController = false;
<<<<<<< HEAD
=======
  String _lastWarmupSignature = '';
  List<InspirationGalleryItem> _items = const <InspirationGalleryItem>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final result = await getIt<LoadInspirationCarouselPageUseCase>().call(
      pageSize: 6,
      surface: InspirationFeedSurface.designer,
    );
    if (!mounted) return;
    result.when(
      success: (page) => setState(() {
        _items = page.items;
        _loading = false;
      }),
      failure: (_) => setState(() => _loading = false),
    );
  }

  void _warmVisibleWindow(
    List<InspirationGalleryItem> items,
    int virtualIndex,
  ) {
    if (!mounted || items.isEmpty) return;
    final index = virtualIndex % items.length;
    final uris = <String>[
      for (var offset = 0; offset <= 2; offset++)
        items[(index + offset) % items.length].imageUrl,
    ].where((uri) => uri.trim().isNotEmpty).toList(growable: false);
    final signature = uris.join('|');
    if (signature.isEmpty || signature == _lastWarmupSignature) return;
    _lastWarmupSignature = signature;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        FirestoreImagePrecache.warmUris(context, uris, limit: uris.length),
      );
    });
  }
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

  void _startAutoSlide(int itemCount) {
    if (_autoSlideTimer != null) return;
    _autoSlideTimer?.cancel();
    if (itemCount < 2) return;
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = _currentIndex + 1;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeInOutQuart,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    final state = context.watch<InspirationGalleryCubit>().state;
    final items = state.items
        .where((item) => item.imageUrl.isNotEmpty)
        .take(6)
        .toList();
    if (state.loading && items.isEmpty) {
=======
    final items = _items
        .where((item) => item.imageUrl.isNotEmpty)
        .take(6)
        .toList();
    if (_loading && items.isEmpty) {
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
      return const SizedBox(
        height: 286,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xFFF2F4F3),
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (items.isEmpty) return const SizedBox.shrink();
    _startAutoSlide(items.length);
<<<<<<< HEAD
=======
    _warmVisibleWindow(items, _currentIndex);
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
    final width = MediaQuery.sizeOf(context).width;
    final carouselHeight = (width * .62).clamp(232.0, 300.0);
    if (!_hasPositionedController) {
      _hasPositionedController = true;
      final midpoint = _virtualItemCount ~/ 2;
      final initialPage = midpoint - (midpoint % items.length);
      _currentIndex = initialPage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) {
          _controller.jumpToPage(initialPage);
        }
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: carouselHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: PageView.builder(
              controller: _controller,
              physics: const ClampingScrollPhysics(),
              itemCount: _virtualItemCount,
              onPageChanged: (index) {
                _currentIndex = index;
<<<<<<< HEAD
=======
                _warmVisibleWindow(items, index);
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
                _startAutoSlide(items.length);
              },
              itemBuilder: (context, index) {
                final item = items[index % items.length];
                void openItem() {
                  final cubit = context.read<InspirationGalleryCubit>();
                  context.pushNamed(
                    AppRouter.fabricatorInspirationProductDetails,
                    extra: cubit.buildProductRouteArguments(item),
                  );
                }

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: openItem,
                    onDoubleTap: openItem,
                    borderRadius: BorderRadius.circular(20),
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0x1A0F172A)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x12000000),
                            blurRadius: 5,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: FirestoreImage(
                          uri: item.imageUrl,
                          fit: BoxFit.cover,
                          fadeInDuration: Duration.zero,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 42,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppColors.primaryGrGradient,
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x304F9672),
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onOpen,
                borderRadius: BorderRadius.circular(10),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.photo_library_outlined, color: Colors.white),
                    SizedBox(width: 10),
                    Text(
                      'Inspiration Gallery',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _RecentProjectsCarousel extends StatefulWidget {
  const _RecentProjectsCarousel({required this.projects});

  final List<ArchitectProjectItem> projects;

  @override
  State<_RecentProjectsCarousel> createState() =>
      _RecentProjectsCarouselState();
}

class _RecentProjectsCarouselState extends State<_RecentProjectsCarousel> {
  final _controller = PageController(viewportFraction: .88);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projects = widget.projects
        .where((project) => project.assetUrls.isNotEmpty)
        .take(6)
        .toList(growable: false);
    if (projects.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        SizedBox(
          height: 206,
          child: PageView.builder(
            controller: _controller,
            itemCount: projects.length,
            itemBuilder: (context, index) {
              final project = projects[index];
              final image = project.assetUrls.first;
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
<<<<<<< HEAD
                      Image.network(
                        image,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const ColoredBox(
                              color: Color(0xFFEAF4EF),
                              child: Icon(
                                Icons.image_not_supported_outlined,
                                color: _dashboardPrimary,
                                size: 42,
                              ),
                            ),
=======
                      FirestoreImage(
                        uri: image,
                        fit: BoxFit.cover,
                        placeholder: const ColoredBox(
                          color: Color(0xFFEAF4EF),
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: _dashboardPrimary,
                            size: 42,
                          ),
                        ),
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xCC101B17)],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              project.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${project.assetUrls.length} visual assets · ${project.status}',
                              style: const TextStyle(
                                color: Color(0xFFEAF4EF),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
