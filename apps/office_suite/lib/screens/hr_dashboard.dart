import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/widgets/animated_card.dart';
import 'package:office_suite/services/attendance_service.dart';
import 'package:office_suite/services/hr_payroll_service.dart';
import 'package:office_suite/services/leads_service.dart';
import 'package:office_suite/services/tasks_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/models/payroll_model.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/utils/payroll_attendance_backend.dart';
import 'package:office_suite/utils/pakistan_calendar.dart';
import 'package:office_suite/screens/employee_profile_screen.dart';
import 'package:office_suite/screens/create_user_screen.dart';

class HRDashboard extends StatelessWidget {
  const HRDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Human Resources (HR)',
      icon: Icons.badge,
      subtitle: 'Attendance and Payroll Management',
      role: 'HR',
      capabilities: const [
        'Create and manage employee accounts.',
        'Track profile-based attendance and on-duty logs.',
        'Generate monthly salaries and deductions.',
      ],
      homeBuilder: (context, role) => const _HRHomeView(),
    );
  }
}

class _HRHomeView extends StatefulWidget {
  const _HRHomeView();

  @override
  State<_HRHomeView> createState() => _HRHomeViewState();
}

class _HRHomeViewState extends State<_HRHomeView> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(adaptivePagePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppSectionHeader(
                  title: 'HR Dashboard',
                  subtitle: 'Overview cards and workforce insights',
                ),
              ),
              FilledButton.icon(
                onPressed: !RoleDashboardWithModules.canManageUsers(context)
                    ? null
                    : () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CreateUserScreen(),
                          ),
                        );
                      },
                icon: const Icon(Icons.person_add_outlined, size: 16),
                label: const Text('New Employee'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _HrInsightsGrid(),
        ],
      ),
    );
  }
}

class _HrInsightsGrid extends StatelessWidget {
  const _HrInsightsGrid();

  static final HrPayrollService _payrollService = HrPayrollService();

  @override
  Widget build(BuildContext context) {
    final columns = adaptiveColumns(
      context,
      compact: 1,
      medium: 2,
      expanded: 3,
    );
    final width = MediaQuery.of(context).size.width - 32 - ((columns - 1) * 12);
    final cardWidth = (width / columns).clamp(250.0, 420.0);

    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: _payrollService.streamOfficeStaffUsers(),
      builder: (context, userSnap) {
        final users = (userSnap.data ?? const []).where((d) {
          final data = d.data();
          return (data['isActive'] as bool?) ?? true;
        }).toList();
        final employeeCount = users.length;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(width: cardWidth, child: _CalendarAttendanceCard()),
            SizedBox(
              width: cardWidth,
              child: _PayrollAttendanceStack(totalEmployees: employeeCount),
            ),
            SizedBox(width: width, child: const _PayrollLedgerCard()),
          ],
        );
      },
    );
  }
}

class _PayrollLedgerCard extends StatelessWidget {
  const _PayrollLedgerCard();

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0');
    return _InsightCardShell(
      title: 'Payroll Ledger',
      trailing: FilledButton.tonalIcon(
        onPressed: () =>
            RoleDashboardWithModules.openModule(context, routeSalaryLogs),
        icon: const Icon(Icons.open_in_new, size: 16),
        label: const Text('Open'),
      ),
      child: StreamBuilder<QuerySnapshot>(
        stream: AttendanceService().getPayrollStream(),
        builder: (context, payrollSnap) {
          final payrolls = payrollSnap.hasData
              ? payrollSnap.data!.docs.map(PayrollModel.fromFirestore).toList()
              : <PayrollModel>[];
          payrolls.sort((a, b) => b.month.compareTo(a.month));

          if (payrolls.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No payroll records found yet.',
                textAlign: TextAlign.center,
                style: AppText.bodySmall,
              ),
            );
          }

          return StreamBuilder<
            List<QueryDocumentSnapshot<Map<String, dynamic>>>
          >(
            stream: UserManagementService().getOfficeStaffStream(),
            builder: (context, userSnap) {
              final nameByUid = <String, String>{};
              for (final d in userSnap.data ?? const []) {
                final data = d.data() as Map<String, dynamic>;
                final fullName = (data['fullName'] as String?)?.trim() ?? '';
                final name = (data['name'] as String?)?.trim() ?? '';
                final resolved = fullName.isNotEmpty
                    ? fullName
                    : (name.isNotEmpty ? name : '');
                if (resolved.isEmpty) continue;
                final idFromDoc = d.id.trim();
                final idFromField = (data['uid'] as String?)?.trim() ?? '';
                if (idFromDoc.isNotEmpty) nameByUid[idFromDoc] = resolved;
                if (idFromField.isNotEmpty) nameByUid[idFromField] = resolved;
              }

              return Column(
                children: payrolls
                    .take(8)
                    .map(
                      (p) => _PayrollLedgerRow(
                        payroll: p,
                        fmt: fmt,
                        employeeName: nameByUid[p.userId],
                      ),
                    )
                    .toList(),
              );
            },
          );
        },
      ),
    );
  }
}

class _PayrollLedgerRow extends StatelessWidget {
  const _PayrollLedgerRow({
    required this.payroll,
    required this.fmt,
    this.employeeName,
  });

  final PayrollModel payroll;
  final NumberFormat fmt;
  final String? employeeName;

  @override
  Widget build(BuildContext context) {
    final name = (employeeName?.trim().isNotEmpty ?? false)
        ? employeeName!.trim()
        : (payroll.userId.isNotEmpty ? payroll.userId : 'Employee');
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.person_outline,
              color: AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(payroll.month, style: AppText.bodySmall),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'PKR ${fmt.format(payroll.netSalary)}',
                style: AppText.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: payroll.netSalary >= 0
                      ? AppColors.success
                      : AppColors.error,
                ),
              ),
              Text(
                '-PKR ${fmt.format(payroll.deductions)}',
                style: AppText.bodySmall.copyWith(color: AppColors.error),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PayrollAttendanceStack extends StatelessWidget {
  const _PayrollAttendanceStack({required this.totalEmployees});
  final int totalEmployees;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PayrollOverviewCard(),
        const SizedBox(height: 12),
        _AttendanceReportCard(totalEmployees: totalEmployees),
      ],
    );
  }
}

class _InsightCardShell extends StatelessWidget {
  const _InsightCardShell({
    required this.title,
    required this.child,
    this.trailing,
  });
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _CalendarAttendanceCard extends StatefulWidget {
  @override
  State<_CalendarAttendanceCard> createState() =>
      _CalendarAttendanceCardState();
}

class _CalendarAttendanceCardState extends State<_CalendarAttendanceCard> {
  final HrPayrollService _payrollService = HrPayrollService();
  final _searchCtrl = TextEditingController();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String _search = '';
  String? _selectedUserId;
  String _selectedUserName = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _search = _searchCtrl.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _statusKey(String raw) {
    final s = raw.toLowerCase();
    if (s == AttendanceStatus.present.toLowerCase() ||
        s == AttendanceStatus.onDuty.toLowerCase()) {
      return 'present';
    }
    if (s == AttendanceStatus.absent.toLowerCase()) return 'absent';
    if (s == AttendanceStatus.leave.toLowerCase()) return 'leave';
    return 'none';
  }

  Color _statusBg(String status) {
    switch (status) {
      case 'present':
        return const Color(0xFF2E7D32).withValues(alpha: 0.20);
      case 'absent':
        return const Color(0xFFC62828).withValues(alpha: 0.20);
      case 'leave':
        return const Color(0xFF1565C0).withValues(alpha: 0.22);
      default:
        return AppColors.background;
    }
  }

  Color _statusFg(String status) {
    switch (status) {
      case 'present':
        return const Color(0xFF2E7D32);
      case 'absent':
        return const Color(0xFFC62828);
      case 'leave':
        return const Color(0xFF1565C0);
      default:
        return AppColors.textHint;
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthStart = DateTime(_month.year, _month.month, 1);
    final monthEnd = DateTime(_month.year, _month.month + 1, 0, 23, 59, 59);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final firstWeekday = DateTime(
      _month.year,
      _month.month,
      1,
    ).weekday; // 1 = Monday

    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: _payrollService.streamOfficeStaffUsers(),
      builder: (context, usersSnap) {
        final users =
            (usersSnap.data ?? const [])
                .where((d) {
                  final m = d.data();
                  return (m['isActive'] as bool?) ?? true;
                })
                .map((d) {
                  final m = d.data();
                  final name = (m['name'] ?? m['fullName'] ?? '')
                      .toString()
                      .trim();
                  return {'id': d.id, 'name': name};
                })
                .where((u) => (u['name'] as String).isNotEmpty)
                .toList()
              ..sort(
                (a, b) => (a['name'] as String).toLowerCase().compareTo(
                  (b['name'] as String).toLowerCase(),
                ),
              );

        if (_selectedUserId != null &&
            !users.any((u) => u['id'] == _selectedUserId)) {
          _selectedUserId = null;
          _selectedUserName = '';
        }

        final matches = _search.isEmpty
            ? const <Map<String, dynamic>>[]
            : users
                  .where(
                    (u) =>
                        (u['name'] as String).toLowerCase().contains(_search),
                  )
                  .take(8)
                  .toList();

        final stream = _payrollService.streamAttendanceRecordsForRange(
          start: monthStart,
          end: monthEnd,
          userId: (_selectedUserId == null || _selectedUserId!.isEmpty)
              ? null
              : _selectedUserId,
        );

        return _InsightCardShell(
          title: 'Attendance',
          trailing: Text(
            _selectedUserName.isEmpty ? 'All employees' : _selectedUserName,
            style: AppText.label,
          ),
          child:
              StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
                stream: stream,
                builder: (context, attSnap) {
                  final byDayStatus = <int, String>{};
                  for (final d
                      in attSnap.data ??
                          const <
                            QueryDocumentSnapshot<Map<String, dynamic>>
                          >[]) {
                    final m = d.data();
                    final dt = payrollAttendanceRecordDate(m);
                    if (dt == null) continue;
                    if (dt.month != _month.month || dt.year != _month.year) {
                      continue;
                    }
                    byDayStatus[dt.day] = _statusKey(
                      (m['status'] ?? '').toString(),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _searchCtrl,
                        decoration: InputDecoration(
                          hintText: 'Search employee by name',
                          prefixIcon: const Icon(Icons.search, size: 18),
                          suffixIcon: _selectedUserId == null
                              ? null
                              : IconButton(
                                  tooltip: 'Clear employee filter',
                                  onPressed: () {
                                    setState(() {
                                      _selectedUserId = null;
                                      _selectedUserName = '';
                                      _searchCtrl.clear();
                                    });
                                  },
                                  icon: const Icon(Icons.close, size: 16),
                                ),
                        ),
                      ),
                      if (matches.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: matches.map((u) {
                            final name = u['name'] as String;
                            return ActionChip(
                              label: Text(name),
                              onPressed: () {
                                setState(() {
                                  _selectedUserId = u['id'] as String;
                                  _selectedUserName = name;
                                  _searchCtrl.text = name;
                                  _searchCtrl.selection =
                                      TextSelection.fromPosition(
                                        TextPosition(
                                          offset: _searchCtrl.text.length,
                                        ),
                                      );
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Previous month',
                            onPressed: () => setState(
                              () => _month = DateTime(
                                _month.year,
                                _month.month - 1,
                                1,
                              ),
                            ),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Expanded(
                            child: Text(
                              DateFormat('MMM yyyy').format(_month),
                              textAlign: TextAlign.center,
                              style: AppText.body.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next month',
                            onPressed: () => setState(
                              () => _month = DateTime(
                                _month.year,
                                _month.month + 1,
                                1,
                              ),
                            ),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children:
                            ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                                .map(
                                  (d) => Expanded(
                                    child: Center(
                                      child: Text(
                                        d,
                                        style: AppText.label.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                      ),
                      const SizedBox(height: 6),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: (firstWeekday - 1) + daysInMonth,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              crossAxisSpacing: 4,
                              mainAxisSpacing: 4,
                              childAspectRatio: 1.1,
                            ),
                        itemBuilder: (_, i) {
                          if (i < firstWeekday - 1) {
                            return const SizedBox.shrink();
                          }
                          final day = i - (firstWeekday - 1) + 1;
                          final date = DateTime(_month.year, _month.month, day);
                          final isOffDay = PakistanCalendar.isOfficialOffDay(
                            date,
                          );
                          final status = byDayStatus[day] ?? 'none';
                          final bg = isOffDay
                              ? const Color(0xFF9E9E9E).withValues(alpha: 0.25)
                              : _statusBg(status);
                          final fg = isOffDay
                              ? const Color(0xFF616161)
                              : _statusFg(status);
                          return Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              '$day',
                              style: AppText.label.copyWith(color: fg),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: const [
                          _AttendanceLegendDot(
                            label: 'Off Day',
                            color: Color(0xFF9E9E9E),
                          ),
                          _AttendanceLegendDot(
                            label: 'Present',
                            color: Color(0xFF2E7D32),
                          ),
                          _AttendanceLegendDot(
                            label: 'Absent',
                            color: Color(0xFFC62828),
                          ),
                          _AttendanceLegendDot(
                            label: 'Leave',
                            color: Color(0xFF1565C0),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
        );
      },
    );
  }
}

class _AttendanceLegendDot extends StatelessWidget {
  const _AttendanceLegendDot({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppText.label),
      ],
    );
  }
}

class _PayrollOverviewCard extends StatelessWidget {
  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _monthShort(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length < 2) return monthKey;
    final m = int.tryParse(parts[1]);
    if (m == null || m < 1 || m > 12) return monthKey;
    return _shortMonths[m - 1];
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: AttendanceService().getPayrollStream(),
      builder: (context, snap) {
        final payrolls = (snap.data?.docs ?? [])
            .map(PayrollModel.fromFirestore)
            .toList();
        final monthMap = <String, double>{};
        for (final p in payrolls) {
          monthMap[p.month] = (monthMap[p.month] ?? 0) + p.netSalary;
        }
        final months = monthMap.keys.toList()..sort();
        final recent = months.length > 6
            ? months.sublist(months.length - 6)
            : months;
        final values = recent.map((m) => monthMap[m] ?? 0).toList();
        final maxVal = values.isEmpty
            ? 1.0
            : values.reduce((a, b) => a > b ? a : b);
        return _InsightCardShell(
          title: 'Payroll Overview',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('Last 6 months', style: AppText.label),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 90,
                child: values.isEmpty
                    ? Center(
                        child: Text('No payroll history', style: AppText.label),
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: values.map((v) {
                          final h = (v / maxVal * 70).clamp(8, 70).toDouble();
                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Container(
                                  width: 14,
                                  height: h,
                                  decoration: BoxDecoration(
                                    color: AppColors.chartBlue,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
              const SizedBox(height: 8),
              Row(
                children: recent
                    .map(
                      (m) => Expanded(
                        child: Text(
                          _monthShort(m),
                          textAlign: TextAlign.center,
                          style: AppText.label,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AttendanceReportCard extends StatelessWidget {
  const _AttendanceReportCard({required this.totalEmployees});
  final int totalEmployees;
  static final HrPayrollService _payrollService = HrPayrollService();

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = DateTime(today.year, today.month, today.day, 23, 59, 59);
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: _payrollService.streamAttendanceRecordsForRange(
        start: start,
        end: end,
      ),
      builder: (context, snap) {
        final rows = (snap.data ?? const []).map((d) => d.data()).toList();
        final present = rows.where((m) {
          final s = (m['status'] ?? '').toString().toLowerCase();
          return s == 'present' || s == 'onduty';
        }).length;
        final leave = rows
            .where(
              (m) => (m['status'] ?? '').toString().toLowerCase() == 'leave',
            )
            .length;
        final absent = (totalEmployees - present - leave).clamp(
          0,
          totalEmployees,
        );
        final attendancePct = totalEmployees == 0
            ? 0.0
            : (present / totalEmployees) * 100;
        return _InsightCardShell(
          title: 'Attendance Report',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('Today', style: AppText.label),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${attendancePct.toStringAsFixed(0)}%',
                style: AppText.h2.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _MiniPill(
                    label: 'Present $present',
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 6),
                  _MiniPill(label: 'Leave $leave', color: Colors.amber),
                  const SizedBox(width: 6),
                  _MiniPill(label: 'Absent $absent', color: AppColors.error),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ignore: unused_element
class _PerformanceByCategoryCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: TasksService().getTasksStream(),
      builder: (context, snap) {
        final tasks = snap.data?.docs ?? [];
        final byTypeTotal = <String, int>{};
        final byTypeDone = <String, int>{};
        for (final d in tasks) {
          final m = d.data() as Map<String, dynamic>;
          final type = (m['taskType'] ?? 'General').toString();
          final status = (m['status'] ?? '').toString().toLowerCase();
          byTypeTotal[type] = (byTypeTotal[type] ?? 0) + 1;
          if (status == 'completed') {
            byTypeDone[type] = (byTypeDone[type] ?? 0) + 1;
          }
        }
        final entries = byTypeTotal.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        return _InsightCardShell(
          title: 'Performance by Category',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('This Month', style: AppText.label),
          ),
          child: entries.isEmpty
              ? Center(child: Text('No task data', style: AppText.label))
              : Column(
                  children: entries.take(4).map((e) {
                    final done = byTypeDone[e.key] ?? 0;
                    final pct = e.value == 0 ? 0.0 : done / e.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(e.key, style: AppText.bodySmall),
                          ),
                          SizedBox(
                            width: 100,
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(8),
                              backgroundColor: AppColors.border,
                              valueColor: const AlwaysStoppedAnimation(
                                AppColors.chartTeal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 36,
                            child: Text(
                              '${(pct * 100).toStringAsFixed(0)}%',
                              style: AppText.label,
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        );
      },
    );
  }
}

// ignore: unused_element
class _PerformanceOverviewCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: LeadsService().getLeadsStream(),
      builder: (context, leadSnap) {
        final leads = leadSnap.data?.docs ?? [];
        final total = leads.length;
        final order = leads.where((d) {
          final s =
              (d.data() as Map<String, dynamic>)['status']
                  ?.toString()
                  .toLowerCase() ??
              '';
          return s.contains('order');
        }).length;
        final junk = leads.where((d) {
          final s =
              (d.data() as Map<String, dynamic>)['status']
                  ?.toString()
                  .toLowerCase() ??
              '';
          return s.contains('junk');
        }).length;
        final score = total == 0
            ? 0.0
            : ((order - junk) / total * 100).clamp(0, 100).toDouble();
        return _InsightCardShell(
          title: 'Performance Overview',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('Last Year', style: AppText.label),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${score.toStringAsFixed(1)}%',
                style: AppText.h2.copyWith(fontWeight: FontWeight.w800),
              ),
              Text('Lead quality index', style: AppText.bodySmall),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: (score / 100).clamp(0.0, 1.0),
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: AppColors.border,
                valueColor: const AlwaysStoppedAnimation(AppColors.success),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ignore: unused_element
class _EmploymentStatusCard extends StatelessWidget {
  const _EmploymentStatusCard({required this.users});
  final List<QueryDocumentSnapshot> users;

  @override
  Widget build(BuildContext context) {
    final active = users.length;
    final field = users.where((u) {
      final role = ((u.data() as Map<String, dynamic>)['role'] ?? '')
          .toString()
          .toLowerCase();
      return role == 'fse';
    }).length;
    final office = (active - field).clamp(0, active);
    final officePct = active == 0 ? 0.0 : office / active;
    final fieldPct = active == 0 ? 0.0 : field / active;
    return _InsightCardShell(
      title: 'Employment Status',
      trailing: const Icon(
        Icons.more_horiz,
        color: AppColors.textHint,
        size: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$active',
            style: AppText.h2.copyWith(fontWeight: FontWeight.w800),
          ),
          Text('Active employees', style: AppText.bodySmall),
          const SizedBox(height: 10),
          Text('Office Team', style: AppText.label),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: officePct,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation(AppColors.chartTeal),
          ),
          const SizedBox(height: 8),
          Text('Field Team (FSE)', style: AppText.label),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: fieldPct,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation(AppColors.chartBlue),
          ),
        ],
      ),
    );
  }
}

// ignore: unused_element
class _TeamPerformanceCard extends StatelessWidget {
  const _TeamPerformanceCard({required this.users});
  final List<QueryDocumentSnapshot> users;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: TasksService().getTasksStream(),
      builder: (context, snap) {
        final tasks = snap.data?.docs ?? [];
        final roleByEmpId = <String, String>{};
        for (final u in users) {
          final m = u.data() as Map<String, dynamic>;
          final empId = (m['employeeId'] ?? '').toString();
          final role = (m['role'] ?? '').toString();
          if (empId.isNotEmpty) roleByEmpId[empId] = role;
        }
        final totals = <String, int>{};
        final done = <String, int>{};
        for (final t in tasks) {
          final m = t.data() as Map<String, dynamic>;
          final assignedTo = (m['assignedTo'] ?? '').toString();
          final role = roleByEmpId[assignedTo] ?? 'Other';
          totals[role] = (totals[role] ?? 0) + 1;
          final status = (m['status'] ?? '').toString().toLowerCase();
          if (status == 'completed') {
            done[role] = (done[role] ?? 0) + 1;
          }
        }
        final entries = totals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        return _InsightCardShell(
          title: 'Team Performance',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('Last Year', style: AppText.label),
          ),
          child: entries.isEmpty
              ? Center(
                  child: Text('No team performance data', style: AppText.label),
                )
              : Column(
                  children: entries.take(5).map((e) {
                    final pct = e.value == 0
                        ? 0.0
                        : (done[e.key] ?? 0) / e.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 90,
                            child: Text(
                              e.key,
                              style: AppText.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(8),
                              backgroundColor: AppColors.border,
                              valueColor: const AlwaysStoppedAnimation(
                                AppColors.success,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${(pct * 100).toStringAsFixed(0)}%',
                            style: AppText.label,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        );
      },
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: AppText.label.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ───────────────────────── ATTENDANCE TAB ─────────────────────────
class _AttendanceTab extends StatefulWidget {
  const _AttendanceTab({required this.service});
  final AttendanceService service;

  @override
  State<_AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<_AttendanceTab> {
  DateTime _month = DateTime.now();
  String _statusFilter = 'All';
  final TextEditingController _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(
      () => setState(() => _search = _searchCtrl.text.toLowerCase().trim()),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static const _statusFilters = ['All', ...AttendanceStatus.all];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Today's live overview header ──
        _TodayOverviewBanner(service: widget.service),

        // ── Status filter chips ──
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _statusFilters.map((s) {
                final selected = s == _statusFilter;
                final color = s == 'All' ? AppColors.primary : _attColor(s);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _statusFilter = s),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? color.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? color : AppColors.border,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        s,
                        style: AppText.bodySmall.copyWith(
                          color: selected ? color : AppColors.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const Divider(height: 1),

        // ── Search bar ──
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Search employee by name or Employee ID…',
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: _search.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _search = '');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
            ),
          ),
        ),
        const Divider(height: 1),

        // ── Month selector ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Text(DateFormat('MMMM yyyy').format(_month), style: AppText.h3),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 20),
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month - 1),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 20),
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month + 1),
                ),
              ),
            ],
          ),
        ),

        // ── Employee list ──
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: widget.service.streamEmployees(),
            builder: (context, empSnap) {
              if (empSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              var employees = empSnap.data?.docs ?? [];

              // Apply search filter
              if (_search.isNotEmpty) {
                employees = employees.where((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  final n = (d['name'] as String? ?? '').toLowerCase();
                  final e = (d['employeeId'] as String? ?? '').toLowerCase();
                  return n.contains(_search) || e.contains(_search);
                }).toList();
              }

              if (employees.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, size: 56, color: Colors.grey[300]),
                      const SizedBox(height: 12),
                      Text(
                        _search.isNotEmpty
                            ? 'No employees match "$_search"'
                            : 'No employees found.',
                        style: AppText.h3.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: employees.length,
                itemBuilder: (context, i) {
                  final emp = employees[i].data() as Map<String, dynamic>;
                  final uid = employees[i].id;
                  final name =
                      ((emp['fullName'] as String?)?.trim().isNotEmpty ?? false)
                      ? (emp['fullName'] as String).trim()
                      : ((emp['name'] as String?)?.trim().isNotEmpty ?? false)
                      ? (emp['name'] as String).trim()
                      : uid;
                  final role = emp['role'] as String? ?? '';
                  final empId = emp['employeeId'] as String? ?? uid;
                  final baseSalary = (emp['baseSalary'] as num?)?.toDouble();
                  return _EmployeeAttendanceCard(
                    uid: uid,
                    name: name,
                    role: role,
                    employeeId: empId,
                    baseSalary: baseSalary,
                    month: _month,
                    service: widget.service,
                    statusFilter: _statusFilter == 'All' ? null : _statusFilter,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Today's live overview banner ──────────────────────────────────────────────

class _TodayOverviewBanner extends StatelessWidget {
  const _TodayOverviewBanner({required this.service});
  final AttendanceService service;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: service.streamAllToday(),
      builder: (context, snap) {
        final records = (snap.data ?? [])
            .map(AttendanceModel.fromFirestore)
            .toList();

        final onDuty = records
            .where((r) => r.status == AttendanceStatus.onDuty)
            .length;
        final present = records
            .where((r) => r.status == AttendanceStatus.present)
            .length;
        final leave = records
            .where((r) => r.status == AttendanceStatus.leave)
            .length;

        return Container(
          color: AppColors.primary,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Row(
            children: [
              _BannerStat(
                label: 'On Duty',
                value: '$onDuty',
                color: const Color(0xFF64B5F6),
              ),
              _BannerStat(
                label: 'Present',
                value: '$present',
                color: const Color(0xFF81C784),
              ),
              _BannerStat(
                label: 'On Leave',
                value: '$leave',
                color: const Color(0xFFFFD54F),
              ),
              _BannerStat(
                label: 'Logged Today',
                value: '${records.length}',
                color: Colors.white,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BannerStat extends StatelessWidget {
  const _BannerStat({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white60, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ── Employee attendance card (expandable) ─────────────────────────────────────

class _EmployeeAttendanceCard extends StatelessWidget {
  const _EmployeeAttendanceCard({
    required this.uid,
    required this.name,
    required this.role,
    required this.employeeId,
    required this.month,
    required this.service,
    this.statusFilter,
    this.baseSalary,
  });
  final String uid, name, role, employeeId;
  final DateTime month;
  final AttendanceService service;
  final String? statusFilter;
  final double? baseSalary;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: service.streamMonth(uid, month),
      builder: (context, snap) {
        final allRecords = (snap.data ?? [])
            .map(AttendanceModel.fromFirestore)
            .toList();

        final onDutyCount = allRecords
            .where((r) => r.status == AttendanceStatus.onDuty)
            .length;
        final presentCount = allRecords
            .where((r) => r.status == AttendanceStatus.present)
            .length;
        final absentCount = allRecords
            .where((r) => r.status == AttendanceStatus.absent)
            .length;
        final leaveCount = allRecords
            .where((r) => r.status == AttendanceStatus.leave)
            .length;

        final filtered = statusFilter == null
            ? allRecords
            : allRecords.where((r) => r.status == statusFilter).toList();

        // When filter is active and no records match, hide the card
        if (statusFilter != null && filtered.isEmpty) {
          return const SizedBox.shrink();
        }

        void goToProfile() => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EmployeeProfileScreen(
              userId: uid,
              name: name,
              role: role,
              employeeId: employeeId,
              overrideBaseSalary: baseSalary,
              canEdit: RoleDashboardWithModules.canManageUsers(context),
              canEditJoinDate: RoleDashboardWithModules.canManageUsers(context),
            ),
          ),
        );

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ExpansionTile(
            leading: GestureDetector(
              onTap: goToProfile,
              child: CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: Text(
                  name.substring(0, 1).toUpperCase(),
                  style: AppText.body.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            title: GestureDetector(
              onTap: goToProfile,
              child: Text(name, style: AppText.h3),
            ),
            subtitle: GestureDetector(
              onTap: goToProfile,
              child: Text('$role  •  $employeeId', style: AppText.label),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _AttBadge(
                  label: '${onDutyCount + presentCount} P',
                  color: AppColors.success,
                ),
                const SizedBox(width: 4),
                _AttBadge(label: '$absentCount A', color: AppColors.error),
                const SizedBox(width: 4),
                _AttBadge(label: '$leaveCount L', color: Colors.amber),
                const SizedBox(width: 4),
                Tooltip(
                  message: 'View Profile',
                  child: IconButton(
                    icon: const Icon(
                      Icons.account_circle_outlined,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    onPressed: goToProfile,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.expand_more, size: 18),
              ],
            ),
            children: [
              // HR action buttons
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    _HRActionButton(
                      label: 'Mark Leave',
                      icon: Icons.beach_access_outlined,
                      color: Colors.amber,
                      onTap: () =>
                          _pickDateAndMark(context, uid, isLeave: true),
                    ),
                    const SizedBox(width: 10),
                    _HRActionButton(
                      label: 'Mark Absent',
                      icon: Icons.event_busy_outlined,
                      color: AppColors.error,
                      onTap: () =>
                          _pickDateAndMark(context, uid, isLeave: false),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Records list
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No records this month.',
                    style: TextStyle(color: AppColors.textHint),
                  ),
                )
              else
                ...filtered.map((r) => _RecordTile(record: r)),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickDateAndMark(
    BuildContext context,
    String userId, {
    required bool isLeave,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(DateTime.now().year, 1),
      lastDate: DateTime.now(),
    );
    if (picked == null || !context.mounted) return;
    if (isLeave) {
      await service.markLeave(userId, picked);
    } else {
      await service.markAbsent(userId, picked);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${isLeave ? "Leave" : "Absent"} marked for ${picked.day}/${picked.month}/${picked.year}',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record});
  final AttendanceModel record;

  @override
  Widget build(BuildContext context) {
    final color = _attColor(record.status);
    final timeStr = record.checkOut != null
        ? '${_fmt(record.checkIn)} – ${_fmt(record.checkOut!)}  (${record.formattedWorkDuration})'
        : '${_fmt(record.checkIn)} – —';

    return ListTile(
      dense: true,
      leading: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(_statusIcon(record.status), size: 15, color: color),
      ),
      title: Text(
        DateFormat('EEE, d MMM yyyy').format(record.date),
        style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle:
          record.status == AttendanceStatus.absent ||
              record.status == AttendanceStatus.leave
          ? null
          : Text(timeStr, style: AppText.label),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          record.status,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  String _fmt(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  IconData _statusIcon(String s) {
    switch (s) {
      case AttendanceStatus.onDuty:
        return Icons.work_outline;
      case AttendanceStatus.present:
        return Icons.check_circle_outline;
      case AttendanceStatus.absent:
        return Icons.cancel_outlined;
      case AttendanceStatus.leave:
        return Icons.beach_access_outlined;
      default:
        return Icons.help_outline;
    }
  }
}

class _HRActionButton extends StatelessWidget {
  const _HRActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppText.bodySmall.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttBadge extends StatelessWidget {
  const _AttBadge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

Color _attColor(String s) {
  switch (s) {
    case AttendanceStatus.onDuty:
      return AppColors.info;
    case AttendanceStatus.present:
      return AppColors.success;
    case AttendanceStatus.absent:
      return AppColors.error;
    case AttendanceStatus.leave:
      return Colors.amber;
    default:
      return AppColors.textHint;
  }
}

// ───────────────────────── SALARY TAB ─────────────────────────
class _SalaryTab extends StatefulWidget {
  const _SalaryTab({required this.service});
  final AttendanceService service;

  @override
  State<_SalaryTab> createState() => _SalaryTabState();
}

class _SalaryTabState extends State<_SalaryTab> {
  // Calculator form
  final _baseCtrl = TextEditingController(text: '60000');
  final _absentCtrl = TextEditingController(text: '2');
  final _deductCtrl = TextEditingController(text: '2000');
  final _bonusCtrl = TextEditingController(text: '5000');
  double? _result;

  void _calculate() {
    final base = double.tryParse(_baseCtrl.text) ?? 0;
    final absent = double.tryParse(_absentCtrl.text) ?? 0;
    final deduct = double.tryParse(_deductCtrl.text) ?? 0;
    final bonus = double.tryParse(_bonusCtrl.text) ?? 0;
    setState(() => _result = base - (absent * deduct) + bonus);
  }

  Future<void> _savePayroll() async {
    if (_result == null) return;
    final now = DateTime.now();
    await widget.service.createPayroll(
      PayrollModel(
        id: '',
        userId: 'manual_calc',
        month: DateFormat('yyyy-MM').format(now),
        baseSalary: double.tryParse(_baseCtrl.text) ?? 0,
        deductions:
            (double.tryParse(_absentCtrl.text) ?? 0) *
            (double.tryParse(_deductCtrl.text) ?? 0),
        netSalary: _result!,
        createdAt: now,
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Payroll record saved')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Payroll history ──
          const Text(
            'Payroll Records',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot>(
            stream: widget.service.getPayrollStream(),
            builder: (context, snap) {
              final payrolls = snap.hasData
                  ? snap.data!.docs
                        .map((d) => PayrollModel.fromFirestore(d))
                        .toList()
                  : <PayrollModel>[];

              if (payrolls.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: Text('No payroll records yet.')),
                  ),
                );
              }

              return Column(
                children: payrolls
                    .map(
                      (p) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFF3C2A11),
                            child: Icon(
                              Icons.payments,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            p.userId,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(
                            'Month: ${p.month}  •  Deductions: PKR ${fmt.format(p.deductions)}',
                          ),
                          trailing: Text(
                            'PKR ${fmt.format(p.netSalary)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF3C2A11),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),

          const SizedBox(height: 24),

          // ── Salary Calculator ──
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.calculate, color: Color(0xFF3C2A11)),
                      SizedBox(width: 8),
                      Text(
                        'Salary Calculator',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Net = Base Salary − (Absent Days × Deduction/day) + KPI Bonus',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  const Divider(height: 24),
                  _CalcField(
                    ctrl: _baseCtrl,
                    label: 'Base Salary (PKR)',
                    icon: Icons.account_balance_wallet,
                  ),
                  const SizedBox(height: 10),
                  _CalcField(
                    ctrl: _absentCtrl,
                    label: 'Absent Days',
                    icon: Icons.event_busy,
                  ),
                  const SizedBox(height: 10),
                  _CalcField(
                    ctrl: _deductCtrl,
                    label: 'Deduction per Absent Day (PKR)',
                    icon: Icons.remove_circle_outline,
                  ),
                  const SizedBox(height: 10),
                  _CalcField(
                    ctrl: _bonusCtrl,
                    label: 'KPI Bonus (PKR)',
                    icon: Icons.star,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _calculate,
                    icon: const Icon(Icons.calculate),
                    label: const Text('Calculate'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF3C2A11),
                    ),
                  ),
                  if (_result != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3C2A11).withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFF3C2A11).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Net Salary',
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'PKR ${fmt.format(_result!)}',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF3C2A11),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _savePayroll,
                      icon: const Icon(Icons.save, color: Color(0xFF3C2A11)),
                      label: const Text(
                        'Save to Payroll',
                        style: TextStyle(color: Color(0xFF3C2A11)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalcField extends StatelessWidget {
  const _CalcField({
    required this.ctrl,
    required this.label,
    required this.icon,
  });
  final TextEditingController ctrl;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        prefixIcon: Icon(icon),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
    );
  }
}
