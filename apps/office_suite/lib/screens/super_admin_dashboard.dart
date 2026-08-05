import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/widgets/animated_card.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/services/leads_service.dart';
import 'package:office_suite/services/tasks_service.dart';
import 'package:office_suite/services/vetting_requests_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/responsive/adaptive_layout.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/screens/finance_ledger_screen.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';

class SuperAdminDashboard extends StatelessWidget {
  const SuperAdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Super Admin',
      icon: Icons.admin_panel_settings,
      subtitle: 'Command & Control — Top-level access',
      role: 'SuperAdmin',
      capabilities: const [
        'Absolute system control.',
        'Full visibility into all departments.',
        'Financial dashboards and overarching business metrics.',
        'User permission management.',
      ],
      homeBuilder: (context, role) => const SuperAdminHomeView(),
    );
  }
}

/// Executive home KPIs — shared by Super Admin and CTO dashboards.
class SuperAdminHomeView extends StatefulWidget {
  const SuperAdminHomeView({super.key});

  @override
  State<SuperAdminHomeView> createState() => _SuperAdminHomeViewState();
}

class _SuperAdminHomeViewState extends State<SuperAdminHomeView> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(adaptivePagePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FadeSlideIn(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Overview',
                  style: AppText.h2.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Real-time data across all departments',
                  style: AppText.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(
            delay: const Duration(milliseconds: 60),
            child: _StreamStatRow(
              children: [
                _StreamStatCard(
                  title: 'Total Leads',
                  icon: Icons.person_search_outlined,
                  color: AppColors.primary,
                  stream: LeadsService().getLeadsStream(),
                ),
                _StreamStatCard(
                  title: 'Active Tasks',
                  icon: Icons.task_alt_outlined,
                  color: const Color(0xFF0F766E),
                  stream: TasksService().getTasksStream(),
                ),
                _StreamStatCard(
                  title: 'Vetting Queue',
                  icon: Icons.fact_check_outlined,
                  color: AppColors.warning,
                  stream: VettingRequestsService().getVettingRequestsStream(),
                ),
                _StreamStatCard(
                  title: 'Employees',
                  icon: Icons.people_outline,
                  color: const Color(0xFF6D28D9),
                  stream: UserManagementService().getOfficeStaffStream(),
                ),
                _StreamStatCard(
                  title: 'Live Bids',
                  icon: Icons.visibility_outlined,
                  color: const Color(0xFF0EA5E9),
                  stream: FirebaseFirestore.instance
                      .collection('bid_projects')
                      .snapshots(),
                  targetRoute: routeBidEye,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FadeSlideIn(
            delay: const Duration(milliseconds: 110),
            child: FinanceSummaryWidget(
              onViewAll: () {
                RoleDashboardWithModules.openModule(
                  context,
                  routeFinanceLedger,
                );
              },
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _StreamStatRow extends StatelessWidget {
  const _StreamStatRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ResponsiveStatsRow(children: children);
  }
}

class _StreamStatCard extends StatefulWidget {
  const _StreamStatCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.stream,
    this.targetRoute,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Stream<dynamic> stream;
  final String? targetRoute;

  Widget _wrap(Widget child) {
    if (targetRoute == null) return child;
    return Builder(
      builder: (ctx) {
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => RoleDashboardWithModules.openModule(ctx, targetRoute!),
          child: child,
        );
      },
    );
  }

  @override
  State<_StreamStatCard> createState() => _StreamStatCardState();
}

class _StreamStatCardState extends State<_StreamStatCard> {
  int? _lastLoggedCount;
  String? _lastLoggedState;

  String get _traceId => OfficeSuiteLogger.ensureTraceId('dashboard');

  @override
  void initState() {
    super.initState();
    OfficeSuiteLogger.info('firestore_stream_subscribe', <String, Object?>{
      'feature': 'dashboard',
      'route': widget.targetRoute ?? '__dashboard__',
      'owner': '_StreamStatCard',
      'streamTitle': widget.title,
      'traceId': _traceId,
    });
  }

  void _logState(String state, int count) {
    if (_lastLoggedState == state && _lastLoggedCount == count) {
      return;
    }
    _lastLoggedState = state;
    _lastLoggedCount = count;
    OfficeSuiteLogger.info('firestore_stream_event', <String, Object?>{
      'feature': 'dashboard',
      'route': widget.targetRoute ?? '__dashboard__',
      'owner': '_StreamStatCard',
      'streamTitle': widget.title,
      'streamState': state,
      'resultCount': count,
      'traceId': _traceId,
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<dynamic>(
      stream: widget.stream,
      builder: (context, snap) {
        if (snap.hasError) {
          final state = _streamErrorState(snap.error);
          OfficeSuiteLogger.error('firestore_stream_error', <String, Object?>{
            'feature': 'dashboard',
            'route': widget.targetRoute ?? '__dashboard__',
            'owner': '_StreamStatCard',
            'streamTitle': widget.title,
            'streamState': state,
            'traceId': _traceId,
          }, error: snap.error);
          return widget._wrap(
            AnimatedStatCard(
              title: widget.title,
              value: 'ERR',
              icon: Icons.error_outline,
              color: Colors.red,
              subtitle: _shortError(snap.error),
            ),
          );
        }
        if (snap.connectionState == ConnectionState.waiting) {
          return widget._wrap(
            AnimatedStatCard(
              title: widget.title,
              value: '…',
              icon: widget.icon,
              color: widget.color,
            ),
          );
        }
        final int count;
        if (snap.data is QuerySnapshot) {
          count = (snap.data as QuerySnapshot).docs.length;
        } else if (snap.data
            is List<QueryDocumentSnapshot<Map<String, dynamic>>>) {
          count =
              (snap.data as List<QueryDocumentSnapshot<Map<String, dynamic>>>)
                  .length;
        } else {
          count = 0;
        }
        _logState(count == 0 ? 'empty' : 'success', count);
        return widget._wrap(
          AnimatedStatCard(
            title: widget.title,
            value: '$count',
            icon: widget.icon,
            color: widget.color,
          ),
        );
      },
    );
  }

  String _streamErrorState(Object? error) {
    final text = '$error';
    if (text.contains('permission-denied') ||
        text.contains('PERMISSION_DENIED')) {
      return 'denied';
    }
    return 'error';
  }

  String _shortError(Object? error) {
    if (error == null) return 'Unknown error';
    final text = error.toString();
    if (text.contains('permission-denied') ||
        text.contains('PERMISSION_DENIED')) {
      return 'Permission denied';
    }
    if (text.contains('unavailable') || text.contains('UNAVAILABLE')) {
      return 'Network unavailable';
    }
    if (text.contains('failed-precondition')) {
      return 'Index required';
    }
    final firstLine = text.split('\n').first;
    return firstLine.length > 60 ? '${firstLine.substring(0, 60)}…' : firstLine;
  }
}
