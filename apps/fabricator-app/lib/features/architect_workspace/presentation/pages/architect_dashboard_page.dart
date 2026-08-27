import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

const _dashboardPrimary = Color(0xFF4F9672);
const _dashboardPrimaryDark = Color(0xFF3F7F62);
const _dashboardSurface = Color(0xFFFFFFFF);
const _dashboardText = Color(0xFF16222A);
const _dashboardMuted = Color(0xFF5F7380);
const _dashboardBorder = Color(0xFFDCE7EE);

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
  int _selectedView = 0;
  String _leadFilter = 'All';
  String _performanceRange = '30D';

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

  Widget _buildLegacyDashboard(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) => SafeArea(
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 18 * (1 - value)),
              child: child,
            ),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(32, 18, 32, 122),
            children: [
              Row(
                children: [
                  _CircleButton(
                    icon: Icons.menu_rounded,
                    onTap: widget.onMenuTap ?? () {},
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Good morning, ${_store.profileName}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: _dashboardText,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          _store.profileRole,
                          style: TextStyle(color: _dashboardMuted),
                        ),
                      ],
                    ),
                  ),
                  _CircleButton(onTap: () => _showNotifications(context)),
                ],
              ),
              const SizedBox(height: 20),
              _ProfileHero(
                store: _store,
                strength: _profileStrength,
                onTap: widget.onOpenProfile ?? () {},
              ),
              const SizedBox(height: 18),
              _ArchitectQuickActions(
                onDesigns: widget.onOpenDesigns ?? () {},
                onProjects: widget.onOpenProjects ?? () {},
                onProfile: widget.onOpenProfile ?? () {},
                onInspiration: widget.onOpenInspiration ?? () {},
              ),
              const SizedBox(height: 22),
              _Header(
                title: 'Recent projects',
                action: 'View all',
                onTap: widget.onOpenProjects ?? () {},
              ),
              const SizedBox(height: 10),
              _RecentProjectsCarousel(projects: _store.projects),
              const SizedBox(height: 22),
              _Header(
                title: 'Recent inquiries',
                action: 'View all',
                onTap: () => _message('Opening homeowner inquiries'),
              ),
              const SizedBox(height: 10),
              _ArchitectRecentInquiries(
                stream: _inquiriesStream(),
                onOpen: (doc) => _inquiryLead(doc).onTap(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int get _profileStrength {
    var completed = 0;
    if (_store.profileName.trim().isNotEmpty) completed++;
    if (_store.profileRole.trim().isNotEmpty) completed++;
    if (_store.profileBio.trim().isNotEmpty) completed++;
    if (_store.profilePhotoUrl.trim().isNotEmpty) completed++;
    if (_store.portfolio.isNotEmpty) completed++;
    if (_store.projects.isNotEmpty) completed++;
    if (_store.designs.isNotEmpty) completed++;
    if (_store.completePackageRate.trim().isNotEmpty &&
        _store.drawingsRate.trim().isNotEmpty) {
      completed++;
    }
    return ((completed / 8) * 100).round();
  }

  Future<void> _showNotifications(BuildContext context) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _dashboardSurface,
      builder: (sheetContext) =>
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .where('targetUserId', isEqualTo: uid)
                .snapshots(),
            builder: (context, snapshot) {
              final docs = [...?snapshot.data?.docs]
                ..sort(
                  (a, b) =>
                      _notificationTime(b).compareTo(_notificationTime(a)),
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
                        const Text(
                          'Notifications are temporarily unavailable.',
                        ),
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

  Widget _overview() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: _inquiriesStream(),
    builder: (context, snapshot) {
      final inquiries =
          snapshot.data?.docs ??
          const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      final recent = inquiries.take(2).toList();
      return Column(
        key: const ValueKey('overview'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'New leads',
                  value: '${inquiries.length}',
                  icon: Icons.inbox_outlined,
                  highlighted: true,
                  onTap: () => setState(() => _selectedView = 1),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _Metric(
                  label: 'Active projects',
                  value: '${_store.projects.length}',
                  icon: Icons.architecture,
                  onTap: () => _message('Opening your active projects'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'Portfolio views',
                  value: '${_store.portfolio.length}',
                  icon: Icons.visibility_outlined,
                  onTap: () => _message('Portfolio analytics opened'),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _Metric(
                  label: 'Client rating',
                  value: '—',
                  icon: Icons.star_outline,
                  onTap: () => _message('Client reviews opened'),
                ),
              ),
            ],
          ),
          if (_store.projects.any(
            (project) => project.assetUrls.isNotEmpty,
          )) ...[
            const SizedBox(height: 24),
            _Header(
              title: 'Recent projects',
              action: 'View all',
              onTap: () => _message('Opening your recent projects'),
            ),
            const SizedBox(height: 10),
            _RecentProjectsCarousel(projects: _store.projects),
          ],
          const SizedBox(height: 24),
          _Header(
            title: 'Recent inquiries',
            action: 'View all',
            onTap: () => setState(() => _selectedView = 1),
          ),
          const SizedBox(height: 10),
          if (recent.isEmpty)
            const Text(
              'No homeowner inquiries yet.',
              style: TextStyle(color: _dashboardMuted),
            )
          else
            ...recent.map((doc) => _inquiryLead(doc)),
        ],
      );
    },
  );

  Stream<QuerySnapshot<Map<String, dynamic>>> _inquiriesStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('architect_inquiries')
        .where('architectUid', isEqualTo: uid)
        .snapshots();
  }

  _Lead _inquiryLead(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final name = (data['homeownerName'] ?? data['name'] ?? 'Homeowner')
        .toString();
    final detail =
        (data['projectType'] ?? data['message'] ?? 'New consultation request')
            .toString();
    final status = (data['status'] ?? 'New').toString();
    return _Lead(
      name: name,
      detail: detail,
      status: status,
      onTap: () => _message('Inquiry opened'),
    );
  }

  Widget _leads() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _inquiriesStream(),
      builder: (context, snapshot) {
        final inquiries =
            snapshot.data?.docs ??
            const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        final filters = ['All', 'New', 'Review', 'Quoted'];
        final filtered = _leadFilter == 'All'
            ? inquiries
            : inquiries
                  .where(
                    (doc) =>
                        (doc.data()['status'] ?? '').toString().toLowerCase() ==
                        _leadFilter.toLowerCase(),
                  )
                  .toList();
        return Column(
          key: const ValueKey('leads'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Homeowner inquiries',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _dashboardText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${filtered.length} inquiries',
              style: const TextStyle(color: _dashboardMuted),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in filters)
                    _Filter(
                      label: item,
                      selected: _leadFilter == item,
                      onTap: () => setState(() => _leadFilter = item),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              const Text(
                'No inquiries in this view.',
                style: TextStyle(color: _dashboardMuted),
              )
            else
              ...filtered.map((doc) => _inquiryLead(doc)),
          ],
        );
      },
    );
  }

  Widget _portfolio() => Column(
    key: const ValueKey('portfolio'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Header(
        title: 'Your studio portfolio',
        action: 'Add project',
        onTap: () => _message('Portfolio upload selected'),
      ),
      const SizedBox(height: 12),
      if (_store.portfolio.isEmpty)
        const Text(
          'Add a portfolio project to showcase your work.',
          style: TextStyle(color: _dashboardMuted),
        )
      else
        SizedBox(
          height: 218,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final item in _store.portfolio)
                _Portfolio(
                  title: item.title,
                  detail: item.detail,
                  image: item.imagePath ?? '',
                ),
            ],
          ),
        ),
      const SizedBox(height: 20),
      _Action(
        icon: Icons.add_photo_alternate_outlined,
        title: 'Add another project',
        detail: 'Increase your profile visibility',
        onTap: () => _message('Portfolio upload selected'),
      ),
    ],
  );

  void _message(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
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
                      'Welcome back, architect',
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
        label: 'Open architect profile',
        child: Material(
          color: AppColors.primaryGrStart,
          shape: const CircleBorder(),
          elevation: 3,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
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

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.store,
    required this.strength,
    required this.onTap,
  });
  final ArchitectWorkspaceStore store;
  final int strength;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: _dashboardPrimaryDark,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: Color(0xFFEAF4EF),
                  // child: Icon(Icons.architecture, color: _dashboardPrimaryDark),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.studioName,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        store.profileRole,
                        style: TextStyle(
                          color: Color(0xFFD8E9DF),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // const Icon(
                //   Icons.arrow_forward_ios,
                //   color: Colors.white70,
                //   size: 15,
                // ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Profile strength',
                  style: TextStyle(color: Color(0xFFD8E9DF), fontSize: 12),
                ),
                Text(
                  '$strength%',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: strength / 100,
                minHeight: 7,
                color: Colors.white,
                backgroundColor: Color(0x5586B99E),
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Add your portfolio, designs, and sq. ft. rates to unlock more homeowner leads.',
              style: TextStyle(
                color: Color(0xFFEAF4EF),
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SegmentedControl extends StatelessWidget {
  const _SegmentedControl({required this.selected, required this.onChanged});
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const labels = ['Overview', 'Leads', 'Portfolio'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EFEB),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected == i
                        ? _dashboardSurface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected == i ? _dashboardText : _dashboardMuted,
                      fontSize: 12,
                      fontWeight: selected == i
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.action,
    required this.onTap,
  });
  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: _dashboardText,
        ),
      ),
      TextButton(
        onPressed: onTap,
        child: Text(
          action,
          style: const TextStyle(
            color: _dashboardPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class _ArchitectQuickActions extends StatelessWidget {
  const _ArchitectQuickActions({
    required this.onDesigns,
    required this.onProjects,
    required this.onProfile,
    required this.onInspiration,
  });

  final VoidCallback onDesigns;
  final VoidCallback onProjects;
  final VoidCallback onProfile;
  final VoidCallback onInspiration;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 196,
      child: GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.72,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _QuickAction(
            icon: Icons.design_services_rounded,
            title: 'Design library',
            detail: 'Review submissions',
            onTap: onDesigns,
          ),
          _QuickAction(
            icon: Icons.auto_awesome_mosaic_rounded,
            title: 'Inspiration gallery',
            detail: 'Explore design ideas',
            onTap: onInspiration,
          ),
          _QuickAction(
            icon: Icons.folder_copy_outlined,
            title: 'Projects',
            detail: 'Manage visual work',
            onTap: onProjects,
          ),
          _QuickAction(
            icon: Icons.person_outline_rounded,
            title: 'Profile',
            detail: 'Update your practice',
            onTap: onProfile,
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: _dashboardPrimary, size: 22),
              const SizedBox(height: 7),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _dashboardText,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _dashboardMuted, fontSize: 9),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchitectRecentInquiries extends StatelessWidget {
  const _ArchitectRecentInquiries({required this.stream, required this.onOpen});

  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final ValueChanged<QueryDocumentSnapshot<Map<String, dynamic>>> onOpen;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final docs =
            snapshot.data?.docs.take(3).toList(growable: false) ??
            const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        if (docs.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No homeowner inquiries yet. New requests will appear here automatically.',
                style: TextStyle(color: _dashboardMuted),
              ),
            ),
          );
        }
        return Column(
          children: [
            for (final doc in docs) ...[
              _InquiryPreview(data: doc.data(), onTap: () => onOpen(doc)),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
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
                      ? Image.network(
                          project.assetUrls.first,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const _ProjectFallback(),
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

class _InquiryPreview extends StatelessWidget {
  const _InquiryPreview({required this.data, required this.onTap});

  final Map<String, dynamic> data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = (data['homeownerName'] ?? data['name'] ?? 'Homeowner')
        .toString();
    final detail = (data['projectType'] ?? data['message'] ?? 'New inquiry')
        .toString();
    final status = (data['status'] ?? 'New').toString();
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFEAF4EF),
          child: Icon(Icons.person_outline_rounded, color: _dashboardPrimary),
        ),
        title: Text(
          name,
          style: const TextStyle(
            color: _dashboardText,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _dashboardMuted, fontSize: 12),
        ),
        trailing: Text(
          status,
          style: const TextStyle(
            color: _dashboardPrimaryDark,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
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
    final state = context.watch<InspirationGalleryCubit>().state;
    final items = state.items
        .where((item) => item.imageUrl.isNotEmpty)
        .take(6)
        .toList();
    if (state.loading && items.isEmpty) {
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

class _Lead extends StatelessWidget {
  const _Lead({
    required this.name,
    required this.detail,
    required this.status,
    required this.onTap,
  });
  final String name;
  final String detail;
  final String status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFEAF4EF),
                child: Icon(Icons.person_outline, color: _dashboardPrimary),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _dashboardText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _dashboardMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4EF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  status,
                  style: const TextStyle(
                    color: _dashboardPrimaryDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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

class _Filter extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _dashboardPrimary : _dashboardSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? _dashboardPrimary : _dashboardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : _dashboardMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

class _PerformanceCard extends StatelessWidget {
  const _PerformanceCard({
    required this.selectedRange,
    required this.onRangeChanged,
  });

  final String selectedRange;
  final ValueChanged<String> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    const ranges = ['7D', '30D', '90D'];
    final heights = selectedRange == '7D'
        ? [34.0, 48.0, 42.0, 64.0, 52.0, 72.0, 60.0]
        : selectedRange == '90D'
        ? [42.0, 58.0, 50.0, 78.0, 66.0, 86.0, 74.0]
        : [30.0, 44.0, 38.0, 62.0, 48.0, 70.0, 56.0];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: _dashboardPrimaryDark,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x180F172A),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Studio performance',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Profile reach and inquiries',
                    style: TextStyle(color: Color(0xFFD8E9DF), fontSize: 11),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.trending_up, color: Color(0xFFEAF4EF), size: 14),
                    SizedBox(width: 4),
                    Text(
                      '+18%',
                      style: TextStyle(
                        color: Color(0xFFEAF4EF),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 86,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < heights.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    width: 20,
                    height: heights[i],
                    decoration: BoxDecoration(
                      color: i == heights.length - 2
                          ? Colors.white
                          : const Color(0x8899C8AE),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final range in ranges)
                GestureDetector(
                  onTap: () => onRangeChanged(range),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selectedRange == range
                          ? Colors.white
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      range,
                      style: TextStyle(
                        color: selectedRange == range
                            ? _dashboardPrimaryDark
                            : const Color(0xFFD8E9DF),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Portfolio extends StatelessWidget {
  const _Portfolio({
    required this.title,
    required this.detail,
    required this.image,
  });
  final String title;
  final String detail;
  final String image;

  @override
  Widget build(BuildContext context) => Container(
    width: 220,
    margin: const EdgeInsets.only(right: 12),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: _dashboardSurface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _dashboardBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x100F172A),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: image.trim().isEmpty
              ? const ColoredBox(
                  color: Color(0xFFEAF4EF),
                  child: Center(
                    child: Icon(
                      Icons.architecture,
                      color: _dashboardPrimaryDark,
                      size: 42,
                    ),
                  ),
                )
              : Image.asset(image, fit: BoxFit.cover, width: double.infinity),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _dashboardText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                style: const TextStyle(fontSize: 11, color: _dashboardMuted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.icon,
    this.highlighted = false,
    this.onTap,
  });
  final String label;
  final String value;
  final IconData icon;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: highlighted ? const Color(0xFFEAF4EF) : _dashboardSurface,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _dashboardPrimary, size: 22),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w700,
                color: _dashboardText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: _dashboardMuted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFEAF4EF),
        child: Icon(icon, color: _dashboardPrimary),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: _dashboardText,
        ),
      ),
      subtitle: Text(detail, style: const TextStyle(color: _dashboardMuted)),
      trailing: const Icon(Icons.chevron_right, color: _dashboardMuted),
      onTap: onTap,
    ),
  );
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.onTap,
    this.icon = Icons.notifications_none,
  });
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(24),
    child: Container(
      width: 36,
      height: 36,
      decoration: const BoxDecoration(
        color: _dashboardSurface,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: _dashboardText, size: 19),
    ),
  );
}
