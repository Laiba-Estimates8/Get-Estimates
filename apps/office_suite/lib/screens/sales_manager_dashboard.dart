import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/widgets/animated_card.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/services/leads_service.dart';
import 'package:office_suite/services/tasks_service.dart';
import 'package:office_suite/models/lead_model.dart';
import 'package:office_suite/models/task_model.dart';
import 'package:office_suite/modules/tasks/screens/tasks_screen.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';

class SalesManagerDashboard extends StatelessWidget {
  const SalesManagerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Sales Manager',
      icon: Icons.leaderboard,
      subtitle: 'Sales pipeline and FSE performance oversight',
      role: 'SalesManager',
      capabilities: const [
        'Full access to all FSE capabilities.',
        'Monitor FSE performance and review site-visit reports.',
        'Reassign tasks and manage overall sales conversions.',
      ],
      homeBuilder: (context, role) => const _SalesManagerHomeView(),
    );
  }
}

class _SalesManagerHomeView extends StatelessWidget {
  const _SalesManagerHomeView();

  @override
  Widget build(BuildContext context) {
    final leadsService = LeadsService();
    final tasksService = TasksService();

    return StreamBuilder<QuerySnapshot>(
      stream: leadsService.getLeadsStream(),
      builder: (context, leadsSnap) {
        final leads = leadsSnap.hasData
            ? leadsSnap.data!.docs
                  .map((d) => LeadModel.fromFirestore(d))
                  .toList()
            : <LeadModel>[];

        final total = leads.length;
        final approved = leads.where((l) => l.status == 'Approved').length;
        final rejected = leads.where((l) => l.status == 'Rejected').length;
        final approvalRate = total > 0
            ? '${(approved / total * 100).toStringAsFixed(0)}%'
            : '0%';

        return SingleChildScrollView(
          padding: EdgeInsets.all(adaptivePagePadding(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Pipeline stats ──
              AppSectionHeader(
                title: 'Sales Pipeline',
                subtitle: 'Live pipeline overview',
              ),
              const SizedBox(height: 12),
              StreamBuilder<QuerySnapshot>(
                stream: tasksService.getTasksStream(),
                builder: (context, taskSnap) {
                  final tasks = taskSnap.hasData
                      ? taskSnap.data!.docs
                            .map((d) => TaskModel.fromFirestore(d))
                            .toList()
                      : <TaskModel>[];
                  final pendingToAssign = tasks
                      .where(
                        (t) =>
                            t.status == TaskStatus.pending &&
                            t.assignedTo.trim().isEmpty,
                      )
                      .length;

                  final cards = <Widget>[
                    AnimatedStatCard(
                      title: 'Total Leads',
                      value: '$total',
                      icon: Icons.people_outline,
                      color: AppColors.chartBlue,
                    ),
                    AnimatedStatCard(
                      title: 'Orders',
                      value: '$approved',
                      icon: Icons.check_circle_outline,
                      color: AppColors.success,
                    ),
                    AnimatedStatCard(
                      title: 'Junk Leads',
                      value: '$rejected',
                      icon: Icons.cancel_outlined,
                      color: AppColors.error,
                    ),
                    AnimatedStatCard(
                      title: 'Win Rate',
                      value: approvalRate,
                      icon: Icons.leaderboard,
                      color: AppColors.chartTeal,
                    ),
                    AnimatedStatCard(
                      title: 'Tasks To Assign',
                      value: '$pendingToAssign',
                      icon: Icons.assignment_late_outlined,
                      color: AppColors.warning,
                      onTap: () {
                        TasksScreen.queueManagerStatus(TaskStatus.pending);
                        RoleDashboardWithModules.openModule(
                          context,
                          routeTasks,
                        );
                      },
                    ),
                  ];

                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: cards.map((w) {
                      final columns = adaptiveColumns(
                        context,
                        compact: 2,
                        medium: 2,
                        expanded: 4,
                      );
                      final width =
                          (MediaQuery.of(context).size.width -
                              (adaptivePagePadding(context) * 2) -
                              ((columns - 1) * 10)) /
                          columns;
                      return SizedBox(
                        width: width.clamp(150, 320).toDouble(),
                        child: w,
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 16),

              const SizedBox(height: 16),
              // ── Recent Leads ──
              AppSectionHeader(title: 'Recent Leads'),
              const SizedBox(height: 10),
              SectionCard(
                title: 'Latest 5 Leads',
                icon: Icons.person_search_outlined,
                color: AppColors.chartBlue,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: leads
                      .take(5)
                      .map(
                        (l) => Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: _statusColor(
                                    l.status,
                                  ).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.person_outline,
                                  color: _statusColor(l.status),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.customerName.isNotEmpty
                                          ? l.customerName
                                          : l.address,
                                      style: AppText.body.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      l.phone.isNotEmpty
                                          ? l.phone
                                          : (l.assignedTo ?? 'Unassigned'),
                                      style: AppText.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              AppStatusBadge(
                                label: l.status,
                                color: _statusColor(l.status),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Color _statusColor(String s) {
  switch (s) {
    case 'Assigned':
      return AppColors.statusAssigned;
    case 'In Progress':
      return AppColors.statusInterested;
    case 'Visit Complete':
      return AppColors.statusVetting;
    case 'Quotation Sent':
      return AppColors.statusBidSent;
    case 'Order Generated':
      return AppColors.statusApproved;
    case 'Junk Lead':
      return AppColors.statusRejected;
    default:
      return AppColors.statusNew;
  }
}
