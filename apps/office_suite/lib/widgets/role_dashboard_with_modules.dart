import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/features/user_management/domain/user_management_policy.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/core/logging/route_logging.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/widgets/dashboard_scaffold.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/features/invoices/presentation/invoices_page.dart';
import 'package:office_suite/modules/leads/screens/leads_screen.dart';
import 'package:office_suite/modules/tasks/screens/tasks_screen.dart';
import 'package:office_suite/models/task_model.dart';
import 'package:office_suite/modules/vendors/screens/vendors_screen.dart';
import 'package:office_suite/modules/architects/screens/architects_screen.dart';
import 'package:office_suite/modules/vetting_requests/screens/vetting_requests_screen.dart';
import 'package:office_suite/modules/reports/screens/reports_screen.dart';
import 'package:office_suite/modules/tickets/screens/tickets_screen.dart';
import 'package:office_suite/modules/whatchimp/screens/whatchimp_screen.dart';
import 'package:office_suite/modules/attendance/screens/attendance_screen.dart';
import 'package:office_suite/modules/attendance/screens/salary_logs_screen.dart';
import 'package:office_suite/modules/users/screens/users_screen.dart';
import 'package:office_suite/screens/vetting_form_screen.dart';
import 'package:office_suite/modules/messaging/screens/messaging_screen.dart';
import 'package:office_suite/modules/hr_reach/screens/hr_reach_screen.dart';
import 'package:office_suite/screens/cx_vetting_task_screen.dart';
import 'package:office_suite/screens/finance_ledger_screen.dart';
import 'package:office_suite/screens/finance_payments_tracker_screen.dart';
import 'package:office_suite/modules/vetting_requests/screens/vetting_charges_screen.dart';
import 'package:office_suite/modules/bid_eye/screens/bid_eye_screen.dart';
import 'package:office_suite/modules/integrations/screens/api_connections_screen.dart';
import 'package:office_suite/modules/projects/screens/projects_screen.dart';
import 'package:office_suite/modules/subscriptions/screens/fabricator_subscriptions_screen.dart';
import 'package:office_suite/modules/subscriptions/screens/architect_subscriptions_screen.dart';
import 'package:office_suite/modules/office_timing/screens/office_timing_screen.dart';
import 'package:office_suite/modules/payslip/screens/payslip_screen.dart';
import 'package:office_suite/modules/daily_tasks/screens/daily_tasks_screen.dart';

/// Dashboard with drawer navigation to modules. Shows home view or selected module.
class RoleDashboardWithModules extends StatefulWidget {
  static bool canManageUsers(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_RoleDashboardScope>()
          ?.canManageUsers ??
      false;
  const RoleDashboardWithModules({
    super.key,
    required this.title,
    required this.icon,
    required this.subtitle,
    this.capabilities,
    required this.role,
    this.extraRoles = const <String>[],
    this.homeBuilder,
  });

  final String title;
  final IconData icon;
  final String subtitle;
  final List<String>? capabilities;

  /// Primary role — drives the home dashboard and the employee ID prefix.
  final String role;

  /// Additional roles assigned to the user. Their modules are merged into the
  /// sidebar so a multi-role employee sees every module they're allowed to use.
  final List<String> extraRoles;

  /// Optional custom home builder for role-specific dashboards.
  /// If null, a generic capabilities view is shown.
  final Widget Function(BuildContext context, String role)? homeBuilder;

  /// Opens a module route inside the current dashboard shell.
  static bool openModule(BuildContext context, String route) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_RoleDashboardScope>();
    if (scope == null) return false;
    final didRequest = OfficeSuiteRouteLogger.requestModuleChange(
      fromRoute: scope.selectedRoute ?? OfficeSuiteLogger.homeRoute,
      toRoute: route,
      role: scope.role,
      uid: FirebaseAuth.instance.currentUser?.uid,
      onSelect: scope.onSelect,
    );
    if (didRequest) {
      OfficeSuiteLogger.nav('openModule route=$route');
    }
    return didRequest;
  }

  @override
  State<RoleDashboardWithModules> createState() =>
      _RoleDashboardWithModulesState();
}

class _RoleDashboardWithModulesState extends State<RoleDashboardWithModules> {
  String? _selectedRoute;
  List<String> _liveExtraRoles = const <String>[];

  @override
  void initState() {
    super.initState();
    _liveExtraRoles = widget.extraRoles;
    _fetchAdditionalRoles();
  }

  /// Reads the current user's `roles[]` from Firestore so a multi-role
  /// employee sees modules from every assigned department in the sidebar,
  /// even when only the primary `role` was passed through routing.
  Future<void> _fetchAdditionalRoles() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final traceId = OfficeSuiteLogger.ensureTraceId('dashboard');
    final stopwatch = Stopwatch()..start();
    OfficeSuiteLogger.info('firestore_query_start', <String, Object?>{
      'feature': 'dashboard',
      'route': _selectedRoute ?? '__home__',
      'uid': uid,
      'owner': '_RoleDashboardWithModulesState',
      'collection': 'users',
      'query': 'sidebar_roles_lookup',
      'role': widget.role,
      'traceId': traceId,
    });
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      stopwatch.stop();
      if (!snap.exists) {
        OfficeSuiteLogger.info('firestore_query_empty', <String, Object?>{
          'feature': 'dashboard',
          'route': _selectedRoute ?? '__home__',
          'uid': uid,
          'owner': '_RoleDashboardWithModulesState',
          'collection': 'users',
          'query': 'sidebar_roles_lookup',
          'role': widget.role,
          'durationMs': stopwatch.elapsedMilliseconds,
          'traceId': traceId,
        });
        return;
      }
      if (!mounted) return;
      final all = userRolesFromDoc(snap.data());
      final primary = widget.role.trim().toLowerCase();
      final extras = all.where((r) => r != primary).toList();
      OfficeSuiteLogger.info('firestore_query_success', <String, Object?>{
        'feature': 'dashboard',
        'route': _selectedRoute ?? '__home__',
        'uid': uid,
        'owner': '_RoleDashboardWithModulesState',
        'collection': 'users',
        'query': 'sidebar_roles_lookup',
        'role': widget.role,
        'roleCount': all.length,
        'extraRoleCount': extras.length,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      });
      if (extras.isEmpty || !mounted) return;
      setState(() => _liveExtraRoles = extras);
    } catch (error, stackTrace) {
      stopwatch.stop();
      OfficeSuiteLogger.error(
        'firestore_query_error',
        <String, Object?>{
          'feature': 'dashboard',
          'route': _selectedRoute ?? '__home__',
          'uid': uid,
          'owner': '_RoleDashboardWithModulesState',
          'collection': 'users',
          'query': 'sidebar_roles_lookup',
          'role': widget.role,
          'durationMs': stopwatch.elapsedMilliseconds,
          'traceId': traceId,
        },
        error: error,
        stackTrace: stackTrace,
      );
      // Soft-fail: leave the sidebar with the explicitly-passed roles only.
    }
  }

  List<ModuleNavItem> get _modules =>
      modulesForRoles(<String>[widget.role, ..._liveExtraRoles]);

  Widget _buildModuleScreen(String route) {
    final role = widget.role;
    final mergedRoles = <String>{role.trim().toLowerCase(), ..._liveExtraRoles};
    OfficeSuiteLogger.page(
      'build_module_screen route=$route role=$role mergedRoles=${mergedRoles.toList()} '
      'uid=${FirebaseAuth.instance.currentUser?.uid}',
    );
    switch (route) {
      case routeUsers:
        return UsersScreen(viewerRole: role, viewerRoles: _liveExtraRoles);
      case routeLeads:
        if (role.toLowerCase() == 'fse') {
          // FSE should work from tasks only.
          return TasksScreen(role: role, filterByAssigned: true);
        }
        return LeadsScreen(role: role, filterByAssigned: false);
      case routeTasks:
        final filterByAssigned = role.toLowerCase() == 'fse';
        return TasksScreen(role: role, filterByAssigned: filterByAssigned);
      case routeSiteVisits:
        return TasksScreen(
          role: role,
          filterByAssigned: true,
          fixedTypeFilter: TaskType.siteVisit,
        );
      case routeVendors:
        return const VendorsScreen();
      case routeArchitects:
        return const ArchitectsScreen();
      case routeVettingRequests:
        final filterByAssigned = role.toLowerCase() == 'vettingofficer';
        return VettingRequestsScreen(filterByAssigned: filterByAssigned);
      case routeReports:
        return const ReportsScreen();
      case routeTickets:
        return const TicketsScreen();
      case routeWhatChimp:
        return const WhatChimpScreen();
      case routeAttendance:
        return AttendanceScreen(role: role);
      case routeSalaryLogs:
        return SalaryLogsScreen(role: role);
      case routeVettingForm:
        return const VettingFormScreen();
      case routeVettingSubmissions:
        return const VettingFormSubmissionsScreen();
      case routeMessaging:
        return MessagingScreen(role: role);
      case routeReachHr:
        return HrReachScreen(role: role);
      case routeCxVettingTask:
        return const CxVettingTaskScreen();
      case routeFinanceLedger:
        return const FinanceLedgerScreen();
      case routeFinancePayments:
        return const FinancePaymentsTrackerScreen();
      case routeInvoices:
        if (!mergedRoles.any(canAccessInvoicesRole)) {
          return const Center(
            child: Text('Your account cannot access invoices.'),
          );
        }
        return const InvoicesPage();
      case routeVettingCharges:
        return const VettingChargesScreen();
      case routeBidEye:
        return const BidEyeScreen();
      case routeProjects:
        return const ProjectsScreen();
      case routeFabricatorSubscriptions:
        return const FabricatorSubscriptionsScreen();
      case routeArchitectSubscriptions:
        return const ArchitectSubscriptionsScreen();
      case routeOfficeTiming:
        return const OfficeTimingScreen();
      case routeApiConnections:
        if (!mergedRoles.any(canAccessApiConnectionsRole)) {
          OfficeSuiteRouteLogger.blocked(
            fromRoute: _selectedRoute ?? '__home__',
            toRoute: routeApiConnections,
            reason: 'role_not_allowed',
            role: role,
            uid: FirebaseAuth.instance.currentUser?.uid,
          );
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'API Connections is available only to Technology Development, CTO, and Super Admin accounts.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          );
        }
        return const ApiConnectionsScreen();
      case routePayslip:
        return const PayslipScreen();
      case routeDailyTasks:
        return DailyTasksScreen(role: role);
      default:
        return _buildHomeView();
    }
  }

  Widget _buildHomeView() {
    OfficeSuiteLogger.page(
      'build_home_view title=${widget.title} role=${widget.role} '
      'selectedRoute=${_selectedRoute ?? '__home__'} uid=${FirebaseAuth.instance.currentUser?.uid}',
    );
    if (widget.homeBuilder != null) {
      return widget.homeBuilder!(context, widget.role);
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              widget.icon,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              widget.title,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              widget.subtitle,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: Colors.grey[700]),
              textAlign: TextAlign.center,
            ),
            if (widget.capabilities != null &&
                widget.capabilities!.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Access & capabilities',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...widget.capabilities!.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '• ',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      Expanded(
                        child: Text(c, style: const TextStyle(height: 1.3)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'Use the menu to access modules.',
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _handleModuleSelected(String route) {
    final fromRoute = _selectedRoute ?? OfficeSuiteLogger.homeRoute;
    final toRoute = route == OfficeSuiteLogger.homeRoute
        ? OfficeSuiteLogger.homeRoute
        : route;
    if (fromRoute == toRoute) {
      return;
    }
    if (toRoute == OfficeSuiteLogger.homeRoute) {
      OfficeSuiteRouteLogger.pop(
        fromRoute: fromRoute,
        toRoute: toRoute,
        role: widget.role,
        uid: FirebaseAuth.instance.currentUser?.uid,
      );
    } else {
      OfficeSuiteRouteLogger.completeModule(
        fromRoute: fromRoute,
        toRoute: toRoute,
        role: widget.role,
        uid: FirebaseAuth.instance.currentUser?.uid,
      );
    }
    OfficeSuiteLogger.nav(
      'module_selected from=$fromRoute '
      'to=$toRoute '
      'role=${widget.role} uid=${FirebaseAuth.instance.currentUser?.uid}',
    );
    setState(() {
      _selectedRoute = (route == '__home__') ? null : route;
    });
  }

  @override
  Widget build(BuildContext context) {
    OfficeSuiteLogger.page(
      'role_dashboard_build title=${widget.title} role=${widget.role} '
      'selectedRoute=${_selectedRoute ?? '__home__'} extraRoles=$_liveExtraRoles '
      'uid=${FirebaseAuth.instance.currentUser?.uid}',
    );
    return _RoleDashboardScope(
      onSelect: _handleModuleSelected,
      canManageUsers: canManageOfficeUsers([widget.role, ..._liveExtraRoles]),
      role: widget.role,
      selectedRoute: _selectedRoute,
      child: DashboardScaffold(
        title: widget.title,
        icon: widget.icon,
        subtitle: widget.subtitle,
        capabilities: widget.capabilities,
        role: widget.role,
        modules: _modules,
        selectedRoute: _selectedRoute,
        onModuleSelected: _handleModuleSelected,
        child: _selectedRoute != null
            ? _buildModuleScreen(_selectedRoute!)
            : _buildHomeView(),
      ),
    );
  }
}

class _RoleDashboardScope extends InheritedWidget {
  const _RoleDashboardScope({
    required super.child,
    required this.onSelect,
    required this.role,
    required this.selectedRoute,
    required this.canManageUsers,
  });

  final void Function(String route) onSelect;
  final String role;
  final String? selectedRoute;
  final bool canManageUsers;

  @override
  bool updateShouldNotify(covariant _RoleDashboardScope oldWidget) =>
      oldWidget.canManageUsers != canManageUsers ||
      oldWidget.onSelect != onSelect ||
      oldWidget.role != role ||
      oldWidget.selectedRoute != selectedRoute;
}
