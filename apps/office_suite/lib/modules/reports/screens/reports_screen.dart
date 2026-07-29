import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/modules/reports/models/employee_progress_report.dart';
import 'package:office_suite/modules/reports/services/employee_progress_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  final _service = EmployeeProgressService();
  final _searchController = TextEditingController();
  late final AnimationController _animation;
  late DateTime _month;
  late Stream<EmployeeProgressSnapshot> _stream;
  String _query = '';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
    _load();
  }

  void _load() {
    _stream = _service.watchMonth(_month);
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _load();
      _animation.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _animation.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F6F3),
      body: StreamBuilder<EmployeeProgressSnapshot>(
        stream: _stream,
        builder: (context, snapshot) {
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF24815F)),
            );
          }
          if (snapshot.hasError) {
            return _ReportError(onRetry: () => setState(_load));
          }
          final report = snapshot.data!;
          final employees = report.employees.where((employee) {
            final value =
                '${employee.name} ${employee.employeeId} ${employee.role}'
                    .toLowerCase();
            return value.contains(_query);
          }).toList();
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: _animation,
              curve: Curves.easeOutCubic,
            ),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
                  sliver: SliverToBoxAdapter(child: _hero()),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverToBoxAdapter(child: _summary(report)),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                  sliver: SliverToBoxAdapter(child: _charts(report)),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 12),
                  sliver: SliverToBoxAdapter(child: _employeeToolbar()),
                ),
                if (employees.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text('No employees match this search.'),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                    sliver: SliverList.separated(
                      itemCount: employees.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _EmployeeReportCard(
                        employee: employees[index],
                        index: index,
                        animation: _animation,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D493B), Color(0xFF2E8968)],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33206C52),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: .2)),
            ),
            child: const Icon(
              Icons.analytics_outlined,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Employee Progress Reports',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Attendance, punctuality, leave and payroll deductions in one view',
                  style: TextStyle(color: Color(0xFFD9EFE7), fontSize: 13),
                ),
              ],
            ),
          ),
          _MonthPicker(month: _month, onChange: _changeMonth),
        ],
      ),
    );
  }

  Widget _summary(EmployeeProgressSnapshot report) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth > 850
            ? (constraints.maxWidth - 36) / 4
            : (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _MetricCard(
              width: width,
              icon: Icons.groups_2_outlined,
              label: 'Employees',
              value: '${report.employees.length}',
              accent: const Color(0xFF287C60),
              note: 'Included this month',
            ),
            _MetricCard(
              width: width,
              icon: Icons.trending_up_rounded,
              label: 'Attendance rate',
              value: '${(report.attendanceRate * 100).round()}%',
              accent: const Color(0xFF0D9F62),
              note: '${report.present} present records',
            ),
            _MetricCard(
              width: width,
              icon: Icons.event_busy_outlined,
              label: 'Attendance alerts',
              value: '${report.absent + report.leave + report.late}',
              accent: const Color(0xFFE49A42),
              note: '${report.absent} absent • ${report.late} late',
            ),
            _MetricCard(
              width: width,
              icon: Icons.account_balance_wallet_outlined,
              label: 'Total fines',
              value: _money(report.totalFine),
              accent: const Color(0xFFD95C5C),
              note: 'Payroll deductions',
            ),
          ],
        );
      },
    );
  }

  Widget _charts(EmployeeProgressSnapshot report) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 820;
        final attendance = _ChartCard(
          title: 'Attendance distribution',
          subtitle: 'Recorded employee days',
          child: _AttendanceBars(report: report, animation: _animation),
        );
        final fines = _ChartCard(
          title: 'Fine exposure',
          subtitle: 'Employees with the highest deductions',
          child: _FineBars(
            employees: [...report.employees]
              ..sort((a, b) => b.totalFine.compareTo(a.totalFine)),
            animation: _animation,
          ),
        );
        return compact
            ? Column(children: [attendance, const SizedBox(height: 12), fines])
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: attendance),
                  const SizedBox(width: 12),
                  Expanded(child: fines),
                ],
              );
      },
    );
  }

  Widget _employeeToolbar() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Employee performance',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 3),
              Text(
                'Open any row to review the fine amount and its reason',
                style: TextStyle(color: Color(0xFF667C74), fontSize: 12),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 310,
          child: TextField(
            controller: _searchController,
            onChanged: (value) =>
                setState(() => _query = value.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search employee or department',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD6E4DE)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD6E4DE)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthPicker extends StatelessWidget {
  const _MonthPicker({required this.month, required this.onChange});
  final DateTime month;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => onChange(-1),
            icon: const Icon(Icons.chevron_left_rounded),
            color: const Color(0xFF287C60),
          ),
          Column(
            children: [
              const Text(
                'REPORTING MONTH',
                style: TextStyle(
                  fontSize: 8,
                  letterSpacing: 1,
                  color: Color(0xFF71867E),
                ),
              ),
              Text(
                DateFormat('MMMM yyyy').format(month),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E624D),
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: () => onChange(1),
            icon: const Icon(Icons.chevron_right_rounded),
            color: const Color(0xFF287C60),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.note,
  });
  final double width;
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final String note;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: width,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFDDE9E4)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Color(0xFF657970))),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
                Text(
                  note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF8A9A94),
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

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 235,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDDE9E4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11, color: Color(0xFF7B8F87)),
          ),
          const SizedBox(height: 14),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _AttendanceBars extends StatelessWidget {
  const _AttendanceBars({required this.report, required this.animation});
  final EmployeeProgressSnapshot report;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final values = [
      ('Present', report.present, const Color(0xFF199B62)),
      ('Absent', report.absent, const Color(0xFFE85C5C)),
      ('Late', report.late, const Color(0xFFF0A34A)),
      ('Leave', report.leave, const Color(0xFF5A82D6)),
    ];
    final maximum = math.max(1, values.map((e) => e.$2).reduce(math.max));
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: values
            .map(
              (item) => Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${item.$2}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: item.$3,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      height:
                          90 *
                              (item.$2 / maximum) *
                              Curves.easeOutCubic.transform(animation.value) +
                          4,
                      width: 34,
                      decoration: BoxDecoration(
                        color: item.$3,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      item.$1,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF667C74),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _FineBars extends StatelessWidget {
  const _FineBars({required this.employees, required this.animation});
  final List<EmployeeProgressReport> employees;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final items = employees.where((e) => e.totalFine > 0).take(4).toList();
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'No fines recorded this month',
          style: TextStyle(color: Color(0xFF74877F)),
        ),
      );
    }
    final maximum = items.first.totalFine;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: items.map((employee) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 95,
                  child: Text(
                    employee.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 9,
                        width:
                            constraints.maxWidth *
                            (employee.totalFine / maximum) *
                            Curves.easeOutCubic.transform(animation.value),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF09B61), Color(0xFFD84F58)],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 76,
                  child: Text(
                    _money(employee.totalFine),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _EmployeeReportCard extends StatelessWidget {
  const _EmployeeReportCard({
    required this.employee,
    required this.index,
    required this.animation,
  });
  final EmployeeProgressReport employee;
  final int index;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final begin = math.min(index * .04, .55);
    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(begin, 1, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .12),
          end: Offset.zero,
        ).animate(curved),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          child: ExpansionTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFD8E6E0)),
            ),
            collapsedShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFD8E6E0)),
            ),
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 7,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            leading: CircleAvatar(
              radius: 22,
              backgroundColor: const Color(0xFFE6F4EE),
              child: Text(
                employee.name.isEmpty ? '?' : employee.name[0].toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF237B5C),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            title: Text(
              employee.name,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              [
                if (employee.employeeId.isNotEmpty) employee.employeeId,
                _titleCase(employee.role),
              ].join(' • '),
              style: const TextStyle(fontSize: 11, color: Color(0xFF6B8077)),
            ),
            trailing: SizedBox(
              width: 540,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _StatusPill('Present', employee.present, Color(0xFF17965D)),
                  _StatusPill('Absent', employee.absent, Color(0xFFD95353)),
                  _StatusPill('Late', employee.late, Color(0xFFE58B34)),
                  _StatusPill('Leave', employee.leave, Color(0xFF527DD0)),
                  const SizedBox(width: 14),
                  SizedBox(
                    width: 120,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'TOTAL FINE',
                          style: TextStyle(
                            fontSize: 9,
                            color: Color(0xFF809189),
                          ),
                        ),
                        Text(
                          _money(employee.totalFine),
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: employee.totalFine > 0
                                ? const Color(0xFFD64D56)
                                : const Color(0xFF15945B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.expand_more_rounded),
                ],
              ),
            ),
            children: [
              const Divider(color: Color(0xFFE3ECE8)),
              if (employee.fineReasons.isEmpty)
                const _NoFines()
              else
                Column(
                  children: employee.fineReasons
                      .map(
                        (fine) => Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7F6),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFF5D9D7)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: Color(0xFFD95C5C),
                                size: 19,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fine.label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      fine.reason,
                                      style: const TextStyle(
                                        color: Color(0xFF6E7C77),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '- ${_money(fine.amount)}',
                                style: const TextStyle(
                                  color: Color(0xFFD24C54),
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: TextStyle(color: color, fontWeight: FontWeight.w900),
          ),
          Text(label, style: const TextStyle(fontSize: 9)),
        ],
      ),
    );
  }
}

class _NoFines extends StatelessWidget {
  const _NoFines();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF8F1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(Icons.verified_rounded, color: Color(0xFF15945B)),
          SizedBox(width: 10),
          Text(
            'No payroll fines or deductions recorded for this month.',
            style: TextStyle(
              color: Color(0xFF176C4C),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportError extends StatelessWidget {
  const _ReportError({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 48,
            color: Color(0xFFD65A5A),
          ),
          const SizedBox(height: 10),
          const Text(
            'Employee reports could not be loaded.',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

String _money(double value) =>
    'PKR ${NumberFormat('#,##0').format(value.round())}';

String _titleCase(String value) => value
    .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
    .split(RegExp(r'[\s_-]+'))
    .where((part) => part.isNotEmpty)
    .map((part) => '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
    .join(' ');
