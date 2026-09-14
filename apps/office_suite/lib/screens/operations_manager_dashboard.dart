import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/features/fabricator_verification/domain/entities/fabricator_verification_record.dart';
import 'package:office_suite/features/fabricator_verification/fabricator_verification_feature.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/widgets/animated_card.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/services/leads_service.dart';
import 'package:office_suite/services/tasks_service.dart';
import 'package:office_suite/services/vendors_service.dart';
import 'package:office_suite/services/vetting_requests_service.dart';
import 'package:office_suite/services/tickets_service.dart';
import 'package:office_suite/models/ticket_model.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/services/attendance_service.dart';
import 'package:office_suite/screens/create_user_screen.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/responsive/adaptive_layout.dart';

class OperationsManagerDashboard extends StatelessWidget {
  const OperationsManagerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Admin & Operations Manager',
      icon: Icons.settings_applications,
      subtitle: 'Full operational monitoring across all departments',
      role: 'OperationsManager',
      capabilities: const [
        'Full operational monitoring across Market Analysis & Growth, Sales, QC, CX, and HR.',
        'Identifies bottlenecks in the pipeline.',
        'Ensures field teams operate efficiently.',
      ],
      homeBuilder: (context, role) => const _OpsHomeView(),
    );
  }
}

class _OpsHomeView extends StatelessWidget {
  const _OpsHomeView();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(adaptivePagePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header ──────────────────────────────────────────────────
          FadeSlideIn(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 700;
                final info = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pipeline Overview',
                      style: AppText.h2.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Live data across all collections',
                      style: AppText.bodySmall,
                    ),
                  ],
                );
                final action = _HoverButton(
                  label: 'New Employee',
                  icon: Icons.person_add_outlined,
                  onTap: !RoleDashboardWithModules.canManageUsers(context)
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CreateUserScreen(),
                          ),
                        ),
                );
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [info, const SizedBox(height: 10), action],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: info),
                    action,
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // ── Stat cards row 1 ────────────────────────────────────────
          FadeSlideIn(
            delay: const Duration(milliseconds: 60),
            child: _StatRow(
              children: [
                _LiveStatCard(
                  title: 'Leads',
                  icon: Icons.person_search_outlined,
                  color: AppColors.primary,
                  stream: LeadsService().getLeadsStream(),
                ),
                _LiveStatCard(
                  title: 'Tasks',
                  icon: Icons.task_alt_outlined,
                  color: const Color(0xFF0F766E),
                  stream: TasksService().getTasksStream(),
                ),
                _LiveStatCard(
                  title: 'Fabricators',
                  icon: Icons.precision_manufacturing_outlined,
                  color: const Color(0xFF1D4ED8),
                  stream: VendorsService().getVendorsStream(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Stat cards row 2 ────────────────────────────────────────
          FadeSlideIn(
            delay: const Duration(milliseconds: 100),
            child: _StatRow(
              children: [
                _LiveStatCard(
                  title: 'Vetting Reqs',
                  icon: Icons.fact_check_outlined,
                  color: AppColors.warning,
                  stream: VettingRequestsService().getVettingRequestsStream(),
                ),
                _LiveStatCard(
                  title: 'Tickets',
                  icon: Icons.support_agent,
                  color: const Color(0xFFBE185D),
                  stream: TicketsService().getTicketsStream(),
                ),
                _LiveStatCard(
                  title: 'Employees',
                  icon: Icons.people_outline,
                  color: const Color(0xFF6D28D9),
                  stream: UserManagementService().getOfficeStaffStream(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Department Status — LIVE ────────────────────────────────
          FadeSlideIn(
            delay: const Duration(milliseconds: 140),
            child: AppSectionHeader(title: 'Department Status'),
          ),
          const SizedBox(height: 12),

          // MA&G — leads breakdown
          FadeSlideIn(
            delay: const Duration(milliseconds: 160),
            child: _LiveDeptCard(
              dept: 'Market Analysis & Growth — Lead Generation',
              icon: Icons.insights,
              color: const Color(0xFF0369A1),
              stream: LeadsService().getLeadsStream(),
              toDocs: _docsFromQuerySnapshot,
              buildDetail: (docs) {
                final total = docs.length;
                final newL = docs
                    .where((d) => (d.data() as Map)['status'] == 'New')
                    .length;
                final assigned = docs
                    .where((d) => (d.data() as Map)['status'] == 'Assigned')
                    .length;
                return '$total leads  •  $newL new  •  $assigned assigned';
              },
              buildStatus: (docs) {
                final newL = docs
                    .where((d) => (d.data() as Map)['status'] == 'New')
                    .length;
                return newL > 0 ? '$newL new leads' : 'All assigned';
              },
              buildStatusColor: (docs) {
                final newL = docs
                    .where((d) => (d.data() as Map)['status'] == 'New')
                    .length;
                return newL > 0 ? Colors.blue : AppColors.success;
              },
            ),
          ),

          // Sales — tasks breakdown
          FadeSlideIn(
            delay: const Duration(milliseconds: 180),
            child: _LiveDeptCard(
              dept: 'Sales — Field Operations',
              icon: Icons.engineering,
              color: const Color(0xFF92400E),
              stream: TasksService().getTasksStream(),
              toDocs: _docsFromQuerySnapshot,
              buildDetail: (docs) {
                final total = docs.length;
                final pending = docs
                    .where((d) => (d.data() as Map)['status'] == 'Pending')
                    .length;
                final inProg = docs
                    .where((d) => (d.data() as Map)['status'] == 'In Progress')
                    .length;
                final done = docs
                    .where((d) => (d.data() as Map)['status'] == 'Completed')
                    .length;
                return '$total tasks  •  $pending pending  •  $inProg active  •  $done done';
              },
              buildStatus: (docs) {
                final inProg = docs
                    .where((d) => (d.data() as Map)['status'] == 'In Progress')
                    .length;
                return inProg > 0 ? '$inProg in progress' : 'Idle';
              },
              buildStatusColor: (docs) {
                final inProg = docs
                    .where((d) => (d.data() as Map)['status'] == 'In Progress')
                    .length;
                return inProg > 0 ? Colors.blue : Colors.grey;
              },
            ),
          ),

          // QC — fabricator KYC breakdown
          FadeSlideIn(
            delay: const Duration(milliseconds: 200),
            child: _LiveVerificationDeptCard(
              dept: 'QC — Fabricator KYC',
              icon: Icons.precision_manufacturing_outlined,
              color: const Color(0xFF7C3AED),
            ),
          ),

          // Vetting — requests breakdown
          FadeSlideIn(
            delay: const Duration(milliseconds: 220),
            child: _LiveDeptCard(
              dept: 'Vetting — Inspections',
              icon: Icons.fact_check,
              color: const Color(0xFFC2410C),
              stream: VettingRequestsService().getVettingRequestsStream(),
              toDocs: _docsFromQuerySnapshot,
              buildDetail: (docs) {
                final total = docs.length;
                final pending = docs
                    .where((d) => (d.data() as Map)['status'] == 'Pending')
                    .length;
                final inProg = docs
                    .where((d) => (d.data() as Map)['status'] == 'In Progress')
                    .length;
                final done = docs
                    .where((d) => (d.data() as Map)['status'] == 'Completed')
                    .length;
                return '$total requests  •  $pending pending  •  $inProg active  •  $done done';
              },
              buildStatus: (docs) {
                final inProg = docs
                    .where((d) => (d.data() as Map)['status'] == 'In Progress')
                    .length;
                return inProg > 0 ? '$inProg in progress' : 'Clear';
              },
              buildStatusColor: (docs) {
                final inProg = docs
                    .where((d) => (d.data() as Map)['status'] == 'In Progress')
                    .length;
                return inProg > 0 ? Colors.teal : AppColors.success;
              },
            ),
          ),

          // CX — tickets breakdown
          FadeSlideIn(
            delay: const Duration(milliseconds: 240),
            child: _LiveDeptCard(
              dept: 'CX — Support Tickets',
              icon: Icons.support_agent,
              color: const Color(0xFFBE185D),
              stream: TicketsService().getTicketsStream(),
              toDocs: _docsFromQuerySnapshot,
              buildDetail: (docs) {
                String sk(dynamic d) =>
                    TicketModel.normalizeStatusKey((d.data() as Map)['status']);
                final total = docs.length;
                final open = docs.where((d) => sk(d) == 'open').length;
                final inProg = docs.where((d) => sk(d) == 'pending').length;
                final resolved = docs.where((d) {
                  final key = sk(d);
                  return key == 'resolved' || key == 'closed';
                }).length;
                return '$total tickets  •  $open open  •  $inProg in progress  •  '
                    '$resolved resolved/closed';
              },
              buildStatus: (docs) {
                String sk(dynamic d) =>
                    TicketModel.normalizeStatusKey((d.data() as Map)['status']);
                final attn = docs
                    .where((d) => sk(d) == 'open' || sk(d) == 'pending')
                    .length;
                return attn > 0 ? '$attn needing attention' : 'All resolved';
              },
              buildStatusColor: (docs) {
                String sk(dynamic d) =>
                    TicketModel.normalizeStatusKey((d.data() as Map)['status']);
                final attn = docs
                    .where((d) => sk(d) == 'open' || sk(d) == 'pending')
                    .length;
                return attn > 0 ? Colors.purple : AppColors.success;
              },
            ),
          ),

          // HR — attendance today
          FadeSlideIn(
            delay: const Duration(milliseconds: 260),
            child: _LiveDeptCard(
              dept: 'HR — Attendance & Payroll',
              icon: Icons.badge,
              color: const Color(0xFF0F766E),
              stream: AttendanceService().streamAllToday(),
              toDocs: _docsFromAttendanceList,
              buildDetail: (docs) {
                final total = docs.length;
                final onDuty = docs
                    .where((d) => (d.data() as Map)['status'] == 'OnDuty')
                    .length;
                final present = docs
                    .where((d) => (d.data() as Map)['status'] == 'Present')
                    .length;
                return '$total checked in today  •  $onDuty on duty  •  $present present';
              },
              buildStatus: (docs) {
                final total = docs.length;
                return total > 0 ? '$total logged today' : 'No check-ins yet';
              },
              buildStatusColor: (docs) {
                return docs.isNotEmpty ? AppColors.success : Colors.grey;
              },
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _LiveVerificationDeptCard extends StatelessWidget {
  const _LiveVerificationDeptCard({
    required this.dept,
    required this.icon,
    required this.color,
  });

  final String dept;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FabricatorVerificationRecord>>(
      stream: FabricatorVerificationFeature.watchRecords(),
      builder: (context, snapshot) {
        final records = snapshot.data ?? const <FabricatorVerificationRecord>[];
        final total = records.length;
        final approved = records.where((item) => item.isApproved).length;
        final pending = records.where((item) => item.isPending).length;
        final detail =
            '$total fabricators  •  $approved approved  •  $pending pending KYC';
        final statusLabel = pending > 0
            ? '$pending awaiting KYC'
            : 'All approved';
        final statusColor = pending > 0 ? Colors.orange : AppColors.success;

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            leading: CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 18),
            ),
            title: Text(
              dept,
              style: AppText.body.copyWith(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(detail, style: AppText.label),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Stat card row layout ──────────────────────────────────────────────────────

class _StatRow extends StatelessWidget {
  const _StatRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ResponsiveStatsRow(children: children);
  }
}

class _LiveStatCard extends StatelessWidget {
  const _LiveStatCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.stream,
  });
  final String title;
  final IconData icon;
  final Color color;
  final Stream<dynamic> stream;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<dynamic>(
      stream: stream,
      builder: (context, snap) {
        final count = switch (snap.data) {
          QuerySnapshot<Map<String, dynamic>> snap => snap.docs.length,
          List<QueryDocumentSnapshot<Map<String, dynamic>>> docs => docs.length,
          _ => 0,
        };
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

List<QueryDocumentSnapshot<Map<String, dynamic>>> _docsFromQuerySnapshot(
  dynamic data,
) {
  final snap = data as QuerySnapshot;
  return snap.docs.cast<QueryDocumentSnapshot<Map<String, dynamic>>>();
}

List<QueryDocumentSnapshot<Map<String, dynamic>>> _docsFromAttendanceList(
  dynamic data,
) => data as List<QueryDocumentSnapshot<Map<String, dynamic>>>;

// ── Live department status card ───────────────────────────────────────────────

class _LiveDeptCard extends StatelessWidget {
  const _LiveDeptCard({
    required this.dept,
    required this.icon,
    required this.color,
    required this.stream,
    required this.toDocs,
    required this.buildDetail,
    required this.buildStatus,
    required this.buildStatusColor,
  });
  final String dept;
  final IconData icon;
  final Color color;
  final Stream<dynamic> stream;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> Function(dynamic)
  toDocs;
  final String Function(List<QueryDocumentSnapshot<Map<String, dynamic>>>)
  buildDetail;
  final String Function(List<QueryDocumentSnapshot<Map<String, dynamic>>>)
  buildStatus;
  final Color Function(List<QueryDocumentSnapshot<Map<String, dynamic>>>)
  buildStatusColor;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<dynamic>(
      stream: stream,
      builder: (context, snap) {
        final docs = snap.hasData
            ? toDocs(snap.data)
            : <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        final detail = buildDetail(docs);
        final statusLabel = buildStatus(docs);
        final statusColor = buildStatusColor(docs);

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            leading: CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 18),
            ),
            title: Text(
              dept,
              style: AppText.body.copyWith(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(detail, style: AppText.label),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Hover button ──────────────────────────────────────────────────────────────

class _HoverButton extends StatefulWidget {
  const _HoverButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  State<_HoverButton> createState() => _HoverButtonState();
}

class _HoverButtonState extends State<_HoverButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: _hovered ? AppColors.primaryHover : AppColors.primary,
            borderRadius: BorderRadius.circular(10),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, color: Colors.white, size: 15),
              const SizedBox(width: 7),
              Text(
                widget.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
