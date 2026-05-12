import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/widgets/animated_card.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/services/leads_service.dart';
import 'package:office_suite/services/tasks_service.dart';
import 'package:office_suite/services/vetting_requests_service.dart';
import 'package:office_suite/services/vendors_service.dart';
import 'package:office_suite/services/tickets_service.dart';
import 'package:office_suite/models/ticket_model.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/services/attendance_service.dart';
import 'package:office_suite/services/seed_service.dart';
import 'package:office_suite/models/payroll_model.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/responsive/adaptive_layout.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/screens/finance_ledger_screen.dart';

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
      homeBuilder: (context, role) => const _SuperAdminHomeView(),
    );
  }
}

class _SuperAdminHomeView extends StatefulWidget {
  const _SuperAdminHomeView();

  @override
  State<_SuperAdminHomeView> createState() => _SuperAdminHomeViewState();
}

class _SuperAdminHomeViewState extends State<_SuperAdminHomeView> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(adaptivePagePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header ──────────────────────────────────────────────────────
          FadeSlideIn(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Overview',
                    style: AppText.h2.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  'Real-time data across all departments',
                  style: AppText.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Data cleanup section ─────────────────────────────────────
          const _DataCleanupSection(),
          const SizedBox(height: 24),

          // ── Stat cards row 1 ─────────────────────────────────────────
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
                  stream: UserManagementService().getUsersStream(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Finance snapshot ─────────────────────────────────────────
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

// ── Stat cards layout ─────────────────────────────────────────────────────────

class _StreamStatRow extends StatelessWidget {
  const _StreamStatRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ResponsiveStatsRow(children: children);
  }
}

class _StreamStatCard extends StatelessWidget {
  const _StreamStatCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.stream,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Stream<QuerySnapshot> stream;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return AnimatedStatCard(
            title: title,
            value: 'ERR',
            icon: Icons.error_outline,
            color: Colors.red,
          );
        }
        if (snap.connectionState == ConnectionState.waiting) {
          return AnimatedStatCard(
            title: title,
            value: '…',
            icon: icon,
            color: color,
          );
        }
        final count = snap.hasData ? snap.data!.docs.length : 0;
        return AnimatedStatCard(
          title: title,
          value: '$count',
          icon: icon,
          color: color,
        );
      },
    );
  }
}

// ── Departments data ──────────────────────────────────────────────────────────

const _kDepts = [
  {'label': 'MA&G', 'icon': Icons.insights, 'color': Color(0xFF0369A1)},
  {'label': 'Sales', 'icon': Icons.leaderboard, 'color': Color(0xFF15803D)},
  {'label': 'FSE', 'icon': Icons.engineering, 'color': Color(0xFF92400E)},
  {'label': 'QC', 'icon': Icons.verified_user, 'color': Color(0xFF7C3AED)},
  {'label': 'Vetting', 'icon': Icons.fact_check, 'color': Color(0xFFC2410C)},
  {'label': 'CX', 'icon': Icons.support_agent, 'color': Color(0xFFBE185D)},
  {'label': 'HR', 'icon': Icons.badge, 'color': Color(0xFF0F766E)},
  {
    'label': 'Finance',
    'icon': Icons.account_balance,
    'color': Color(0xFF7C3AED)
  },
  {
    'label': 'Admin',
    'icon': Icons.settings_applications,
    'color': Color(0xFF1D4ED8)
  },
];

// ── Selectable department chips ───────────────────────────────────────────────

// ignore: unused_element
class _DepartmentChips extends StatelessWidget {
  const _DepartmentChips({required this.selected, required this.onSelected});
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final isMobileOrTablet = AppBreakpoints.of(context) != ScreenTier.expanded;
    final chips = _kDepts.map((d) {
      final label = d['label'] as String;
      final color = d['color'] as Color;
      final icon = d['icon'] as IconData;
      final isActive = selected == label;

      return GestureDetector(
        onTap: () => onSelected(label),
        child: AnimatedContainer(
          duration: AppDuration.fast,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? color : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? color : color.withValues(alpha: 0.25),
              width: isActive ? 2 : 1,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                        color: color.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 3))
                  ]
                : AppShadow.card,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: isActive ? Colors.white : color, size: 16),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppText.body.copyWith(
                  color: isActive ? Colors.white : color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();

    if (!isMobileOrTablet) {
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: chips,
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          ...chips.expand((chip) => [chip, const SizedBox(width: 10)]),
        ],
      ),
    );
  }
}

// ── Department KPI Panel ──────────────────────────────────────────────────────

// ignore: unused_element
class _DeptKPIPanel extends StatelessWidget {
  const _DeptKPIPanel({required this.dept});
  final String dept;

  @override
  Widget build(BuildContext context) {
    final deptData = _kDepts.firstWhere((d) => d['label'] == dept);
    final color = deptData['color'] as Color;
    final icon = deptData['icon'] as IconData;

    return AnimatedSize(
      duration: AppDuration.normal,
      curve: Curves.easeInOut,
      child: HoverCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Text('$dept — KPI Dashboard',
                    style: AppText.h3
                        .copyWith(color: color, fontWeight: FontWeight.w700)),
              ],
            ),
            Divider(height: 28, color: AppColors.border.withValues(alpha: 0.6)),

            // Delegate to dept-specific builder
            _buildDeptContent(context, color),
          ],
        ),
      ),
    );
  }

  Widget _buildDeptContent(BuildContext context, Color color) {
    switch (dept) {
      case 'MA&G':
        return _MAGKpi(color: color);
      case 'Sales':
        return _SalesKpi(color: color);
      case 'FSE':
        return _FSEKpi(color: color);
      case 'QC':
        return _QCKpi(color: color);
      case 'Vetting':
        return _VettingKpi(color: color);
      case 'CX':
        return _CXKpi(color: color);
      case 'HR':
        return _HRKpi(color: color);
      case 'Finance':
        return _FinanceKpi(color: color);
      case 'Admin':
        return _AdminKpi(color: color);
      default:
        return const SizedBox.shrink();
    }
  }
}

// ── Helper: mini stat tile ────────────────────────────────────────────────────

class _MiniStat extends StatelessWidget {
  const _MiniStat(
      {required this.label,
      required this.value,
      required this.color,
      this.icon});
  final String label, value;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: AppShadow.card,
          border: Border.all(color: color.withValues(alpha: 0.18), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 15, color: color),
              ),
              const SizedBox(height: 8),
            ],
            Text(value,
                style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: AppText.label.copyWith(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar(
      {required this.label,
      required this.value,
      required this.max,
      required this.color});
  final String label;
  final int value, max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = max > 0 ? (value / max).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style:
                      AppText.bodySmall.copyWith(fontWeight: FontWeight.w500)),
              Text('$value',
                  style: AppText.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: color.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 7,
            ),
          ),
        ],
      ),
    );
  }
}

// ── MA&G KPI ──────────────────────────────────────────────────────────────────

class _MAGKpi extends StatelessWidget {
  const _MAGKpi({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: LeadsService().getLeadsStream(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final total = docs.length;
        final newL =
            docs.where((d) => (d.data() as Map)['status'] == 'New').length;
        final assigned =
            docs.where((d) => (d.data() as Map)['status'] == 'Assigned').length;
        final interested = docs
            .where((d) => (d.data() as Map)['status'] == 'Interested')
            .length;
        final vetting =
            docs.where((d) => (d.data() as Map)['status'] == 'Vetting').length;
        final bidSent =
            docs.where((d) => (d.data() as Map)['status'] == 'BidSent').length;
        final approved =
            docs.where((d) => (d.data() as Map)['status'] == 'Approved').length;
        final rejected =
            docs.where((d) => (d.data() as Map)['status'] == 'Rejected').length;
        final winRate =
            total > 0 ? (approved / total * 100).toStringAsFixed(0) : '0';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _MiniStat(label: 'Total Leads', value: '$total', color: color),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Win Rate',
                  value: '$winRate%',
                  color: AppColors.success),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Rejected',
                  value: '$rejected',
                  color: AppColors.error),
            ]),
            const SizedBox(height: 16),
            Text('Lead Funnel',
                style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _ProgressBar(
                label: 'New', value: newL, max: total, color: Colors.grey),
            _ProgressBar(
                label: 'Assigned',
                value: assigned,
                max: total,
                color: Colors.blue),
            _ProgressBar(
                label: 'Interested',
                value: interested,
                max: total,
                color: Colors.amber),
            _ProgressBar(
                label: 'Vetting',
                value: vetting,
                max: total,
                color: Colors.purple),
            _ProgressBar(
                label: 'Bid Sent',
                value: bidSent,
                max: total,
                color: Colors.teal),
            _ProgressBar(
                label: 'Approved',
                value: approved,
                max: total,
                color: AppColors.success),
            _ProgressBar(
                label: 'Rejected',
                value: rejected,
                max: total,
                color: AppColors.error),
          ],
        );
      },
    );
  }
}

// ── Sales KPI ─────────────────────────────────────────────────────────────────

class _SalesKpi extends StatelessWidget {
  const _SalesKpi({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: LeadsService().getLeadsStream(),
      builder: (context, leadSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream: TasksService().getTasksStream(),
          builder: (context, taskSnap) {
            final leads = leadSnap.data?.docs ?? [];
            final tasks = taskSnap.data?.docs ?? [];

            final totalLeads = leads.length;
            final approved = leads
                .where((d) => (d.data() as Map)['status'] == 'Approved')
                .length;
            final rejected = leads
                .where((d) => (d.data() as Map)['status'] == 'Rejected')
                .length;
            final pipeline = totalLeads - approved - rejected;
            final convRate = totalLeads > 0
                ? (approved / totalLeads * 100).toStringAsFixed(0)
                : '0';

            final totalTasks = tasks.length;
            final doneTasks = tasks
                .where((d) => (d.data() as Map)['status'] == 'Completed')
                .length;
            final taskRate = totalTasks > 0
                ? (doneTasks / totalTasks * 100).toStringAsFixed(0)
                : '0';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  _MiniStat(
                      label: 'Pipeline', value: '$pipeline', color: color),
                  const SizedBox(width: 10),
                  _MiniStat(
                      label: 'Conversion',
                      value: '$convRate%',
                      color: AppColors.success),
                  const SizedBox(width: 10),
                  _MiniStat(
                      label: 'Task Done',
                      value: '$taskRate%',
                      color: const Color(0xFF0F766E)),
                ]),
                const SizedBox(height: 16),
                Text('Sales Pipeline',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                _ProgressBar(
                    label: 'Approved',
                    value: approved,
                    max: totalLeads,
                    color: AppColors.success),
                _ProgressBar(
                    label: 'In Pipeline',
                    value: pipeline,
                    max: totalLeads,
                    color: Colors.blue),
                _ProgressBar(
                    label: 'Rejected',
                    value: rejected,
                    max: totalLeads,
                    color: AppColors.error),
                const SizedBox(height: 12),
                Text('Task Completion',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                _ProgressBar(
                    label: 'Completed',
                    value: doneTasks,
                    max: totalTasks,
                    color: AppColors.success),
                _ProgressBar(
                    label: 'Remaining',
                    value: totalTasks - doneTasks,
                    max: totalTasks,
                    color: Colors.orange),
              ],
            );
          },
        );
      },
    );
  }
}

// ── FSE KPI ───────────────────────────────────────────────────────────────────

class _FSEKpi extends StatelessWidget {
  const _FSEKpi({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: TasksService().getTasksStream(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final total = docs.length;
        final completed = docs
            .where((d) => (d.data() as Map)['status'] == 'Completed')
            .length;
        final inProg = docs
            .where((d) => (d.data() as Map)['status'] == 'In Progress')
            .length;
        final pending =
            docs.where((d) => (d.data() as Map)['status'] == 'Pending').length;
        final geoV =
            docs.where((d) => (d.data() as Map)['geoVerified'] == true).length;
        final attached = docs
            .where((d) => (d.data() as Map)['attachmentUrl'] != null)
            .length;

        final siteVisit = docs
            .where((d) => (d.data() as Map)['taskType'] == 'SiteVisit')
            .length;
        final followUp = docs
            .where((d) => (d.data() as Map)['taskType'] == 'FollowUp')
            .length;
        final vetting = docs
            .where((d) => (d.data() as Map)['taskType'] == 'Vetting')
            .length;
        final kyc = docs
            .where((d) => (d.data() as Map)['taskType'] == 'Fabricator KYC')
            .length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _MiniStat(label: 'Total Tasks', value: '$total', color: color),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Completed',
                  value: '$completed',
                  color: AppColors.success,
                  icon: Icons.check_circle_outline),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'GPS Verified',
                  value: '$geoV',
                  color: Colors.teal,
                  icon: Icons.gps_fixed),
            ]),
            const SizedBox(height: 16),
            Text('Task Status',
                style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _ProgressBar(
                label: 'Completed',
                value: completed,
                max: total,
                color: AppColors.success),
            _ProgressBar(
                label: 'In Progress',
                value: inProg,
                max: total,
                color: Colors.blue),
            _ProgressBar(
                label: 'Pending',
                value: pending,
                max: total,
                color: Colors.orange),
            const SizedBox(height: 12),
            Text('Task Types',
                style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _ProgressBar(
                label: 'Site Visit',
                value: siteVisit,
                max: total,
                color: color),
            _ProgressBar(
                label: 'Follow Up',
                value: followUp,
                max: total,
                color: Colors.blue),
            _ProgressBar(
                label: 'Vetting',
                value: vetting,
                max: total,
                color: Colors.purple),
            _ProgressBar(
                label: 'Fabricator KYC',
                value: kyc,
                max: total,
                color: Colors.teal),
            const SizedBox(height: 8),
            Row(children: [
              _MiniStat(
                  label: 'Attachments',
                  value: '$attached',
                  color: Colors.indigo,
                  icon: Icons.attach_file),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Pending',
                  value: '$pending',
                  color: Colors.orange,
                  icon: Icons.hourglass_empty),
            ]),
          ],
        );
      },
    );
  }
}

// ── QC KPI ────────────────────────────────────────────────────────────────────

class _QCKpi extends StatelessWidget {
  const _QCKpi({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: VendorsService().getVendorsStream(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final total = docs.length;
        final approved = docs
            .where((d) => (d.data() as Map)['kycStatus'] == 'Approved')
            .length;
        final pending = docs
            .where((d) => (d.data() as Map)['kycStatus'] == 'Pending')
            .length;
        final rejected = docs
            .where((d) => (d.data() as Map)['kycStatus'] == 'Rejected')
            .length;
        final rate =
            total > 0 ? (approved / total * 100).toStringAsFixed(0) : '0';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _MiniStat(
                  label: 'Total Fabricators', value: '$total', color: color),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Approved',
                  value: '$approved',
                  color: AppColors.success,
                  icon: Icons.verified),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Approval Rate', value: '$rate%', color: Colors.teal),
            ]),
            const SizedBox(height: 16),
            Text('Fabricator KYC Status',
                style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _ProgressBar(
                label: 'Approved',
                value: approved,
                max: total,
                color: AppColors.success),
            _ProgressBar(
                label: 'Pending',
                value: pending,
                max: total,
                color: Colors.orange),
            _ProgressBar(
                label: 'Rejected',
                value: rejected,
                max: total,
                color: AppColors.error),
          ],
        );
      },
    );
  }
}

// ── Vetting KPI ───────────────────────────────────────────────────────────────

class _VettingKpi extends StatelessWidget {
  const _VettingKpi({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: VettingRequestsService().getVettingRequestsStream(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final total = docs.length;
        final pending =
            docs.where((d) => (d.data() as Map)['status'] == 'Pending').length;
        final inProg = docs
            .where((d) => (d.data() as Map)['status'] == 'In Progress')
            .length;
        final done = docs
            .where((d) => (d.data() as Map)['status'] == 'Completed')
            .length;
        final rate = total > 0 ? (done / total * 100).toStringAsFixed(0) : '0';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _MiniStat(label: 'Total Requests', value: '$total', color: color),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Completed',
                  value: '$done',
                  color: AppColors.success,
                  icon: Icons.task_alt),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Completion', value: '$rate%', color: Colors.teal),
            ]),
            const SizedBox(height: 16),
            Text('Inspection Pipeline',
                style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _ProgressBar(
                label: 'Completed',
                value: done,
                max: total,
                color: AppColors.success),
            _ProgressBar(
                label: 'In Progress',
                value: inProg,
                max: total,
                color: Colors.blue),
            _ProgressBar(
                label: 'Pending',
                value: pending,
                max: total,
                color: Colors.orange),
          ],
        );
      },
    );
  }
}

// ── CX KPI ────────────────────────────────────────────────────────────────────

class _CXKpi extends StatelessWidget {
  const _CXKpi({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: TicketsService().getTicketsStream(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final total = docs.length;
        String docStatus(dynamic doc) => TicketModel.normalizeStatusKey(
            (doc.data() as Map?)?.cast<String, dynamic>()['status']);
        final open = docs.where((d) => docStatus(d) == 'open').length;
        final inProg = docs.where((d) => docStatus(d) == 'pending').length;
        final resolved = docs
            .where((d) {
              final k = docStatus(d);
              return k == 'resolved' || k == 'closed';
            })
            .length;
        final resRate =
            total > 0 ? (resolved / total * 100).toStringAsFixed(0) : '0';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _MiniStat(label: 'Total Tickets', value: '$total', color: color),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Open',
                  value: '$open',
                  color: Colors.orange,
                  icon: Icons.error_outline),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Resolution',
                  value: '$resRate%',
                  color: AppColors.success),
            ]),
            const SizedBox(height: 16),
            Text('Ticket Status',
                style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _ProgressBar(
                label: 'Resolved',
                value: resolved,
                max: total,
                color: AppColors.success),
            _ProgressBar(
                label: 'In Progress',
                value: inProg,
                max: total,
                color: Colors.blue),
            _ProgressBar(
                label: 'Open', value: open, max: total, color: Colors.orange),
          ],
        );
      },
    );
  }
}

// ── HR KPI ────────────────────────────────────────────────────────────────────

class _HRKpi extends StatelessWidget {
  const _HRKpi({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: UserManagementService().getUsersStream(),
      builder: (context, empSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream: AttendanceService().streamAllToday(),
          builder: (context, attSnap) {
            final employees = empSnap.data?.docs ?? [];
            final attDocs = attSnap.data?.docs ?? [];

            final totalEmp = employees.length;
            final active = employees
                .where((d) => (d.data() as Map)['isActive'] != false)
                .length;
            final loggedIn = attDocs.length;
            final onDuty = attDocs
                .where((d) => (d.data() as Map)['status'] == 'OnDuty')
                .length;
            final present = attDocs
                .where((d) => (d.data() as Map)['status'] == 'Present')
                .length;
            final attRate = active > 0
                ? (loggedIn / active * 100).clamp(0, 100).toStringAsFixed(0)
                : '0';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  _MiniStat(
                      label: 'Employees', value: '$totalEmp', color: color),
                  const SizedBox(width: 10),
                  _MiniStat(
                      label: 'Active',
                      value: '$active',
                      color: AppColors.success),
                  const SizedBox(width: 10),
                  _MiniStat(
                      label: 'Attendance',
                      value: '$attRate%',
                      color: Colors.blue),
                ]),
                const SizedBox(height: 16),
                Text('Today\'s Attendance',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                _ProgressBar(
                    label: 'Checked In',
                    value: loggedIn,
                    max: active,
                    color: AppColors.success),
                _ProgressBar(
                    label: 'On Duty',
                    value: onDuty,
                    max: loggedIn,
                    color: Colors.blue),
                _ProgressBar(
                    label: 'Present',
                    value: present,
                    max: loggedIn,
                    color: Colors.teal),
                _ProgressBar(
                    label: 'Not Logged',
                    value: active - loggedIn,
                    max: active,
                    color: Colors.orange),
              ],
            );
          },
        );
      },
    );
  }
}

// ── Finance KPI ───────────────────────────────────────────────────────────────

class _FinanceKpi extends StatelessWidget {
  const _FinanceKpi({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    final payrollService = AttendanceService();
    return StreamBuilder<QuerySnapshot>(
      stream: payrollService.getPayrollStream(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final payrolls = docs.map(PayrollModel.fromFirestore).toList();

        final totalGross = payrolls.fold<double>(0, (a, p) => a + p.baseSalary);
        final totalDeductions =
            payrolls.fold<double>(0, (a, p) => a + p.deductions);
        final totalNet = payrolls.fold<double>(0, (a, p) => a + p.netSalary);
        final employees = docs.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _MiniStat(label: 'Employees', value: '$employees', color: color),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Net Payable',
                  value: 'PKR ${(totalNet / 1000).toStringAsFixed(0)}K',
                  color: AppColors.success),
            ]),
            const SizedBox(height: 16),
            Text('Payroll Summary',
                style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _ProgressBar(
                label: 'Gross Salary',
                value: totalGross.round(),
                max: totalGross.round().clamp(1, 999999999),
                color: color),
            _ProgressBar(
                label: 'Deductions',
                value: totalDeductions.round(),
                max: totalGross.round().clamp(1, 999999999),
                color: AppColors.error),
            _ProgressBar(
                label: 'Net Payable',
                value: totalNet.round(),
                max: totalGross.round().clamp(1, 999999999),
                color: AppColors.success),
          ],
        );
      },
    );
  }
}

// ── Admin KPI ─────────────────────────────────────────────────────────────────

class _AdminKpi extends StatelessWidget {
  const _AdminKpi({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: UserManagementService().getUsersStream(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final total = docs.length;
        final active =
            docs.where((d) => (d.data() as Map)['isActive'] != false).length;
        final inactive = total - active;

        // Count per role
        final roleCounts = <String, int>{};
        for (final d in docs) {
          final role = (d.data() as Map)['role'] as String? ?? 'Unknown';
          roleCounts[role] = (roleCounts[role] ?? 0) + 1;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _MiniStat(label: 'Total Users', value: '$total', color: color),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Active',
                  value: '$active',
                  color: AppColors.success,
                  icon: Icons.check_circle),
              const SizedBox(width: 10),
              _MiniStat(
                  label: 'Inactive',
                  value: '$inactive',
                  color: AppColors.error,
                  icon: Icons.block),
            ]),
            const SizedBox(height: 16),
            Text('Users by Department',
                style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...roleCounts.entries.map((e) => _ProgressBar(
                label: e.key, value: e.value, max: total, color: color)),
          ],
        );
      },
    );
  }
}

// ── Data cleanup section ──────────────────────────────────────────────────────

class _DataCleanupSection extends StatefulWidget {
  const _DataCleanupSection();

  @override
  State<_DataCleanupSection> createState() => _DataCleanupSectionState();
}

class _DataCleanupSectionState extends State<_DataCleanupSection> {
  bool _processing = false;
  String? _result;

  Future<void> _removeDummyData() async {
    setState(() {
      _processing = true;
      _result = null;
    });
    try {
      await SeedService().clearDummyDataKeepUsers();
      if (mounted) {
        setState(() {
          _result = 'Dummy data removed successfully. Users were kept.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _result = 'Failed: $e');
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _seedSixMonthsDummyData() async {
    setState(() {
      _processing = true;
      _result = null;
    });
    try {
      await SeedService().seedBusinessDummyDataLastSixMonths();
      if (mounted) {
        setState(() {
          _result =
              '6-month dummy data seeded successfully and widgets refreshed.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _result = 'Failed: $e');
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return HoverCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_upload_outlined,
                  color: AppColors.primary, size: 22),
              const SizedBox(width: 10),
              Text('Remove Dummy Data',
                  style: AppText.h3.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Delete existing dummy data or seed a fresh 6-month business dataset. Users are always preserved.',
            style: AppText.bodySmall,
          ),
          const SizedBox(height: 16),
          ResponsiveActionBar(
            children: [
              _SeedButton(
                label: 'Seed 6-Month Dummy Data',
                icon: Icons.dataset_outlined,
                color: AppColors.primary,
                isLoading: _processing,
                onTap: _seedSixMonthsDummyData,
              ),
              _SeedButton(
                label: 'Remove All Dummy Data',
                icon: Icons.delete_sweep_outlined,
                color: AppColors.error,
                isLoading: _processing,
                onTap: _removeDummyData,
              ),
            ],
          ),
          if (_result != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _result!.startsWith('Failed')
                    ? AppColors.error.withValues(alpha: 0.08)
                    : AppColors.success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _result!.startsWith('Failed')
                      ? AppColors.error.withValues(alpha: 0.3)
                      : AppColors.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _result!.startsWith('Failed')
                        ? Icons.error_outline
                        : Icons.check_circle_outline,
                    size: 16,
                    color: _result!.startsWith('Failed')
                        ? AppColors.error
                        : AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _result!,
                      style: AppText.bodySmall.copyWith(
                        color: _result!.startsWith('Failed')
                            ? AppColors.error
                            : AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SeedButton extends StatefulWidget {
  const _SeedButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.isLoading,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  State<_SeedButton> createState() => _SeedButtonState();
}

class _SeedButtonState extends State<_SeedButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor:
          widget.isLoading ? SystemMouseCursors.wait : SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.isLoading ? null : widget.onTap,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: widget.isLoading
                ? widget.color.withValues(alpha: 0.5)
                : (_hovered
                    ? widget.color.withValues(alpha: 0.85)
                    : widget.color),
            borderRadius: BorderRadius.circular(10),
            boxShadow: _hovered && !widget.isLoading
                ? [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    )
                  ]
                : [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.isLoading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              else
                Icon(widget.icon, color: Colors.white, size: 15),
              const SizedBox(width: 7),
              Text(
                widget.isLoading ? 'Processing…' : widget.label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
