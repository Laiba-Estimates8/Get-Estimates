import 'package:flutter/material.dart';

/// Navigation item for a module. [route] is used to identify the module screen.
class ModuleNavItem {
  const ModuleNavItem({
    required this.label,
    required this.icon,
    required this.route,
  });
  final String label;
  final IconData icon;
  final String route;
}

const String routeLeads = '/leads';
const String routeTasks = '/tasks';
const String routeVendors = '/vendors';
const String routeArchitects = '/architects';
const String routeVettingRequests = '/vetting_requests';
const String routeReports = '/reports';
const String routeTickets = '/tickets';
const String routeWhatChimp = '/whatchimp';
const String routeAttendance = '/attendance';
const String routeSalaryLogs = '/salary_logs';
const String routeUsers = '/users';
const String routeVettingForm = '/vetting_form';
const String routeVettingSubmissions = '/vetting_submissions';
const String routeMessaging = '/messaging';
const String routeReachHr = '/reach_hr';
const String routeCxVettingTask = '/cx_vetting_task';
const String routeFinanceLedger = '/finance_ledger';
const String routeFinancePayments = '/finance_payments';
const String routeInvoices = '/invoices';

bool canAccessInvoicesRole(String role) => const {
  'admin',
  'superadmin',
  'super_admin',
  'super admin',
  'super-admin',
  'cto',
  'operationsmanager',
  'financeaccounts',
}.contains(role.toLowerCase());
const String routeVettingCharges = '/vetting_charges';
const String routeBidEye = '/bid_eye';
const String routeApiConnections = '/api_connections';
const String routeProjects = '/projects';
const String routeFabricatorSubscriptions = '/fabricator_subscriptions';
const String routeArchitectSubscriptions = '/architect_subscriptions';
const String routeOfficeTiming = '/office_timing';
const String routePayslip = '/payslip';
const String routeDailyTasks = '/daily_tasks';
const String routeSiteVisits = '/site_visits';

const Set<String> kApiConnectionsAllowedRoles = {
  'technologydevelopment',
  'cto',
  'superadmin',
};

bool canAccessApiConnectionsRole(String role) =>
    kApiConnectionsAllowedRoles.contains(role.trim().toLowerCase());

/// Returns the merged sidebar for a user who holds [roles]. Items are
/// de-duplicated by route, preserving the order of the first occurrence so the
/// primary role's modules appear first. Empty input falls back to the single
/// no-role default returned by [modulesForRole].
List<ModuleNavItem> modulesForRoles(Iterable<String> roles) {
  final cleaned = roles
      .map((r) => r.trim().toLowerCase())
      .where((r) => r.isNotEmpty)
      .toList();
  if (cleaned.isEmpty) return modulesForRole('');
  if (cleaned.length == 1) return modulesForRole(cleaned.first);

  final seen = <String>{};
  final merged = <ModuleNavItem>[];
  for (final role in cleaned) {
    for (final item in modulesForRole(role)) {
      if (seen.add(item.route)) {
        merged.add(item);
      }
    }
  }
  return merged;
}

/// Modules each role can access per Command & Control spec.
List<ModuleNavItem> modulesForRole(String role) {
  return _modulesForRole(role)
      .where(
        (item) => item.route != routeInvoices || canAccessInvoicesRole(role),
      )
      .toList();
}

List<ModuleNavItem> _modulesForRole(String role) {
  final key = role.trim().toLowerCase();
  const all = [
    ModuleNavItem(
      label: 'Invoices',
      icon: Icons.receipt_long_outlined,
      route: routeInvoices,
    ),
    ModuleNavItem(label: 'Employees', icon: Icons.people, route: routeUsers),
    ModuleNavItem(
      label: 'Finance Ledger',
      icon: Icons.account_balance_wallet_outlined,
      route: routeFinanceLedger,
    ),
    ModuleNavItem(
      label: 'Payment Tracker',
      icon: Icons.payments_outlined,
      route: routeFinancePayments,
    ),
    ModuleNavItem(
      label: 'Messaging',
      icon: Icons.forum_outlined,
      route: routeMessaging,
    ),
    ModuleNavItem(label: 'Leads', icon: Icons.person_search, route: routeLeads),
    ModuleNavItem(label: 'Tasks', icon: Icons.task_alt, route: routeTasks),
    ModuleNavItem(
      label: 'Fabricators',
      icon: Icons.precision_manufacturing_outlined,
      route: routeVendors,
    ),
    ModuleNavItem(
      label: 'Architects',
      icon: Icons.architecture,
      route: routeArchitects,
    ),
    ModuleNavItem(
      label: 'Vetting Requests',
      icon: Icons.fact_check,
      route: routeVettingRequests,
    ),
    ModuleNavItem(
      label: 'Vetting Charges',
      icon: Icons.price_change_outlined,
      route: routeVettingCharges,
    ),
    ModuleNavItem(
      label: 'Vetting Submissions',
      icon: Icons.checklist,
      route: routeVettingSubmissions,
    ),
    ModuleNavItem(
      label: 'Reports',
      icon: Icons.description,
      route: routeReports,
    ),
    ModuleNavItem(
      label: 'Customer Tickets',
      icon: Icons.support_agent,
      route: routeTickets,
    ),
    ModuleNavItem(
      label: 'WhatChimp',
      icon: Icons.chat_rounded,
      route: routeWhatChimp,
    ),
    ModuleNavItem(
      label: 'Attendance & Salary',
      icon: Icons.calendar_month,
      route: routeAttendance,
    ),
    ModuleNavItem(
      label: 'Salary Logs',
      icon: Icons.receipt_long_outlined,
      route: routeSalaryLogs,
    ),
  ];
  const leadsTasks = [
    ModuleNavItem(
      label: 'Messaging',
      icon: Icons.forum_outlined,
      route: routeMessaging,
    ),
    ModuleNavItem(
      label: 'Reach HR',
      icon: Icons.contact_support_outlined,
      route: routeReachHr,
    ),
    ModuleNavItem(label: 'Leads', icon: Icons.person_search, route: routeLeads),
    ModuleNavItem(label: 'Tasks', icon: Icons.task_alt, route: routeTasks),
  ];
  const fseTaskOnlyModules = [
    ModuleNavItem(
      label: 'Messaging',
      icon: Icons.forum_outlined,
      route: routeMessaging,
    ),
    ModuleNavItem(
      label: 'Reach HR',
      icon: Icons.contact_support_outlined,
      route: routeReachHr,
    ),
    ModuleNavItem(label: 'My Tasks', icon: Icons.task_alt, route: routeTasks),
    ModuleNavItem(
      label: 'Site Visits',
      icon: Icons.location_on_outlined,
      route: routeSiteVisits,
    ),
  ];
  const qcModules = [
    ModuleNavItem(
      label: 'Messaging',
      icon: Icons.forum_outlined,
      route: routeMessaging,
    ),
    ModuleNavItem(
      label: 'Reach HR',
      icon: Icons.contact_support_outlined,
      route: routeReachHr,
    ),
    ModuleNavItem(
      label: 'Fabricators',
      icon: Icons.precision_manufacturing_outlined,
      route: routeVendors,
    ),
    ModuleNavItem(
      label: 'Architects',
      icon: Icons.architecture,
      route: routeArchitects,
    ),
    ModuleNavItem(
      label: 'Vetting Submissions',
      icon: Icons.checklist,
      route: routeVettingSubmissions,
    ),
    ModuleNavItem(
      label: 'Reports',
      icon: Icons.description,
      route: routeReports,
    ),
  ];
  const vettingModules = [
    ModuleNavItem(
      label: 'Messaging',
      icon: Icons.forum_outlined,
      route: routeMessaging,
    ),
    ModuleNavItem(
      label: 'Reach HR',
      icon: Icons.contact_support_outlined,
      route: routeReachHr,
    ),
    ModuleNavItem(
      label: 'My Vetting Requests',
      icon: Icons.fact_check,
      route: routeVettingRequests,
    ),
    ModuleNavItem(
      label: 'Vetting Form',
      icon: Icons.edit_document,
      route: routeVettingForm,
    ),
    ModuleNavItem(
      label: 'Reports',
      icon: Icons.description,
      route: routeReports,
    ),
  ];
  const cxModules = [
    ModuleNavItem(
      label: 'Messaging',
      icon: Icons.forum_outlined,
      route: routeMessaging,
    ),
    ModuleNavItem(
      label: 'Reach HR',
      icon: Icons.contact_support_outlined,
      route: routeReachHr,
    ),
    ModuleNavItem(
      label: 'Customer Tickets',
      icon: Icons.support_agent,
      route: routeTickets,
    ),
    ModuleNavItem(
      label: 'WhatChimp',
      icon: Icons.chat_rounded,
      route: routeWhatChimp,
    ),
    ModuleNavItem(
      label: 'Vetting Requests',
      icon: Icons.fact_check_outlined,
      route: routeCxVettingTask,
    ),
    ModuleNavItem(
      label: 'Bid Eye',
      icon: Icons.visibility_outlined,
      route: routeBidEye,
    ),
  ];
  const hrModules = [
    ModuleNavItem(label: 'Employees', icon: Icons.people, route: routeUsers),
    ModuleNavItem(
      label: 'HR Request Inbox',
      icon: Icons.contact_support_outlined,
      route: routeReachHr,
    ),
    ModuleNavItem(
      label: 'Salary Logs',
      icon: Icons.receipt_long_outlined,
      route: routeSalaryLogs,
    ),
    ModuleNavItem(
      label: 'Payslip',
      icon: Icons.description_outlined,
      route: routePayslip,
    ),
  ];
  const financeModules = [
    ModuleNavItem(
      label: 'Invoices',
      icon: Icons.receipt_long_outlined,
      route: routeInvoices,
    ),
    ModuleNavItem(
      label: 'Finance Ledger',
      icon: Icons.account_balance_wallet_outlined,
      route: routeFinanceLedger,
    ),
    ModuleNavItem(
      label: 'Payment Tracker',
      icon: Icons.payments_outlined,
      route: routeFinancePayments,
    ),
    ModuleNavItem(
      label: 'Salary Logs',
      icon: Icons.receipt_long_outlined,
      route: routeSalaryLogs,
    ),
    ModuleNavItem(
      label: 'Messaging',
      icon: Icons.forum_outlined,
      route: routeMessaging,
    ),
    ModuleNavItem(
      label: 'Reach HR',
      icon: Icons.contact_support_outlined,
      route: routeReachHr,
    ),
    ModuleNavItem(
      label: 'Fabricators',
      icon: Icons.precision_manufacturing_outlined,
      route: routeVendors,
    ),
    ModuleNavItem(
      label: 'Architects',
      icon: Icons.architecture,
      route: routeArchitects,
    ),
    ModuleNavItem(
      label: 'Reports',
      icon: Icons.description,
      route: routeReports,
    ),
  ];
  const technologyDevelopmentModules = [
    ModuleNavItem(
      label: 'Daily Tasks',
      icon: Icons.today_outlined,
      route: routeDailyTasks,
    ),
    ModuleNavItem(
      label: 'API Connections',
      icon: Icons.settings_ethernet_outlined,
      route: routeApiConnections,
    ),
    ModuleNavItem(
      label: 'Messaging',
      icon: Icons.forum_outlined,
      route: routeMessaging,
    ),
    ModuleNavItem(
      label: 'Reach HR',
      icon: Icons.contact_support_outlined,
      route: routeReachHr,
    ),
  ];
  switch (key) {
    case 'cto':
      return const [
        ModuleNavItem(
          label: 'Daily Tasks',
          icon: Icons.today_outlined,
          route: routeDailyTasks,
        ),
        ModuleNavItem(
          label: 'Office Timing',
          icon: Icons.schedule_outlined,
          route: routeOfficeTiming,
        ),
        ModuleNavItem(
          label: 'Fabricator Subscriptions',
          icon: Icons.workspace_premium_outlined,
          route: routeFabricatorSubscriptions,
        ),
        ModuleNavItem(
          label: 'Architect Subscriptions',
          icon: Icons.architecture_outlined,
          route: routeArchitectSubscriptions,
        ),
        ModuleNavItem(
          label: 'Projects',
          icon: Icons.apartment_outlined,
          route: routeProjects,
        ),
        ModuleNavItem(
          label: 'Bid Eye',
          icon: Icons.visibility_outlined,
          route: routeBidEye,
        ),
        ModuleNavItem(
          label: 'API Connections',
          icon: Icons.settings_ethernet_outlined,
          route: routeApiConnections,
        ),
        ...all,
      ];
    case 'superadmin':
      return const [
        ModuleNavItem(
          label: 'Office Timing',
          icon: Icons.schedule_outlined,
          route: routeOfficeTiming,
        ),
        ModuleNavItem(
          label: 'Fabricator Subscriptions',
          icon: Icons.workspace_premium_outlined,
          route: routeFabricatorSubscriptions,
        ),
        ModuleNavItem(
          label: 'Architect Subscriptions',
          icon: Icons.architecture_outlined,
          route: routeArchitectSubscriptions,
        ),
        ModuleNavItem(
          label: 'Projects',
          icon: Icons.apartment_outlined,
          route: routeProjects,
        ),
        ModuleNavItem(
          label: 'Bid Eye',
          icon: Icons.visibility_outlined,
          route: routeBidEye,
        ),
        ModuleNavItem(
          label: 'API Connections',
          icon: Icons.settings_ethernet_outlined,
          route: routeApiConnections,
        ),
        ...all,
      ];
    case 'admin':
    case 'operationsmanager':
      return const [
        ModuleNavItem(
          label: 'Bid Eye',
          icon: Icons.visibility_outlined,
          route: routeBidEye,
        ),
        ...all,
      ];
    case 'mag':
    case 'magmanager':
      return leadsTasks;
    case 'salesmanager':
      return leadsTasks;
    case 'fse':
      return fseTaskOnlyModules;
    case 'qc':
      return qcModules;
    case 'vettingofficer':
      return vettingModules;
    case 'cx':
      return cxModules;
    case 'hr':
      return hrModules;
    case 'financeaccounts':
      return financeModules;
    case 'technologydevelopment':
      return technologyDevelopmentModules;
    default:
      return all;
  }
}
