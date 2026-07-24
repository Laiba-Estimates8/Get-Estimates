import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/notification_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/services/notification_sound.dart';
import 'package:office_suite/services/attendance_service.dart';
import 'package:office_suite/models/chat_models.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/app_logo.dart';
import 'package:office_suite/screens/employee_profile_screen.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/core/logging/route_logging.dart';
import 'package:office_suite/features/profile_completion/presentation/widgets/profile_completion_reminder_host.dart';

void _attendanceUiLog(String message) {
  OfficeSuiteLogger.attendance(message);
}

/// Responsive dashboard shell.
///
/// Expanded -> persistent left sidebar
/// Medium   -> compact rail + top bar
/// Compact  -> app bar + drawer
class DashboardScaffold extends StatefulWidget {
  const DashboardScaffold({
    super.key,
    required this.title,
    required this.icon,
    required this.subtitle,
    this.capabilities,
    required this.role,
    required this.modules,
    required this.child,
    this.onModuleSelected,
    this.selectedRoute,
  });

  final String title;
  final IconData icon;
  final String subtitle;
  final List<String>? capabilities;
  final String role;
  final List<ModuleNavItem> modules;
  final Widget child;
  final void Function(String route)? onModuleSelected;
  final String? selectedRoute;

  @override
  State<DashboardScaffold> createState() => _DashboardScaffoldState();
}

class _DashboardScaffoldState extends State<DashboardScaffold> {
  @override
  Widget build(BuildContext context) {
    final userId = AuthService().currentUser?.uid;
    OfficeSuiteLogger.page(
      'dashboard_scaffold_build title=${widget.title} role=${widget.role} '
      'selectedRoute=${widget.selectedRoute ?? '__home__'} '
      'uid=$userId',
    );
    final layout = switch (AppBreakpoints.of(context)) {
      ScreenTier.expanded => _ExpandedLayout(sidebarWidth: 240, widget: widget),
      ScreenTier.medium => _MediumLayout(widget: widget),
      ScreenTier.compact => _NarrowLayout(widget: widget),
    };
    if (userId == null || userId.isEmpty) return layout;
    return ProfileCompletionReminderHost(
      key: ValueKey('profile-completion-reminder-$userId'),
      userId: userId,
      role: widget.role,
      child: layout,
    );
  }
}

// ── Expanded layout (persistent sidebar) ─────────────────────────────────────

class _ExpandedLayout extends StatelessWidget {
  const _ExpandedLayout({required this.sidebarWidth, required this.widget});
  final double sidebarWidth;
  final DashboardScaffold widget;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          SizedBox(
            width: sidebarWidth,
            child: _Sidebar(widget: widget),
          ),
          // ── Content ───────────────────────────────────────────────────
          Expanded(
            child: Column(
              children: [
                _TopBar(widget: widget),
                if (_showDailyStatusBanner(widget.role))
                  _DailyStatusBanner(role: widget.role),
                Expanded(
                  child: _FseWorkGate(
                    role: widget.role,
                    child: AnimatedSwitcher(
                      duration: AppDuration.normal,
                      transitionBuilder: (child, anim) =>
                          FadeTransition(opacity: anim, child: child),
                      layoutBuilder: _topAlignedSwitcherLayout,
                      child: KeyedSubtree(
                        key: ValueKey(widget.selectedRoute ?? '__home__'),
                        child: widget.child,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Top-aligned variant of [AnimatedSwitcher.defaultLayoutBuilder].
///
/// The default builder uses `Stack(alignment: Alignment.center)`, which
/// vertically centres pages whose content is shorter than the viewport (for
/// example the Salary Logs screen while it is still loading or showing an
/// error). Top-alignment makes every module screen pin to the top of the
/// content area like a normal scroll view.
Widget _topAlignedSwitcherLayout(
  Widget? currentChild,
  List<Widget> previousChildren,
) {
  return Stack(
    alignment: Alignment.topCenter,
    children: <Widget>[
      ...previousChildren,
      if (currentChild != null) Positioned.fill(child: currentChild),
    ],
  );
}

// ── Medium layout (drawer) ───────────────────────────────────────────────────

class _MediumLayout extends StatelessWidget {
  const _MediumLayout({required this.widget});
  final DashboardScaffold widget;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const _ScreenLottieAccent(size: 34),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          _HeaderMessageButton(
            role: widget.role,
            currentRoute: widget.selectedRoute,
            onMessageTap: (route) => widget.onModuleSelected?.call(route),
          ),
          const SizedBox(width: 2),
          _HeaderNotificationButton(
            role: widget.role,
            currentRoute: widget.selectedRoute,
            onNotificationTap: (route) => widget.onModuleSelected?.call(route),
          ),
          const SizedBox(width: 4),
          const _LogoutButton(iconOnly: true, iconColor: Colors.white70),
          const SizedBox(width: 6),
        ],
      ),
      drawer: Drawer(
        width: 250,
        child: _Sidebar(widget: widget, insideDrawer: true),
      ),
      body: Column(
        children: [
          if (_showDailyStatusBanner(widget.role))
            _DailyStatusBanner(role: widget.role),
          Expanded(
            child: _FseWorkGate(
              role: widget.role,
              child: AnimatedSwitcher(
                duration: AppDuration.normal,
                transitionBuilder: (child, anim) =>
                    FadeTransition(opacity: anim, child: child),
                layoutBuilder: _topAlignedSwitcherLayout,
                child: KeyedSubtree(
                  key: ValueKey(widget.selectedRoute ?? '__home__'),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Narrow layout (drawer) ────────────────────────────────────────────────────

class _NarrowLayout extends StatelessWidget {
  const _NarrowLayout({required this.widget});
  final DashboardScaffold widget;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const _ScreenLottieAccent(size: 32),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          _HeaderMessageButton(
            role: widget.role,
            currentRoute: widget.selectedRoute,
            onMessageTap: (route) => widget.onModuleSelected?.call(route),
          ),
          const SizedBox(width: 2),
          _HeaderNotificationButton(
            role: widget.role,
            currentRoute: widget.selectedRoute,
            onNotificationTap: (route) => widget.onModuleSelected?.call(route),
          ),
          const SizedBox(width: 4),
          const _LogoutButton(iconOnly: true, iconColor: Colors.white70),
          const SizedBox(width: 6),
        ],
      ),
      drawer: Drawer(
        width: 230,
        child: _Sidebar(widget: widget, insideDrawer: true),
      ),
      body: Column(
        children: [
          if (_showDailyStatusBanner(widget.role))
            _DailyStatusBanner(role: widget.role),
          Expanded(
            child: _FseWorkGate(
              role: widget.role,
              child: AnimatedSwitcher(
                duration: AppDuration.normal,
                transitionBuilder: (child, anim) =>
                    FadeTransition(opacity: anim, child: child),
                layoutBuilder: _topAlignedSwitcherLayout,
                child: KeyedSubtree(
                  key: ValueKey(widget.selectedRoute ?? '__home__'),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sidebar ───────────────────────────────────────────────────────────────────

class _Sidebar extends StatefulWidget {
  const _Sidebar({required this.widget, this.insideDrawer = false});
  final DashboardScaffold widget;
  final bool insideDrawer;

  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bgAnim;

  @override
  void initState() {
    super.initState();
    _bgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bgAnim.dispose();
    super.dispose();
  }

  Future<void> _openMyProfile(BuildContext context, String? uid) async {
    if (uid == null) return;
    final users = FirebaseFirestore.instance.collection('users');
    final authUser = AuthService().currentUser;
    final authEmail = authUser?.email?.trim() ?? '';
    final traceId = OfficeSuiteLogger.ensureTraceId('dashboard');
    final stopwatch = Stopwatch()..start();
    var lookupMode = 'direct_doc';

    DocumentSnapshot<Map<String, dynamic>>? snap;
    Map<String, dynamic> data = <String, dynamic>{};

    OfficeSuiteLogger.info('firestore_query_start', <String, Object?>{
      'feature': 'dashboard',
      'route': widget.widget.selectedRoute ?? '__dashboard__',
      'uid': uid,
      'owner': '_DashboardScaffoldState',
      'collection': 'users',
      'query': 'open_my_profile_lookup',
      'hasAuthEmail': authEmail.isNotEmpty,
      'traceId': traceId,
    });

    try {
      final direct = await users.doc(uid).get();
      if (direct.exists) {
        snap = direct;
        data = direct.data() ?? <String, dynamic>{};
      } else {
        lookupMode = 'query_by_uid';
        final byUid = await users.where('uid', isEqualTo: uid).limit(1).get();
        if (byUid.docs.isNotEmpty) {
          snap = byUid.docs.first;
          data = snap.data() ?? <String, dynamic>{};
        } else if (authEmail.isNotEmpty) {
          lookupMode = 'query_by_email';
          final byEmail = await users
              .where('email', isEqualTo: authEmail)
              .limit(1)
              .get();
          if (byEmail.docs.isNotEmpty) {
            snap = byEmail.docs.first;
            data = snap.data() ?? <String, dynamic>{};
          }
        }
      }
    } catch (error, stackTrace) {
      stopwatch.stop();
      OfficeSuiteLogger.error(
        'firestore_query_error',
        <String, Object?>{
          'feature': 'dashboard',
          'route': widget.widget.selectedRoute ?? '__dashboard__',
          'uid': uid,
          'owner': '_DashboardScaffoldState',
          'collection': 'users',
          'query': 'open_my_profile_lookup',
          'lookupMode': lookupMode,
          'hasAuthEmail': authEmail.isNotEmpty,
          'durationMs': stopwatch.elapsedMilliseconds,
          'traceId': traceId,
        },
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }

    if (data.isEmpty) {
      stopwatch.stop();
      OfficeSuiteLogger.info('firestore_query_empty', <String, Object?>{
        'feature': 'dashboard',
        'route': widget.widget.selectedRoute ?? '__dashboard__',
        'uid': uid,
        'owner': '_DashboardScaffoldState',
        'collection': 'users',
        'query': 'open_my_profile_lookup',
        'lookupMode': lookupMode,
        'hasAuthEmail': authEmail.isNotEmpty,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      });
      final inferredEmployeeId = authEmail.contains('@')
          ? authEmail.split('@').first.toUpperCase()
          : uid;
      data = <String, dynamic>{
        'uid': uid,
        'email': authEmail,
        'employeeId': inferredEmployeeId,
        'role': widget.widget.role,
        'name': inferredEmployeeId,
        'fullName': inferredEmployeeId,
        'isActive': true,
      };
      OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
        'feature': 'dashboard',
        'route': widget.widget.selectedRoute ?? '__dashboard__',
        'uid': uid,
        'owner': '_DashboardScaffoldState',
        'collection': 'users',
        'operation': 'bootstrap_profile_document',
        'hasAuthEmail': authEmail.isNotEmpty,
        'traceId': traceId,
      });
      await users.doc(uid).set(data, SetOptions(merge: true));
      OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
        'feature': 'dashboard',
        'route': widget.widget.selectedRoute ?? '__dashboard__',
        'uid': uid,
        'owner': '_DashboardScaffoldState',
        'collection': 'users',
        'operation': 'bootstrap_profile_document',
        'hasAuthEmail': authEmail.isNotEmpty,
        'traceId': traceId,
      });
    } else if (snap != null && snap.id != uid) {
      stopwatch.stop();
      OfficeSuiteLogger.info('firestore_query_success', <String, Object?>{
        'feature': 'dashboard',
        'route': widget.widget.selectedRoute ?? '__dashboard__',
        'uid': uid,
        'owner': '_DashboardScaffoldState',
        'collection': 'users',
        'query': 'open_my_profile_lookup',
        'lookupMode': lookupMode,
        'resolvedDocumentId': 'alternate_doc',
        'hasAuthEmail': authEmail.isNotEmpty,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      });
      OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
        'feature': 'dashboard',
        'route': widget.widget.selectedRoute ?? '__dashboard__',
        'uid': uid,
        'owner': '_DashboardScaffoldState',
        'collection': 'users',
        'operation': 'mirror_profile_document_to_uid',
        'hasAuthEmail': authEmail.isNotEmpty,
        'traceId': traceId,
      });
      await users.doc(uid).set({
        ...data,
        'uid': uid,
        if (authEmail.isNotEmpty) 'email': authEmail,
      }, SetOptions(merge: true));
      OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
        'feature': 'dashboard',
        'route': widget.widget.selectedRoute ?? '__dashboard__',
        'uid': uid,
        'owner': '_DashboardScaffoldState',
        'collection': 'users',
        'operation': 'mirror_profile_document_to_uid',
        'hasAuthEmail': authEmail.isNotEmpty,
        'traceId': traceId,
      });
    } else {
      stopwatch.stop();
      OfficeSuiteLogger.info('firestore_query_success', <String, Object?>{
        'feature': 'dashboard',
        'route': widget.widget.selectedRoute ?? '__dashboard__',
        'uid': uid,
        'owner': '_DashboardScaffoldState',
        'collection': 'users',
        'query': 'open_my_profile_lookup',
        'lookupMode': lookupMode,
        'resolvedDocumentId': 'uid_doc',
        'hasAuthEmail': authEmail.isNotEmpty,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      });
    }

    final role = (data['role'] as String?)?.trim().isNotEmpty == true
        ? (data['role'] as String).trim()
        : widget.widget.role;
    final fullName = (data['fullName'] as String?)?.trim() ?? '';
    final userName = (data['name'] as String?)?.trim() ?? '';
    final fallbackName = authEmail.isNotEmpty
        ? authEmail.split('@').first
        : 'Me';
    final name = fullName.isNotEmpty
        ? fullName
        : (userName.isNotEmpty ? userName : fallbackName);
    final employeeId =
        (data['employeeId'] as String?)?.trim().isNotEmpty == true
        ? (data['employeeId'] as String).trim()
        : uid;
    final baseSalary = (data['baseSalary'] as num?)?.toDouble();
    if (!context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EmployeeProfileScreen(
          userId: uid,
          name: name,
          role: role,
          employeeId: employeeId,
          overrideBaseSalary: baseSalary,
          isSelf: true,
          canEdit: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final dashboard = widget.widget;

    return AnimatedBuilder(
      animation: _bgAnim,
      builder: (context, _) {
        final t = _bgAnim.value;
        final primaryMid =
            Color.lerp(
              AppColors.primary,
              AppColors.primaryHover,
              0.22 + (0.18 * t),
            ) ??
            AppColors.primary;
        final primaryDeep =
            Color.lerp(
              AppColors.primary,
              const Color(0xFF0F2F24),
              0.32 + (0.12 * t),
            ) ??
            AppColors.primary;

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryDeep, primaryMid, AppColors.primary],
              stops: const [0.0, 0.55, 1.0],
            ),
            border: Border(
              right: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -60 + (8 * math.sin(t * math.pi * 2)),
                right: -60 + (10 * math.cos(t * math.pi * 2)),
                child: const _SidebarDecorCircle(size: 230, opacity: 0.07),
              ),
              Positioned(
                bottom: -80 + (10 * math.cos(t * math.pi * 2)),
                left: -44 + (8 * math.sin(t * math.pi * 2)),
                child: const _SidebarDecorCircle(size: 260, opacity: 0.05),
              ),
              Positioned(
                top: MediaQuery.of(context).size.height * (0.34 + (0.02 * t)),
                left: -36 + (6 * math.cos(t * math.pi * 2)),
                child: const _SidebarDecorCircle(size: 140, opacity: 0.08),
              ),
              Column(
                children: [
                  // ── Brand ────────────────────────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.32),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Center(child: AppLogo(size: 30)),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Office Suite',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (widget.insideDrawer)
                              IconButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                tooltip: 'Close menu',
                                icon: const Icon(
                                  Icons.menu_rounded,
                                  color: Colors.white,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        // Role badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                dashboard.icon,
                                color: Colors.white70,
                                size: 13,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  dashboard.title,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(color: Color(0x20FFFFFF), height: 1),

                  // ── Nav items ────────────────────────────────────────────────
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: [
                        // Home item
                        _SidebarNavItem(
                          icon: Icons.dashboard_outlined,
                          label: 'Dashboard',
                          isSelected: dashboard.selectedRoute == null,
                          onTap: () {
                            if (widget.insideDrawer) Navigator.pop(context);
                            final didRequest =
                                dashboard.onModuleSelected != null &&
                                OfficeSuiteRouteLogger.requestModuleChange(
                                  fromRoute:
                                      dashboard.selectedRoute ??
                                      OfficeSuiteLogger.homeRoute,
                                  toRoute: OfficeSuiteLogger.homeRoute,
                                  role: dashboard.role,
                                  uid: user?.uid,
                                  onSelect: dashboard.onModuleSelected!,
                                );
                            if (didRequest) {
                              OfficeSuiteLogger.nav(
                                'sidebar_select from=${dashboard.selectedRoute ?? OfficeSuiteLogger.homeRoute} '
                                'to=${OfficeSuiteLogger.homeRoute} role=${dashboard.role} uid=${user?.uid}',
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                          child: Text(
                            'MODULES',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.4),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        ...dashboard.modules.map(
                          (m) => _SidebarNavItem(
                            icon: m.icon,
                            label: m.label,
                            isSelected: dashboard.selectedRoute == m.route,
                            onTap: () {
                              if (widget.insideDrawer) Navigator.pop(context);
                              final didRequest =
                                  dashboard.onModuleSelected != null &&
                                  OfficeSuiteRouteLogger.requestModuleChange(
                                    fromRoute:
                                        dashboard.selectedRoute ??
                                        OfficeSuiteLogger.homeRoute,
                                    toRoute: m.route,
                                    role: dashboard.role,
                                    uid: user?.uid,
                                    onSelect: dashboard.onModuleSelected!,
                                  );
                              if (didRequest) {
                                OfficeSuiteLogger.nav(
                                  'sidebar_select from=${dashboard.selectedRoute ?? OfficeSuiteLogger.homeRoute} '
                                  'to=${m.route} role=${dashboard.role} uid=${user?.uid}',
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(color: Color(0x20FFFFFF), height: 1),

                  // ── User info + logout ────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Tooltip(
                              message: 'My Profile',
                              child: _SidebarUserAvatar(uid: user?.uid),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: TextButton(
                                  onPressed: () =>
                                      _openMyProfile(context, user?.uid),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    alignment: Alignment.centerLeft,
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.10,
                                    ),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      side: BorderSide(
                                        color: Colors.white.withValues(
                                          alpha: 0.18,
                                        ),
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              user?.email
                                                      ?.split('@')
                                                      .first
                                                      .toUpperCase() ??
                                                  '',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const Text(
                                              'My Profile',
                                              style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const _LogoutButton(
                              iconOnly: true,
                              iconColor: Colors.white70,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SidebarDecorCircle extends StatelessWidget {
  const _SidebarDecorCircle({required this.size, required this.opacity});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: opacity),
          width: 1.4,
        ),
      ),
    );
  }
}

class _FseWorkGate extends StatelessWidget {
  const _FseWorkGate({required this.role, required this.child});

  final String role;
  final Widget child;

  bool get _isFse => isFseRoleKey(role);

  @override
  Widget build(BuildContext context) {
    if (!_isFse) return child;

    return StreamBuilder<Object?>(
      stream: AuthService().authStateChanges,
      builder: (context, authSnap) {
        final uid = AuthService().currentUser?.uid;
        _attendanceUiLog(
          '_FseWorkGate authState=${authSnap.connectionState} uid=$uid role=$role',
        );
        if (uid == null || uid.trim().isEmpty) return child;

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
          stream: AttendanceService().streamTodayDisplayRecord(uid),
          builder: (context, snap) {
            var unlocked = false;
            var hasActiveShift = false;
            var hasLocation = false;
            final active = snap.data;
            _attendanceUiLog(
              '_FseWorkGate attendanceSnapshot uid=$uid hasDoc=${active != null} '
              'selected=${active?.id}',
            );
            if (active != null) {
              final data = active.data() ?? <String, dynamic>{};
              final checkIn = (data['checkIn'] as Timestamp?)?.toDate();
              final checkOut = (data['checkOut'] as Timestamp?)?.toDate();
              hasActiveShift = checkIn != null && checkOut == null;
              hasLocation =
                  data['latitude'] != null && data['longitude'] != null;
              unlocked = hasActiveShift && hasLocation;
              _attendanceUiLog(
                '_FseWorkGate selectedDoc=${active.id} uid=$uid '
                'hasActiveShift=$hasActiveShift hasLocation=$hasLocation unlocked=$unlocked',
              );
            }

            if (unlocked) return child;

            return Stack(
              children: [
                child,
                Positioned.fill(
                  child: AbsorbPointer(
                    absorbing: true,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                      child: Container(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 420),
                    margin: const EdgeInsets.all(20),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.error,
                          size: 22,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Access locked for FSE',
                          style: AppText.h3,
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 6),
                        Text(
                          hasActiveShift && !hasLocation
                              ? 'Location is missing for this shift. Tap Take Location to continue.'
                              : 'Tap Check In and allow location to continue.',
                          style: AppText.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 12),
                        _FseOverlayActions(
                          uid: uid,
                          hasActiveShift: hasActiveShift,
                          hasLocation: hasLocation,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _FseOverlayActions extends StatefulWidget {
  const _FseOverlayActions({
    required this.uid,
    required this.hasActiveShift,
    required this.hasLocation,
  });

  final String uid;
  final bool hasActiveShift;
  final bool hasLocation;

  @override
  State<_FseOverlayActions> createState() => _FseOverlayActionsState();
}

class _FseOverlayActionsState extends State<_FseOverlayActions> {
  final AttendanceService _attendanceService = AttendanceService();
  bool _loadingCheckIn = false;
  bool _loadingLocation = false;

  Future<void> _handleCheckIn() async {
    if (_loadingCheckIn || widget.hasActiveShift) return;
    setState(() => _loadingCheckIn = true);
    try {
      await _attendanceService.autoCheckInFSE(widget.uid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Checked in. Complete location if still needed.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Check-in failed: $e')));
    } finally {
      if (mounted) setState(() => _loadingCheckIn = false);
    }
  }

  Future<void> _handleTakeLocation() async {
    if (_loadingLocation || !widget.hasActiveShift || widget.hasLocation) {
      return;
    }
    setState(() => _loadingLocation = true);
    try {
      await _attendanceService.captureLocationForToday(widget.uid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location captured successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Take location failed: $e')));
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canCheckIn = !widget.hasActiveShift;
    final canTakeLocation = widget.hasActiveShift && !widget.hasLocation;

    return LayoutBuilder(
      builder: (context, c) {
        final compact = c.maxWidth < 340;
        return Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: canCheckIn && !_loadingCheckIn
                    ? _handleCheckIn
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.border,
                  disabledForegroundColor: AppColors.textHint,
                  minimumSize: const Size.fromHeight(40),
                ),
                icon: _loadingCheckIn
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.login_outlined, size: 16),
                label: Text(compact ? 'Check In' : 'Check In'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: canTakeLocation && !_loadingLocation
                    ? _handleTakeLocation
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.border,
                  disabledForegroundColor: AppColors.textHint,
                  minimumSize: const Size.fromHeight(40),
                ),
                icon: _loadingLocation
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.my_location_rounded, size: 16),
                label: Text(compact ? 'Location' : 'Take Location'),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ── Sidebar nav item ──────────────────────────────────────────────────────────

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isSelected || _hovered;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: active
                ? Colors.white.withValues(
                    alpha: widget.isSelected ? 0.15 : 0.08,
                  )
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: widget.isSelected
                ? Border.all(color: Colors.white.withValues(alpha: 0.25))
                : null,
          ),
          child: Row(
            children: [
              // Left accent bar
              AnimatedContainer(
                duration: AppDuration.fast,
                width: 3,
                height: 16,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: widget.isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Icon(
                widget.icon,
                size: 16,
                color: active
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.55),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    color: active
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.6),
                    fontSize: 13,
                    fontWeight: widget.isSelected
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Top bar (wide layout only) ────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  const _TopBar({required this.widget});
  final DashboardScaffold widget;

  @override
  Widget build(BuildContext context) {
    final compactText = AppBreakpoints.isMedium(context);
    final currentLabel = _currentLabel();
    return Container(
      height: 56,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          const _ScreenLottieAccent(size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentLabel,
                  style: AppText.h3,
                  overflow: TextOverflow.ellipsis,
                ),
                if (!compactText && widget.subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    widget.subtitle,
                    style: AppText.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          _HeaderMessageButton(
            role: widget.role,
            currentRoute: widget.selectedRoute,
            onMessageTap: (route) => widget.onModuleSelected?.call(route),
          ),
          const SizedBox(width: 2),
          _HeaderNotificationButton(
            role: widget.role,
            currentRoute: widget.selectedRoute,
            onNotificationTap: (route) => widget.onModuleSelected?.call(route),
          ),
          const SizedBox(width: 4),
          const _LogoutButton(
            iconOnly: true,
            iconColor: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  String _currentLabel() {
    if (widget.selectedRoute == null) return widget.title;
    try {
      return widget.modules
          .firstWhere((m) => m.route == widget.selectedRoute)
          .label;
    } catch (_) {
      return widget.title;
    }
  }
}

class _ScreenLottieAccent extends StatelessWidget {
  const _ScreenLottieAccent({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      label: 'Office Suite activity',
      image: true,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.08),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF176B51), Color(0xFF45A77F)],
          ),
          borderRadius: BorderRadius.circular(size * 0.32),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.8),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.22),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Lottie.asset(
          'assets/animations/payroll_pulse.json',
          animate: !reduceMotion,
          repeat: !reduceMotion,
          fit: BoxFit.contain,
          frameRate: FrameRate.max,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.auto_awesome_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _HeaderNotificationButton extends StatefulWidget {
  const _HeaderNotificationButton({
    required this.role,
    required this.currentRoute,
    this.onNotificationTap,
  });

  final String role;
  final String? currentRoute;
  final void Function(String route)? onNotificationTap;

  @override
  State<_HeaderNotificationButton> createState() =>
      _HeaderNotificationButtonState();
}

class _HeaderMessageButton extends StatefulWidget {
  const _HeaderMessageButton({
    required this.role,
    required this.currentRoute,
    this.onMessageTap,
  });

  final String role;
  final String? currentRoute;
  final void Function(String route)? onMessageTap;

  @override
  State<_HeaderMessageButton> createState() => _HeaderMessageButtonState();
}

class _HeaderMessageButtonState extends State<_HeaderMessageButton> {
  @override
  Widget build(BuildContext context) {
    final userId = AuthService().currentUser?.uid;
    if (userId == null || userId.isEmpty) {
      return const Icon(Icons.chat_bubble_outline_rounded, size: 20);
    }
    return IconButton(
      tooltip: 'Messages',
      onPressed: () {
        final didRequest =
            widget.onMessageTap != null &&
            OfficeSuiteRouteLogger.requestModuleChange(
              fromRoute: widget.currentRoute ?? OfficeSuiteLogger.homeRoute,
              toRoute: routeMessaging,
              role: widget.role,
              uid: userId,
              onSelect: widget.onMessageTap!,
            );
        if (didRequest) {
          OfficeSuiteLogger.nav(
            'header_messages_open route=$routeMessaging role=${widget.role} uid=$userId',
          );
        }
      },
      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
    );
  }
}

// ignore: unused_element
class _MessagesDropdownCard extends StatelessWidget {
  const _MessagesDropdownCard({
    required this.role,
    required this.currentUserId,
    required this.threads,
    required this.onTapThread,
    required this.onShowMore,
  });

  final String role;
  final String currentUserId;
  final List<ChatThreadModel> threads;
  final void Function(ChatThreadModel thread) onTapThread;
  final VoidCallback onShowMore;

  @override
  Widget build(BuildContext context) {
    final hasItems = threads.isNotEmpty;
    final screenWidth = MediaQuery.of(context).size.width;
    final maxCardWidth = screenWidth < 420 ? screenWidth - 20 : 360.0;
    final maxCardHeight = MediaQuery.of(context).size.height * 0.62;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxCardWidth),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxCardHeight),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Messages',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Flexible(
              child: hasItems
                  ? ListView.separated(
                      shrinkWrap: true,
                      itemCount: threads.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final thread = threads[index];
                        final peerId = thread.participants.firstWhere(
                          (id) => id != currentUserId,
                          orElse: () => '',
                        );
                        final unread = thread.unreadCounts[currentUserId] ?? 0;
                        return FutureBuilder<
                          DocumentSnapshot<Map<String, dynamic>>
                        >(
                          future: FirebaseFirestore.instance
                              .collection('users')
                              .doc(peerId)
                              .get(),
                          builder: (context, snap) {
                            if (!snap.hasData) {
                              return Material(
                                color: Colors.transparent,
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.08,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.22,
                                      ),
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Loading...',
                                          style: AppText.body,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }
                            final user = snap.data?.data();
                            final employeeId = (user?['employeeId'] ?? '')
                                .toString();
                            final name =
                                ((user?['name'] ?? '')
                                    .toString()
                                    .trim()
                                    .isNotEmpty)
                                ? (user?['name'] ?? '').toString()
                                : (employeeId.isNotEmpty
                                      ? employeeId
                                      : 'Unknown user');
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => onTapThread(thread),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.08,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.22,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              style: AppText.body.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if (employeeId.isNotEmpty)
                                              Text(
                                                employeeId,
                                                style: AppText.label,
                                              ),
                                            const SizedBox(height: 2),
                                            Text(
                                              thread.lastMessage.isEmpty
                                                  ? 'No messages yet'
                                                  : thread.lastMessage,
                                              style: AppText.bodySmall,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (unread > 0)
                                        CircleAvatar(
                                          radius: 10,
                                          backgroundColor: AppColors.error,
                                          child: Text(
                                            '$unread',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    )
                  : Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.mark_chat_read_outlined, size: 18),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'All clear\nNo recent conversations yet.',
                              style: AppText.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: onShowMore,
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Show more'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderNotificationButtonState extends State<_HeaderNotificationButton> {
  final LayerLink _layerLink = LayerLink();
  final Set<String> _clearedKeys = <String>{};
  OverlayEntry? _dropdownOverlay;

  /// Signature of the last notification batch we've seen. Used to detect a
  /// genuinely *new* alert (added title|message|route triple) so we only chime
  /// for fresh items — not on the first stream emit and not when counts simply
  /// re-flow.
  Set<String>? _previousSignature;

  bool get _isOpen => _dropdownOverlay != null;

  String _itemKey(AppNotificationItem item) =>
      '${item.title}|${item.message}|${item.targetRoute ?? ''}';

  void _maybeChimeForNewItems(List<AppNotificationItem> items) {
    final fallbackOnly =
        items.length == 1 &&
        items.first.title.trim().toLowerCase() == 'all clear';
    final signature = fallbackOnly ? <String>{} : items.map(_itemKey).toSet();

    final previous = _previousSignature;
    _previousSignature = signature;

    // First emission ever — never chime on initial seed.
    if (previous == null) return;

    final added = signature.difference(previous);
    if (added.isEmpty) return;

    // Don't re-chime for items the user already manually cleared.
    final hasUncleared = added.any((key) => !_clearedKeys.contains(key));
    if (!hasUncleared) return;

    unawaited(NotificationSound.instance.play());
  }

  List<AppNotificationItem> _visibleItems(List<AppNotificationItem> items) {
    final fallbackOnly =
        items.length == 1 &&
        items.first.title.trim().toLowerCase() == 'all clear';
    if (fallbackOnly) return items;

    final filtered = items
        .where((item) => !_clearedKeys.contains(_itemKey(item)))
        .toList();
    if (filtered.isNotEmpty) return filtered;

    return const [
      AppNotificationItem(
        title: 'All clear',
        message: 'No pending workflow alerts right now.',
        icon: Icons.notifications_none_rounded,
        color: Color(0xFF6B7280),
      ),
    ];
  }

  void _hideDropdown() {
    _dropdownOverlay?.remove();
    _dropdownOverlay = null;
  }

  @override
  void dispose() {
    _hideDropdown();
    super.dispose();
  }

  void _showDropdown(List<AppNotificationItem> visibleItems) {
    _dropdownOverlay = OverlayEntry(
      builder: (context) => Positioned.fill(
        child: Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _hideDropdown,
              child: const SizedBox.expand(),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomRight,
              followerAnchor: Alignment.topRight,
              offset: const Offset(0, 8),
              child: Material(
                color: Colors.transparent,
                child: _NotificationsDropdownCard(
                  role: widget.role,
                  items: visibleItems,
                  onTapItem: (item) {
                    setState(() {
                      if (item.title.trim().toLowerCase() != 'all clear') {
                        _clearedKeys.add(_itemKey(item));
                      }
                    });
                    _hideDropdown();
                    final route = item.targetRoute;
                    if (route != null && route.isNotEmpty) {
                      final didRequest =
                          widget.onNotificationTap != null &&
                          OfficeSuiteRouteLogger.requestModuleChange(
                            fromRoute:
                                widget.currentRoute ??
                                OfficeSuiteLogger.homeRoute,
                            toRoute: route,
                            role: widget.role,
                            onSelect: widget.onNotificationTap!,
                          );
                      if (didRequest) {
                        OfficeSuiteLogger.nav(
                          'header_notification_open route=$route role=${widget.role}',
                        );
                      }
                    }
                  },
                  onClearAll: () {
                    setState(() {
                      for (final item in visibleItems) {
                        if (item.title.trim().toLowerCase() != 'all clear') {
                          _clearedKeys.add(_itemKey(item));
                        }
                      }
                    });
                    _hideDropdown();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
    Overlay.of(context).insert(_dropdownOverlay!);
  }

  @override
  Widget build(BuildContext context) {
    final userId = AuthService().currentUser?.uid;
    return StreamBuilder<List<AppNotificationItem>>(
      stream: NotificationService().streamForRole(
        role: widget.role,
        userId: userId,
      ),
      builder: (context, snap) {
        final rawItems = snap.data ?? const <AppNotificationItem>[];
        if (snap.hasData) {
          _maybeChimeForNewItems(rawItems);
        }
        final visibleItems = _visibleItems(rawItems);
        final hasAlert =
            visibleItems.isNotEmpty &&
            !(visibleItems.length == 1 &&
                visibleItems.first.title == 'All clear');

        return CompositedTransformTarget(
          link: _layerLink,
          child: IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              if (_isOpen) {
                _hideDropdown();
                return;
              }
              _showDropdown(visibleItems);
            },
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  hasAlert
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_none_outlined,
                  size: 20,
                ),
                if (hasAlert)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NotificationsDropdownCard extends StatelessWidget {
  const _NotificationsDropdownCard({
    required this.role,
    required this.items,
    required this.onTapItem,
    required this.onClearAll,
  });

  final String role;
  final List<AppNotificationItem> items;
  final void Function(AppNotificationItem item) onTapItem;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final hasItems = items.isNotEmpty;
    final canClear =
        hasItems &&
        !(items.length == 1 &&
            items.first.title.trim().toLowerCase() == 'all clear');

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 420),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_outlined, size: 17),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${officeRoleDisplayName(role)} Notifications',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                _SoundMuteToggle(),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: items.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap:
                          item.targetRoute == null || item.targetRoute!.isEmpty
                          ? null
                          : () => onTapItem(item),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: item.color.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: item.color.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(item.icon, size: 18, color: item.color),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: AppText.body.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(item.message, style: AppText.bodySmall),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: canClear ? onClearAll : null,
                icon: const Icon(Icons.clear_all_rounded, size: 16),
                label: const Text('Clear all'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Logout button ─────────────────────────────────────────────────────────────

class _LogoutButton extends StatefulWidget {
  const _LogoutButton({this.iconOnly = false, this.iconColor});
  final bool iconOnly;
  final Color? iconColor;

  @override
  State<_LogoutButton> createState() => _LogoutButtonState();
}

class _LogoutButtonState extends State<_LogoutButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final iconColor = widget.iconColor ?? AppColors.textSecondary;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () async {
          try {
            await AuthService().signOut();
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('$e')));
            }
          }
        },
        child: AnimatedContainer(
          duration: AppDuration.fast,
          padding: widget.iconOnly
              ? const EdgeInsets.all(6)
              : const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: _hovered
                ? AppColors.error.withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.logout_rounded,
                size: 16,
                color: _hovered ? AppColors.error : iconColor,
              ),
              if (!widget.iconOnly) ...[
                const SizedBox(width: 6),
                Text(
                  'Sign Out',
                  style: TextStyle(
                    fontSize: 13,
                    color: _hovered ? AppColors.error : AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Helper ────────────────────────────────────────────────────────────────────

bool _showDailyStatusBanner(String role) {
  final key = role.toLowerCase();
  return !hasFullOfficeSuiteAccess(key) && key != 'hr' && key != 'cx';
}

// ── Daily Status Banner ───────────────────────────────────────────────────────
//
// Shown at the top of the content area for every role except SuperAdmin.
// Left  → today's check-in / check-out times.
// Right → live performance score (tasks + leads where applicable).

class _DailyStatusBanner extends StatelessWidget {
  const _DailyStatusBanner({required this.role});
  final String role;

  @override
  Widget build(BuildContext context) {
    OfficeSuiteLogger.page('_DailyStatusBanner build role=$role');
    return StreamBuilder<Object?>(
      stream: AuthService().authStateChanges,
      builder: (context, authSnap) {
        final uid = AuthService().currentUser?.uid;
        _attendanceUiLog(
          '_DailyStatusBanner authState=${authSnap.connectionState} uid=$uid role=$role',
        );
        if (uid == null || uid.trim().isEmpty) {
          return const SizedBox.shrink();
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .snapshots(),
          builder: (context, userSnap) {
            final isFse =
                isFseRoleKey(role) || userDocHasFseRole(userSnap.data?.data());
            return _BannerContent(uid: uid, isFse: isFse);
          },
        );
      },
    );
  }
}

class _BannerContent extends StatelessWidget {
  const _BannerContent({required this.uid, required this.isFse});
  final String uid;
  final bool isFse;

  @override
  Widget build(BuildContext context) {
    OfficeSuiteLogger.page('_BannerContent build uid=$uid isFse=$isFse');
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
      stream: AttendanceService().streamTodayDisplayRecord(uid),
      builder: (context, attSnap) {
        if (attSnap.hasError) {
          _attendanceUiLog(
            '_BannerContent stream error uid=$uid error=${attSnap.error}',
          );
        }
        // Attendance
        DateTime? checkIn;
        DateTime? checkOut;
        String? attendanceDocId;
        String attStatus = 'Not Checked In';
        double? latitude;
        double? longitude;
        double? checkOutLatitude;
        double? checkOutLongitude;

        final displayDoc = attSnap.data;
        _attendanceUiLog(
          '_BannerContent uid=$uid hasDoc=${displayDoc != null} selected=${displayDoc?.id}',
        );
        if (displayDoc != null) {
          final doc = displayDoc.data() ?? <String, dynamic>{};
          attendanceDocId = displayDoc.id;
          final cin = doc['checkIn'] as Timestamp?;
          final cout = doc['checkOut'] as Timestamp?;
          if (cin != null) checkIn = cin.toDate();
          if (cout != null) checkOut = cout.toDate();
          attStatus = doc['status'] as String? ?? 'OnDuty';
          latitude = (doc['latitude'] as num?)?.toDouble();
          longitude = (doc['longitude'] as num?)?.toDouble();
          checkOutLatitude = (doc['checkOutLatitude'] as num?)?.toDouble();
          checkOutLongitude = (doc['checkOutLongitude'] as num?)?.toDouble();
          _attendanceUiLog(
            '_BannerContent selectedDoc=$attendanceDocId uid=$uid '
            'status=$attStatus checkIn=$checkIn checkOut=$checkOut',
          );
        } else {
          _attendanceUiLog('_BannerContent found no display doc for uid=$uid');
        }

        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 900;
              return _AttendancePanel(
                checkIn: checkIn,
                checkOut: checkOut,
                attendanceDocId: attendanceDocId,
                attStatus: attStatus,
                compact: compact,
                uid: uid,
                isFse: isFse,
                latitude: latitude,
                longitude: longitude,
                checkOutLatitude: checkOutLatitude,
                checkOutLongitude: checkOutLongitude,
              );
            },
          ),
        );
      },
    );
  }
}

class _AttendancePanel extends StatelessWidget {
  const _AttendancePanel({
    required this.checkIn,
    required this.checkOut,
    required this.attendanceDocId,
    required this.attStatus,
    required this.compact,
    required this.uid,
    required this.isFse,
    this.latitude,
    this.longitude,
    this.checkOutLatitude,
    this.checkOutLongitude,
  });
  final DateTime? checkIn;
  final DateTime? checkOut;
  final String? attendanceDocId;
  final String attStatus;
  final bool compact;
  final String uid;
  final bool isFse;
  final double? latitude;
  final double? longitude;
  final double? checkOutLatitude;
  final double? checkOutLongitude;

  static String _fmt(DateTime dt) =>
      '${dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour)}'
      ':${dt.minute.toString().padLeft(2, '0')} '
      '${dt.hour >= 12 ? 'PM' : 'AM'}';
  @override
  Widget build(BuildContext context) {
    final hasCheckin = checkIn != null;
    final hasCheckout = checkOut != null;
    final shiftExpired = hasCheckin && !hasCheckout;
    final hasLocation = latitude != null && longitude != null;
    final hasCheckOutLocation =
        checkOutLatitude != null && checkOutLongitude != null;
    final locationText = hasLocation
        ? '${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}'
        : 'Location unavailable';
    final checkOutLocationText = hasCheckOutLocation
        ? '${checkOutLatitude!.toStringAsFixed(5)}, ${checkOutLongitude!.toStringAsFixed(5)}'
        : 'Location unavailable';
    _attendanceUiLog(
      '_AttendancePanel uid=$uid doc=$attendanceDocId status=$attStatus '
      'hasCheckin=$hasCheckin hasCheckout=$hasCheckout shiftExpired=$shiftExpired '
      'hasLocation=$hasLocation hasCheckOutLocation=$hasCheckOutLocation',
    );
    Widget infoItem({
      required IconData icon,
      required String label,
      required String value,
      required Color valueColor,
      FontWeight valueWeight = FontWeight.w700,
    }) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 13, color: AppColors.textHint),
            const SizedBox(width: 6),
            Text(label, style: AppText.label),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(
                  fontWeight: valueWeight,
                  color: valueColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (compact) {
      final pages = <Widget>[
        _AttendanceActionButtons(
          uid: uid,
          isFse: isFse,
          attendanceDocId: attendanceDocId,
          hasCheckin: hasCheckin,
          hasCheckout: hasCheckout,
          shiftExpired: shiftExpired,
          hasLocation: hasLocation,
        ),
        infoItem(
          icon: Icons.access_time_outlined,
          label: 'Check-In Time',
          value: hasCheckin ? _fmt(checkIn!) : '—',
          valueColor: hasCheckin ? AppColors.textPrimary : AppColors.textHint,
        ),
        infoItem(
          icon: Icons.task_alt_outlined,
          label: 'Status',
          value: hasCheckout
              ? 'Checked Out'
              : (hasCheckin ? 'On Duty' : 'Not Checked In'),
          valueColor: hasCheckout
              ? AppColors.success
              : (hasCheckin ? AppColors.chartBlue : AppColors.textHint),
          valueWeight: FontWeight.w700,
        ),
        infoItem(
          icon: Icons.logout_outlined,
          label: 'Check-Out Time',
          value: hasCheckin
              ? (checkOut != null ? _fmt(checkOut!) : 'Still On Duty')
              : '—',
          valueColor: checkOut != null
              ? AppColors.textPrimary
              : hasCheckin
              ? AppColors.warning
              : AppColors.textHint,
          valueWeight: checkOut != null ? FontWeight.w700 : FontWeight.w500,
        ),
        if (isFse) ...[
          infoItem(
            icon: Icons.location_on_outlined,
            label: 'Check-In Location',
            value: locationText,
            valueColor: hasLocation
                ? AppColors.textPrimary
                : AppColors.textHint,
            valueWeight: FontWeight.w500,
          ),
          infoItem(
            icon: Icons.location_off_outlined,
            label: 'Check-Out Location',
            value: checkOutLocationText,
            valueColor: hasCheckOutLocation
                ? AppColors.textPrimary
                : AppColors.textHint,
            valueWeight: FontWeight.w500,
          ),
        ],
      ];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 46,
            child: PageView.builder(
              physics: const BouncingScrollPhysics(),
              controller: PageController(viewportFraction: 1.0),
              itemCount: pages.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: pages[i],
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Swipe left or right',
            style: AppText.label,
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: infoItem(
            icon: Icons.access_time_outlined,
            label: 'Check-In Time',
            value: hasCheckin ? _fmt(checkIn!) : '—',
            valueColor: hasCheckin ? AppColors.textPrimary : AppColors.textHint,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _AttendanceActionButtons(
            uid: uid,
            isFse: isFse,
            attendanceDocId: attendanceDocId,
            hasCheckin: hasCheckin,
            hasCheckout: hasCheckout,
            shiftExpired: shiftExpired,
            hasLocation: hasLocation,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: infoItem(
            icon: Icons.logout_outlined,
            label: 'Check-Out Time',
            value: hasCheckin
                ? (checkOut != null ? _fmt(checkOut!) : 'Still On Duty')
                : '—',
            valueColor: checkOut != null
                ? AppColors.textPrimary
                : hasCheckin
                ? AppColors.warning
                : AppColors.textHint,
            valueWeight: checkOut != null ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        if (isFse) ...[
          const SizedBox(width: 10),
          Expanded(
            child: infoItem(
              icon: Icons.location_on_outlined,
              label: 'Check-In Location',
              value: locationText,
              valueColor: hasLocation
                  ? AppColors.textPrimary
                  : AppColors.textHint,
              valueWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: infoItem(
              icon: Icons.location_off_outlined,
              label: 'Check-Out Location',
              value: checkOutLocationText,
              valueColor: hasCheckOutLocation
                  ? AppColors.textPrimary
                  : AppColors.textHint,
              valueWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

class _AttendanceActionButtons extends StatefulWidget {
  const _AttendanceActionButtons({
    required this.uid,
    required this.isFse,
    required this.attendanceDocId,
    required this.hasCheckin,
    required this.hasCheckout,
    required this.shiftExpired,
    required this.hasLocation,
  });

  final String uid;
  final bool isFse;
  final String? attendanceDocId;
  final bool hasCheckin;
  final bool hasCheckout;
  final bool shiftExpired;
  final bool hasLocation;

  @override
  State<_AttendanceActionButtons> createState() =>
      _AttendanceActionButtonsState();
}

class _AttendanceActionButtonsState extends State<_AttendanceActionButtons> {
  final AttendanceService _attendanceService = AttendanceService();
  bool _loadingCheckIn = false;
  bool _loadingCheckOut = false;
  bool _loadingLocation = false;

  Future<void> _doCheckIn() async {
    final canCheckIn = !widget.hasCheckin;
    if (!canCheckIn || _loadingCheckIn) return;
    setState(() => _loadingCheckIn = true);
    try {
      if (widget.isFse) {
        await _attendanceService.autoCheckInFSE(widget.uid);
      } else {
        await _attendanceService.autoCheckIn(userId: widget.uid);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isFse
                ? 'Checked in. Location captured for FSE.'
                : 'Checked in successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Check-in failed: $e')));
    } finally {
      if (mounted) setState(() => _loadingCheckIn = false);
    }
  }

  Future<void> _doCheckOut() async {
    if (!widget.hasCheckin || widget.hasCheckout || _loadingCheckOut) {
      return;
    }
    setState(() => _loadingCheckOut = true);
    try {
      if (widget.shiftExpired) {
        await _attendanceService.closeExpiredOpenShift(widget.uid);
      } else if (widget.isFse) {
        await _attendanceService.checkOutFSE(
          widget.uid,
          recordId: widget.attendanceDocId,
        );
      } else if (widget.attendanceDocId != null &&
          widget.attendanceDocId!.trim().isNotEmpty) {
        await _attendanceService.checkOut(widget.attendanceDocId!);
      } else {
        await _attendanceService.checkOutToday(widget.uid);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isFse
                ? 'Checked out. GPS recorded when available.'
                : 'Checked out successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Check-out failed: $e')));
    } finally {
      if (mounted) setState(() => _loadingCheckOut = false);
    }
  }

  Future<void> _doTakeLocation() async {
    final canTakeLocation =
        widget.isFse &&
        widget.hasCheckin &&
        !widget.hasCheckout &&
        !widget.hasLocation;
    if (!canTakeLocation || _loadingLocation) return;
    setState(() => _loadingLocation = true);
    try {
      await _attendanceService.captureLocationForToday(widget.uid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location captured successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Take location failed: $e')));
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canCheckIn = !widget.hasCheckin;
    final canCheckOut = widget.hasCheckin && !widget.hasCheckout;
    final canTakeLocation =
        widget.isFse &&
        widget.hasCheckin &&
        !widget.shiftExpired &&
        !widget.hasLocation;

    Widget btn({
      required String label,
      required Color color,
      required IconData icon,
      required bool enabled,
      required bool loading,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: SizedBox(
          height: 38,
          child: FilledButton.icon(
            onPressed: enabled && !loading ? onTap : null,
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.border,
              disabledForegroundColor: AppColors.textHint,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: loading
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(icon, size: 16),
            label: Text(label),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 380;
        return Row(
          children: [
            btn(
              label: narrow ? 'In' : 'Check In',
              color: const Color(0xFF1565C0),
              icon: Icons.login_outlined,
              enabled: canCheckIn,
              loading: _loadingCheckIn,
              onTap: _doCheckIn,
            ),
            const SizedBox(width: 8),
            if (widget.isFse) ...[
              btn(
                label: narrow ? 'Location' : 'Take Location',
                color: AppColors.primary,
                icon: Icons.my_location_rounded,
                enabled: canTakeLocation,
                loading: _loadingLocation,
                onTap: _doTakeLocation,
              ),
              const SizedBox(width: 8),
            ],
            btn(
              label: narrow ? 'Out' : 'Check Out',
              color: const Color(0xFFC62828),
              icon: Icons.logout_outlined,
              enabled: canCheckOut,
              loading: _loadingCheckOut,
              onTap: _doCheckOut,
            ),
          ],
        );
      },
    );
  }
}

// ignore: unused_element
class _PerformancePanel extends StatelessWidget {
  const _PerformancePanel({
    required this.total,
    required this.completed,
    required this.rejected,
    required this.showLeads,
    required this.employeeId,
    required this.monthStart,
    required this.monthEnd,
    required this.compact,
  });

  final int total, completed, rejected;
  final bool showLeads, compact;
  final String employeeId;
  final DateTime monthStart, monthEnd;

  @override
  Widget build(BuildContext context) {
    final completionRate = total == 0 ? 0.0 : completed / total;
    final rejectionRate = total == 0 ? 0.0 : rejected / total;

    Widget panel = Wrap(
      spacing: 16,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _PerfChip(
          icon: Icons.task_alt,
          label: 'Tasks',
          value: '$completed/$total',
          rate: completionRate,
          color: completionRate >= 0.7
              ? AppColors.success
              : completionRate >= 0.4
              ? Colors.orange
              : AppColors.error,
        ),
        _PerfChip(
          icon: Icons.thumb_down_outlined,
          label: 'Rejected',
          value: '$rejected',
          rate: rejectionRate,
          color: rejected == 0 ? AppColors.textHint : AppColors.error,
          invert: true,
        ),
        if (showLeads)
          _LeadsPerformanceChip(
            employeeId: employeeId,
            monthStart: monthStart,
            monthEnd: monthEnd,
          ),
      ],
    );

    if (!compact) {
      return Row(
        children: [
          Icon(Icons.bar_chart_outlined, size: 15, color: AppColors.textHint),
          const SizedBox(width: 8),
          Text('This Month:', style: AppText.label),
          const SizedBox(width: 12),
          Expanded(child: panel),
        ],
      );
    }
    return panel;
  }
}

class _PerfChip extends StatelessWidget {
  const _PerfChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.rate,
    required this.color,
    this.invert = false,
  });

  final IconData icon;
  final String label, value;
  final double rate;
  final Color color;
  final bool invert;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppText.label.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            style: AppText.label.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          if (rate > 0 && !invert) ...[
            const SizedBox(width: 6),
            SizedBox(
              width: 36,
              height: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: rate.clamp(0.0, 1.0),
                  backgroundColor: color.withValues(alpha: 0.15),
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LeadsPerformanceChip extends StatelessWidget {
  const _LeadsPerformanceChip({
    required this.employeeId,
    required this.monthStart,
    required this.monthEnd,
  });
  final String employeeId;
  final DateTime monthStart, monthEnd;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: employeeId.isEmpty
          ? const Stream.empty()
          : FirebaseFirestore.instance
                .collection('leads')
                .where('assignedTo', isEqualTo: employeeId)
                .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final total = docs.length;
        final won = docs.where((d) {
          final data = d.data() as Map<String, dynamic>;
          final s = ((data['status'] as String?) ?? '')
              .toLowerCase()
              .replaceAll(' ', '');
          return s == 'ordergenerated';
        }).length;
        final junk = docs.where((d) {
          final data = d.data() as Map<String, dynamic>;
          final s = ((data['status'] as String?) ?? '')
              .toLowerCase()
              .replaceAll(' ', '');
          return s == 'junklead';
        }).length;

        final winRate = total == 0 ? 0.0 : won / total;
        final junkRate = total == 0 ? 0.0 : junk / total;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PerfChip(
              icon: Icons.emoji_events_outlined,
              label: 'Win Rate',
              value: '${(winRate * 100).toStringAsFixed(0)}%',
              rate: winRate,
              color: winRate >= 0.4 ? AppColors.success : Colors.orange,
            ),
            const SizedBox(width: 10),
            _PerfChip(
              icon: Icons.delete_outline,
              label: 'Junk',
              value: '$junk',
              rate: junkRate,
              color: junk == 0 ? AppColors.textHint : AppColors.error,
              invert: true,
            ),
          ],
        );
      },
    );
  }
}

// ── Sidebar user avatar (shows photo if uploaded, else icon) ──────────────────

class _SidebarUserAvatar extends StatelessWidget {
  const _SidebarUserAvatar({this.uid});
  final String? uid;

  @override
  Widget build(BuildContext context) {
    if (uid == null) {
      return CircleAvatar(
        radius: 16,
        backgroundColor: Colors.white.withValues(alpha: 0.15),
        child: const Icon(Icons.person, color: Colors.white70, size: 16),
      );
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, snap) {
        final photoUrl = snap.data?.data()?['photoUrl'] as String?;
        return CircleAvatar(
          radius: 16,
          backgroundColor: Colors.white.withValues(alpha: 0.15),
          backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
          child: photoUrl == null
              ? const Icon(Icons.person, color: Colors.white70, size: 16)
              : null,
        );
      },
    );
  }
}

class _SoundMuteToggle extends StatefulWidget {
  @override
  State<_SoundMuteToggle> createState() => _SoundMuteToggleState();
}

class _SoundMuteToggleState extends State<_SoundMuteToggle> {
  bool _muted = NotificationSound.instance.isMuted;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
      iconSize: 16,
      tooltip: _muted ? 'Unmute alert sound' : 'Mute alert sound',
      onPressed: () {
        setState(() {
          _muted = !_muted;
          NotificationSound.instance.setMuted(_muted);
        });
      },
      icon: Icon(
        _muted
            ? Icons.notifications_off_outlined
            : Icons.notifications_active_outlined,
        color: AppColors.textSecondary,
      ),
    );
  }
}
