import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/widgets/animated_card.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/services/attendance_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/models/finance_transaction_model.dart';
import 'package:office_suite/models/payroll_model.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/screens/finance_ledger_screen.dart';

// ─── Color palette for Finance ────────────────────────────────────────────────
const _kFinanceColor = Color(0xFF7C3AED); // deep purple

class FinanceAccountsDashboard extends StatelessWidget {
  const FinanceAccountsDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Finance & Accounts',
      icon: Icons.account_balance_outlined,
      subtitle: 'Payroll, budgets & financial reporting',
      role: 'FinanceAccounts',
      capabilities: const [
        'View and process employee payroll.',
        'Monitor attendance deductions and salary ledger.',
        'Generate financial reports and budget summaries.',
        'Manage fabricator payments and expense approvals.',
      ],
      homeBuilder: (context, role) => const _FinanceHomeView(),
    );
  }
}

// ─── Home view ────────────────────────────────────────────────────────────────

class _FinanceHomeView extends StatelessWidget {
  const _FinanceHomeView();

  @override
  Widget build(BuildContext context) {
    final payrollService = AttendanceService();
    final userService = UserManagementService();
    final fmt = NumberFormat('#,##0', 'en_US');

    return StreamBuilder<QuerySnapshot>(
      stream: payrollService.getPayrollStream(),
      builder: (context, paySnap) {
        final payrolls = paySnap.hasData
            ? paySnap.data!.docs
                  .map((d) => PayrollModel.fromFirestore(d))
                  .toList()
            : <PayrollModel>[];

        final payrollGross = payrolls.fold<double>(
          0,
          (a, p) => a + p.baseSalary,
        );
        final payrollDeductions = payrolls.fold<double>(
          0,
          (a, p) => a + p.deductions,
        );
        final payrollNet = payrolls.fold<double>(0, (a, p) => a + p.netSalary);
        final distinctPayrollUsers = payrolls
            .map((p) => p.userId.trim())
            .where((id) => id.isNotEmpty)
            .toSet()
            .length;
        return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          stream: userService.getOfficeStaffStream(),
          builder: (context, userSnap) {
            final users = userSnap.data ?? const [];
            final activeUsers = users.where((u) {
              final data = u.data();
              return (data['isActive'] as bool?) ?? true;
            }).toList();

            final fallbackGrossFromUsers = activeUsers.fold<double>(0, (
              acc,
              u,
            ) {
              final data = u.data();
              return acc + ((data['baseSalary'] as num?)?.toDouble() ?? 0);
            });

            final totalGross = payrollGross > 0
                ? payrollGross
                : fallbackGrossFromUsers;
            final totalDeductions = payrollDeductions;
            final totalNet = payrollNet > 0
                ? payrollNet
                : (totalGross - totalDeductions);
            final employeeCount = distinctPayrollUsers > 0
                ? distinctPayrollUsers
                : (payrolls.isNotEmpty ? payrolls.length : activeUsers.length);

            return SingleChildScrollView(
              padding: EdgeInsets.all(adaptivePagePadding(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Page header ──────────────────────────────────────────────
                  FadeSlideIn(
                    child: AppSectionHeader(
                      title: 'Finance Overview',
                      subtitle: 'Current month payroll & headcount snapshot',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Finance transactions summary ─────────────────────────────
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 30),
                    child: FinanceSummaryWidget(
                      onViewAll: () {
                        RoleDashboardWithModules.openModule(
                          context,
                          routeFinanceLedger,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Total receivables aging ───────────────────────────────────
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 45),
                    child: const _ReceivablesAgingCard(),
                  ),
                  const SizedBox(height: 16),

                  // ── Sales & expenses graph ────────────────────────────────────
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 55),
                    child: const _SalesExpensesGraphCard(),
                  ),
                  const SizedBox(height: 16),

                  FadeSlideIn(
                    delay: const Duration(milliseconds: 58),
                    child: const _ProjectsFinanceCard(),
                  ),
                  const SizedBox(height: 16),

                  // ── Top expenses + KPI stat grid ───────────────────────────────
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 59),
                    child: _TopExpensesAndStatsSection(
                      employeeCount: employeeCount,
                      totalGross: totalGross,
                      totalDeductions: totalDeductions,
                      totalNet: totalNet,
                      fmt: fmt,
                    ),
                  ),
                  const SizedBox(height: 16),

                  FadeSlideIn(
                    delay: const Duration(milliseconds: 60),
                    child: const _SalesReceiptsDuesCard(),
                  ),
                  const SizedBox(height: 20),

                  // ── Payroll breakdown per employee ───────────────────────────
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    child: SectionCard(
                      title: 'Payroll Ledger',
                      icon: Icons.table_rows_outlined,
                      color: _kFinanceColor,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: payrolls.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Text(
                                  'No payroll records found yet.',
                                  textAlign: TextAlign.center,
                                  style: AppText.bodySmall,
                                ),
                              ),
                            )
                          : StreamBuilder<
                              List<QueryDocumentSnapshot<Map<String, dynamic>>>
                            >(
                              stream: userService.getOfficeStaffStream(),
                              builder: (context, userSnap) {
                                final nameByUid = <String, String>{};
                                final users = userSnap.data ?? const [];
                                for (final d in users) {
                                  final data = d.data();
                                  final fullName =
                                      (data['fullName'] as String?)?.trim() ??
                                      '';
                                  final name =
                                      (data['name'] as String?)?.trim() ?? '';
                                  final resolved = fullName.isNotEmpty
                                      ? fullName
                                      : (name.isNotEmpty ? name : '');
                                  if (resolved.isEmpty) continue;

                                  final idFromDoc = d.id.trim();
                                  final idFromField =
                                      (data['uid'] as String?)?.trim() ?? '';
                                  if (idFromDoc.isNotEmpty) {
                                    nameByUid[idFromDoc] = resolved;
                                  }
                                  if (idFromField.isNotEmpty) {
                                    nameByUid[idFromField] = resolved;
                                  }
                                }

                                return Column(
                                  children: payrolls
                                      .take(10)
                                      .map(
                                        (p) => _PayrollRow(
                                          payroll: p,
                                          fmt: fmt,
                                          employeeName: nameByUid[p.userId],
                                        ),
                                      )
                                      .toList(),
                                );
                              },
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Headcount by department ──────────────────────────────────
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 180),
                    child: Builder(
                      builder: (context) {
                        final roleMap = <String, int>{};
                        for (final d in users) {
                          final data = d.data();
                          final r = (data['role'] as String?) ?? 'Unknown';
                          roleMap[r] = (roleMap[r] ?? 0) + 1;
                        }
                        return KpiProgressCard(
                          title: 'Headcount by Department',
                          icon: Icons.people_outline,
                          color: _kFinanceColor,
                          rows: roleMap.entries
                              .map(
                                (e) => KpiProgressRow(
                                  label: e.key,
                                  value: e.value,
                                  max: users.length,
                                  color: _kFinanceColor,
                                  valueLabel: '${e.value}',
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Deductions summary card ──────────────────────────────────
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 240),
                    child: _DeductionSummaryCard(payrolls: payrolls, fmt: fmt),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ─── Stat grid ────────────────────────────────────────────────────────────────

class _FinanceStatGrid extends StatelessWidget {
  const _FinanceStatGrid({
    required this.employeeCount,
    required this.totalGross,
    required this.totalDeductions,
    required this.totalNet,
    required this.fmt,
    this.forceTwoByTwo = false,
  });

  final int employeeCount;
  final double totalGross, totalDeductions, totalNet;
  final NumberFormat fmt;
  final bool forceTwoByTwo;

  @override
  Widget build(BuildContext context) {
    List<Widget> buildCards({required bool tiny, required bool dense}) {
      String money(double value) =>
          tiny ? 'PKR ${_compactMoney(value)}' : 'PKR ${fmt.format(value)}';
      return [
        AnimatedStatCard(
          title: 'Employees',
          value: '$employeeCount',
          icon: Icons.badge_outlined,
          color: _kFinanceColor,
          subtitle: 'on payroll',
          dense: dense,
        ),
        AnimatedStatCard(
          title: 'Gross Salary',
          value: money(totalGross),
          icon: Icons.payments_outlined,
          color: AppColors.chartBlue,
          subtitle: 'this month',
          dense: dense,
        ),
        AnimatedStatCard(
          title: 'Deductions',
          value: money(totalDeductions),
          icon: Icons.remove_circle_outline,
          color: AppColors.error,
          subtitle: 'absent + late',
          dense: dense,
        ),
        AnimatedStatCard(
          title: 'Net Payable',
          value: money(totalNet),
          icon: Icons.account_balance_wallet_outlined,
          color: AppColors.success,
          subtitle: 'after deductions',
          dense: dense,
        ),
      ];
    }

    if (forceTwoByTwo) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : MediaQuery.of(context).size.width;
          final tiny = width < 430;
          final dense = width < 980;
          final cardHeight = width < 430
              ? 120.0
              : width < 700
              ? 124.0
              : width < 980
              ? 130.0
              : 136.0;
          final cards = buildCards(tiny: tiny, dense: dense);
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cards.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              mainAxisExtent: cardHeight,
            ),
            itemBuilder: (_, i) => cards[i],
          );
        },
      );
    }

    final tiny = MediaQuery.of(context).size.width < 430;
    final cards = buildCards(tiny: tiny, dense: false);
    final columns = adaptiveColumns(
      context,
      compact: 2,
      medium: 2,
      expanded: 4,
    );
    final availableWidth =
        MediaQuery.of(context).size.width -
        (adaptivePagePadding(context) * 2) -
        ((columns - 1) * 10);
    final cardWidth = (availableWidth / columns).clamp(140.0, 320.0);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: cards.map((c) => SizedBox(width: cardWidth, child: c)).toList(),
    );
  }

  String _compactMoney(double value) {
    if (value >= 1000000000) {
      return '${(value / 1000000000).toStringAsFixed(1)}B';
    }
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(0)}K';
    return value.toStringAsFixed(0);
  }
}

class _TopExpensesAndStatsSection extends StatelessWidget {
  const _TopExpensesAndStatsSection({
    required this.employeeCount,
    required this.totalGross,
    required this.totalDeductions,
    required this.totalNet,
    required this.fmt,
  });

  final int employeeCount;
  final double totalGross;
  final double totalDeductions;
  final double totalNet;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 980;
        if (!wide) {
          return Column(
            children: [
              const _TopExpensesPieCard(),
              const SizedBox(height: 12),
              _FinanceStatGrid(
                employeeCount: employeeCount,
                totalGross: totalGross,
                totalDeductions: totalDeductions,
                totalNet: totalNet,
                fmt: fmt,
                forceTwoByTwo: true,
              ),
            ],
          );
        }

        const gap = 16.0;
        final leftWidth = (box.maxWidth * 0.5).clamp(340.0, 560.0);
        final rightWidth = (box.maxWidth - leftWidth - gap).clamp(300.0, 700.0);
        const sectionHeight = 334.0;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: leftWidth,
              height: sectionHeight,
              child: const _TopExpensesPieCard(),
            ),
            const SizedBox(width: gap),
            SizedBox(
              width: rightWidth,
              height: sectionHeight,
              child: _FinanceStatGrid(
                employeeCount: employeeCount,
                totalGross: totalGross,
                totalDeductions: totalDeductions,
                totalNet: totalNet,
                fmt: fmt,
                forceTwoByTwo: true,
              ),
            ),
          ],
        );
      },
    );
  }
}

// ─── Payroll row ──────────────────────────────────────────────────────────────

class _PayrollRow extends StatelessWidget {
  const _PayrollRow({
    required this.payroll,
    required this.fmt,
    this.employeeName,
  });
  final PayrollModel payroll;
  final NumberFormat fmt;
  final String? employeeName;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _kFinanceColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.person_outline,
              color: _kFinanceColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (employeeName?.trim().isNotEmpty ?? false)
                      ? employeeName!.trim()
                      : (payroll.userId.isNotEmpty
                            ? payroll.userId
                            : 'Employee'),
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
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: payroll.netSalary > 0
                      ? AppColors.success
                      : AppColors.error,
                ),
              ),
              Text(
                '−PKR ${fmt.format(payroll.deductions)}',
                style: AppText.bodySmall.copyWith(color: AppColors.error),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Deduction summary ────────────────────────────────────────────────────────

class _DeductionSummaryCard extends StatelessWidget {
  const _DeductionSummaryCard({required this.payrolls, required this.fmt});
  final List<PayrollModel> payrolls;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    final totalGross = payrolls.fold<double>(0, (a, p) => a + p.baseSalary);
    final totalDeductions = payrolls.fold<double>(
      0,
      (a, p) => a + p.deductions,
    );
    final totalNet = payrolls.fold<double>(0, (a, p) => a + p.netSalary);
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('finance_transactions')
          .where('type', isEqualTo: FinanceTxType.outgoing)
          .where('category', isEqualTo: FinanceCategory.salesCommission)
          .snapshots(),
      builder: (context, snap) {
        final totalCommissions = (snap.data?.docs ?? const []).fold<double>(0, (
          acc,
          d,
        ) {
          final m = d.data() as Map<String, dynamic>;
          return acc + ((m['amount'] as num?)?.toDouble() ?? 0);
        });

        final maxVal = [
          totalGross,
          totalDeductions,
          totalNet,
          totalCommissions,
          1.0,
        ].reduce((a, b) => a > b ? a : b).round().clamp(1, 999999999);

        return KpiProgressCard(
          title: 'Salary Distribution',
          icon: Icons.pie_chart_outline,
          color: _kFinanceColor,
          rows: [
            KpiProgressRow(
              label: 'Gross Salary',
              value: totalGross.round(),
              max: maxVal,
              color: _kFinanceColor,
              valueLabel: 'PKR ${fmt.format(totalGross)}',
            ),
            KpiProgressRow(
              label: 'Commissions',
              value: totalCommissions.round(),
              max: maxVal,
              color: AppColors.chartBlue,
              valueLabel: 'PKR ${fmt.format(totalCommissions)}',
            ),
            KpiProgressRow(
              label: 'Total Deductions',
              value: totalDeductions.round(),
              max: maxVal,
              color: AppColors.error,
              valueLabel: 'PKR ${fmt.format(totalDeductions)}',
            ),
            KpiProgressRow(
              label: 'Net Payable',
              value: totalNet.round(),
              max: maxVal,
              color: AppColors.success,
              valueLabel: 'PKR ${fmt.format(totalNet)}',
            ),
          ],
        );
      },
    );
  }
}

class _ReceivablesAgingCard extends StatelessWidget {
  const _ReceivablesAgingCard();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Total Receivables',
      icon: Icons.account_balance_wallet_outlined,
      color: _kFinanceColor,
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('finance_transactions')
            .where('type', isEqualTo: 'incoming')
            .snapshots(),
        builder: (context, snap) {
          final now = DateTime.now();
          final docs = snap.data?.docs ?? [];

          double current = 0;
          double d1to15 = 0;
          double d16to30 = 0;
          double d31to45 = 0;
          double dAbove45 = 0;

          for (final doc in docs) {
            final m = doc.data() as Map<String, dynamic>;
            final amount = (m['amount'] as num?)?.toDouble() ?? 0;
            final ts = m['createdAt'] as Timestamp?;
            if (amount <= 0 || ts == null) continue;
            final age = now.difference(ts.toDate()).inDays;
            if (age <= 0) {
              current += amount;
            } else if (age <= 15) {
              d1to15 += amount;
            } else if (age <= 30) {
              d16to30 += amount;
            } else if (age <= 45) {
              d31to45 += amount;
            } else {
              dAbove45 += amount;
            }
          }

          final total = current + d1to15 + d16to30 + d31to45 + dAbove45;
          final buckets = <_AgingBucket>[
            _AgingBucket(
              title: 'Current',
              subtitle: '0 Days',
              value: current,
              color: const Color(0xFF3B82F6),
            ),
            _AgingBucket(
              title: 'Overdue',
              subtitle: '1-15 Days',
              value: d1to15,
              color: const Color(0xFFF59E0B),
            ),
            _AgingBucket(
              title: '',
              subtitle: '16-30 Days',
              value: d16to30,
              color: const Color(0xFFEAB308),
            ),
            _AgingBucket(
              title: '',
              subtitle: '31-45 Days',
              value: d31to45,
              color: const Color(0xFFF97316),
            ),
            _AgingBucket(
              title: '',
              subtitle: 'Above 45 Days',
              value: dAbove45,
              color: const Color(0xFFEA580C),
            ),
          ];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Total Receivables PKR ${NumberFormat('#,##0').format(total)}',
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              _AgingSegmentBar(buckets: buckets),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, box) {
                  final compact = box.maxWidth < 760;
                  if (!compact) {
                    return Row(
                      children: buckets
                          .map(
                            (b) => _AgingCell(
                              title: b.title,
                              value: b.value,
                              subtitle: b.subtitle,
                              color: b.color,
                            ),
                          )
                          .toList(),
                    );
                  }
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: buckets
                        .map(
                          (b) => SizedBox(
                            width: (box.maxWidth - 8) / 2,
                            child: _AgingCellCompact(
                              title: b.title,
                              value: b.value,
                              subtitle: b.subtitle,
                              color: b.color,
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AgingCell extends StatelessWidget {
  const _AgingCell({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
  });
  final String title;
  final double value;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.only(right: 8),
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title.isNotEmpty)
              Text(
                title,
                style: AppText.label.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            Text(
              'PKR ${NumberFormat('#,##0').format(value)}',
              style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(subtitle, style: AppText.label),
          ],
        ),
      ),
    );
  }
}

class _AgingCellCompact extends StatelessWidget {
  const _AgingCellCompact({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
  });
  final String title;
  final double value;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty)
            Text(
              title,
              style: AppText.label.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          Text(
            'PKR ${NumberFormat('#,##0').format(value)}',
            style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(subtitle, style: AppText.label),
        ],
      ),
    );
  }
}

class _AgingBucket {
  const _AgingBucket({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.color,
  });
  final String title;
  final String subtitle;
  final double value;
  final Color color;
}

class _AgingSegmentBar extends StatefulWidget {
  const _AgingSegmentBar({required this.buckets});

  final List<_AgingBucket> buckets;

  @override
  State<_AgingSegmentBar> createState() => _AgingSegmentBarState();
}

class _AgingSegmentBarState extends State<_AgingSegmentBar> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    final total = widget.buckets.fold<double>(0, (acc, b) => acc + b.value);
    final denom = total <= 0 ? 1.0 : total;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 16,
        child: Row(
          children: widget.buckets.asMap().entries.map((entry) {
            final i = entry.key;
            final b = entry.value;
            final isHovered = _hoveredIndex == i;
            final title = b.title.isEmpty
                ? b.subtitle
                : '${b.title} (${b.subtitle})';
            final message =
                '$title\nPKR ${NumberFormat('#,##0').format(b.value)}';
            return Flexible(
              flex: ((b.value / denom) * 1000).round().clamp(1, 999),
              child: Tooltip(
                message: message,
                waitDuration: const Duration(milliseconds: 120),
                child: MouseRegion(
                  onEnter: (_) => setState(() => _hoveredIndex = i),
                  onExit: (_) => setState(() => _hoveredIndex = null),
                  child: InkWell(
                    onTap: () => _showBucketDialog(context, title, b.value),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      color: b.color.withValues(alpha: isHovered ? 0.8 : 1.0),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showBucketDialog(BuildContext context, String title, double value) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(
          'Exact amount: PKR ${NumberFormat('#,##0').format(value)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _SalesExpensesGraphCard extends StatelessWidget {
  const _SalesExpensesGraphCard();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Sales and Expenses',
      icon: Icons.bar_chart_outlined,
      color: _kFinanceColor,
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('finance_transactions')
            .snapshots(),
        builder: (context, snap) {
          final now = DateTime.now();
          final start = DateTime(now.year, 1, 1);
          final end = DateTime(now.year, 12, 31, 23, 59, 59);

          final docs = snap.data?.docs ?? [];
          final salesByMonth = List<double>.filled(12, 0);
          final receiptsByMonth = List<double>.filled(12, 0);
          final expensesByMonth = List<double>.filled(12, 0);

          for (final doc in docs) {
            final m = doc.data() as Map<String, dynamic>;
            final ts = m['createdAt'] as Timestamp?;
            final amount = (m['amount'] as num?)?.toDouble() ?? 0;
            if (ts == null || amount <= 0) continue;
            final dt = ts.toDate();
            if (dt.isBefore(start) || dt.isAfter(end)) continue;
            final idx = dt.month - 1;
            final type = (m['type'] as String? ?? '').toLowerCase();
            final cat = (m['category'] as String? ?? '');

            if (type == 'incoming') {
              receiptsByMonth[idx] += amount;
              if (cat == 'Project Share' ||
                  cat == 'Subscription' ||
                  cat == 'Vetting Service') {
                salesByMonth[idx] += amount;
              }
            } else if (type == 'outgoing') {
              expensesByMonth[idx] += amount;
            }
          }

          final totalSales = salesByMonth.fold<double>(0, (a, b) => a + b);
          final totalReceipts = receiptsByMonth.fold<double>(
            0,
            (a, b) => a + b,
          );
          final totalExpenses = expensesByMonth.fold<double>(
            0,
            (a, b) => a + b,
          );
          final maxVal = [
            ...salesByMonth,
            ...receiptsByMonth,
            ...expensesByMonth,
            1.0,
          ].reduce((a, b) => a > b ? a : b);

          return LayoutBuilder(
            builder: (context, c) {
              final compact = c.maxWidth < 760;
              final chart = _MonthlyBars(
                sales: salesByMonth,
                receipts: receiptsByMonth,
                expenses: expensesByMonth,
                maxValue: maxVal,
              );
              final totals = _SalesExpenseTotals(
                totalSales: totalSales,
                totalReceipts: totalReceipts,
                totalExpenses: totalExpenses,
              );

              if (compact) {
                return Column(
                  children: [chart, const SizedBox(height: 12), totals],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 4, child: chart),
                  Container(
                    width: 1,
                    height: 180,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    color: AppColors.border,
                  ),
                  Expanded(flex: 2, child: totals),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _MonthlyBars extends StatelessWidget {
  const _MonthlyBars({
    required this.sales,
    required this.receipts,
    required this.expenses,
    required this.maxValue,
  });
  final List<double> sales;
  final List<double> receipts;
  final List<double> expenses;
  final double maxValue;

  @override
  Widget build(BuildContext context) {
    const months = [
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
    return SizedBox(
      height: 210,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(12, (i) {
          final s = (sales[i] / maxValue).clamp(0.0, 1.0);
          final r = (receipts[i] / maxValue).clamp(0.0, 1.0);
          final e = (expenses[i] / maxValue).clamp(0.0, 1.0);
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SizedBox(
                  height: 160,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _bar(height: 150 * s, color: AppColors.chartBlue),
                      const SizedBox(width: 2),
                      _bar(height: 150 * r, color: AppColors.success),
                      const SizedBox(width: 2),
                      _bar(height: 150 * e, color: AppColors.error),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(months[i], style: AppText.label),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _bar({required double height, required Color color}) {
    return Container(
      width: 7,
      height: height.clamp(2, 160),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _SalesExpenseTotals extends StatelessWidget {
  const _SalesExpenseTotals({
    required this.totalSales,
    required this.totalReceipts,
    required this.totalExpenses,
  });
  final double totalSales;
  final double totalReceipts;
  final double totalExpenses;

  @override
  Widget build(BuildContext context) {
    final f = NumberFormat('#,##0');
    final items = [
      _SalesTotalItem(
        label: 'Total Sales',
        value: 'PKR ${f.format(totalSales)}',
        color: AppColors.chartBlue,
      ),
      _SalesTotalItem(
        label: 'Total Receipts',
        value: 'PKR ${f.format(totalReceipts)}',
        color: AppColors.success,
      ),
      _SalesTotalItem(
        label: 'Total Expenses',
        value: 'PKR ${f.format(totalExpenses)}',
        color: AppColors.error,
      ),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        final mobile = box.maxWidth < 760;
        if (mobile) {
          return Row(
            children: items
                .asMap()
                .entries
                .map(
                  (entry) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: entry.key == items.length - 1 ? 0 : 8,
                      ),
                      child: entry.value,
                    ),
                  ),
                )
                .toList(),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            items[0],
            const SizedBox(height: 12),
            items[1],
            const SizedBox(height: 12),
            items[2],
          ],
        );
      },
    );
  }
}

class _SalesTotalItem extends StatelessWidget {
  const _SalesTotalItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: AppText.bodySmall.copyWith(color: color),
        ),
        Text(
          value,
          textAlign: TextAlign.center,
          style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ProjectsFinanceCard extends StatelessWidget {
  const _ProjectsFinanceCard();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Projects',
      icon: Icons.work_outline,
      color: _kFinanceColor,
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('finance_transactions')
            .snapshots(),
        builder: (context, txSnap) {
          final docs = txSnap.data?.docs ?? [];
          final projectEntries = docs.where((d) {
            final m = d.data() as Map<String, dynamic>;
            return (m['type'] == FinanceTxType.incoming) &&
                (m['category'] == FinanceCategory.projectShare);
          }).toList();

          final projectMap = <String, double>{};
          for (final d in projectEntries) {
            final m = d.data() as Map<String, dynamic>;
            final name =
                (m['concernName'] as String?)?.trim().isNotEmpty == true
                ? (m['concernName'] as String)
                : 'Unnamed Project';
            final amt = (m['amount'] as num?)?.toDouble() ?? 0;
            projectMap[name] = (projectMap[name] ?? 0) + amt;
          }
          final projects = projectMap.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final totalProjectReceipts = projects.fold<double>(
            0,
            (a, e) => a + e.value,
          );

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('tasks').snapshots(),
            builder: (context, taskSnap) {
              final activeTasks = (taskSnap.data?.docs ?? []).where((d) {
                final s = ((d.data() as Map<String, dynamic>)['status'] ?? '')
                    .toString()
                    .toLowerCase();
                return s == 'pending' || s == 'inprogress';
              }).length;
              final unbilledProjects = activeTasks;
              final unbilledExpenses = docs
                  .where((d) {
                    final m = d.data() as Map<String, dynamic>;
                    return m['type'] == FinanceTxType.outgoing &&
                        (m['category'] == FinanceCategory.accessories ||
                            m['category'] == FinanceCategory.equipment ||
                            m['category'] == FinanceCategory.maintenance);
                  })
                  .fold<double>(0, (a, d) {
                    final m = d.data() as Map<String, dynamic>;
                    return a + ((m['amount'] as num?)?.toDouble() ?? 0);
                  });

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(10),
                              bottomLeft: Radius.circular(10),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.work_outline, size: 16),
                                  const SizedBox(width: 6),
                                  Text('$unbilledProjects', style: AppText.h2),
                                ],
                              ),
                              Text('UNBILLED PROJECTS', style: AppText.label),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: const BorderRadius.only(
                              topRight: Radius.circular(10),
                              bottomRight: Radius.circular(10),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.paid_outlined, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    'PKR ${NumberFormat('#,##0').format(unbilledExpenses)}',
                                    style: AppText.h2,
                                  ),
                                ],
                              ),
                              Text('UNBILLED EXPENSES', style: AppText.label),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (projects.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'No project-share entries yet.',
                        style: AppText.bodySmall,
                      ),
                    )
                  else
                    ...projects.take(4).map((e) {
                      final pct = totalProjectReceipts == 0
                          ? 0.0
                          : (e.value / totalProjectReceipts);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    value: pct,
                                    strokeWidth: 5,
                                    color: AppColors.success,
                                    backgroundColor: AppColors.success
                                        .withValues(alpha: 0.15),
                                  ),
                                  Text(
                                    '${(pct * 100).toStringAsFixed(0)}%',
                                    style: AppText.label.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.key,
                                    style: AppText.body.copyWith(
                                      color: AppColors.chartBlue,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Project receipts: PKR ${NumberFormat('#,##0').format(e.value)}',
                                    style: AppText.label,
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: pct,
                                      minHeight: 8,
                                      backgroundColor: AppColors.border,
                                      valueColor: const AlwaysStoppedAnimation(
                                        AppColors.chartTeal,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _TopExpensesPieCard extends StatelessWidget {
  const _TopExpensesPieCard();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Your Top Expenses',
      icon: Icons.pie_chart_outline,
      color: _kFinanceColor,
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('finance_transactions')
            .where('type', isEqualTo: FinanceTxType.outgoing)
            .snapshots(),
        builder: (context, snap) {
          final categoryTotals = <String, double>{};
          for (final d in snap.data?.docs ?? const []) {
            final m = d.data() as Map<String, dynamic>;
            final cat = (m['category'] as String?) ?? 'Misc';
            final amt = (m['amount'] as num?)?.toDouble() ?? 0;
            if (amt <= 0) continue;
            categoryTotals[cat] = (categoryTotals[cat] ?? 0) + amt;
          }
          final entries = categoryTotals.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final top = entries.take(5).toList();
          final total = top.fold<double>(0, (a, e) => a + e.value);

          const colors = [
            Color(0xFFE9A66F),
            Color(0xFF9D78BD),
            Color(0xFF4B79C7),
            Color(0xFF3DB3D8),
            Color(0xFF66B77A),
          ];

          if (top.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No expense data available.',
                  style: AppText.bodySmall,
                ),
              ),
            );
          }

          return LayoutBuilder(
            builder: (context, c) {
              final compact = c.maxWidth < 620;
              final pieSize = c.maxWidth < 360
                  ? 128.0
                  : c.maxWidth < 430
                  ? 142.0
                  : 160.0;
              final tiny = c.maxWidth < 420;
              final displayTop = tiny && top.length > 3
                  ? [
                      ...top.take(3),
                      MapEntry<String, double>(
                        'Others',
                        top.skip(3).fold<double>(0, (acc, e) => acc + e.value),
                      ),
                    ]
                  : top;
              final values = displayTop.map((e) => e.value).toList();
              final pie = _InteractivePie(
                labels: displayTop.map((e) => e.key).toList(),
                values: values,
                colors: colors,
                size: compact ? pieSize : 180,
              );
              final legendItems = List.generate(displayTop.length, (i) {
                final pct = total == 0
                    ? 0.0
                    : (displayTop[i].value / total) * 100;
                return _TopExpenseLegendItem(
                  color: colors[i],
                  label: displayTop[i].key,
                  pct: pct,
                );
              });

              final legend = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: legendItems
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: item,
                      ),
                    )
                    .toList(),
              );
              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 4),
                    Center(child: pie),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, box) {
                        final oneColumn = box.maxWidth < 420;
                        final itemWidth = oneColumn
                            ? box.maxWidth
                            : (box.maxWidth - 8) / 2;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: legendItems
                              .map(
                                (item) =>
                                    SizedBox(width: itemWidth, child: item),
                              )
                              .toList(),
                        );
                      },
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  pie,
                  const SizedBox(width: 18),
                  Expanded(child: legend),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _PiePainter extends CustomPainter {
  const _PiePainter({
    required this.values,
    required this.colors,
    this.highlightedIndex,
  });
  final List<double> values;
  final List<Color> colors;
  final int? highlightedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = math.min(size.width, size.height) / 2 - 4;
    double start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = (values[i] / total) * (2 * math.pi);
      final isHighlighted = highlightedIndex == i;
      final radius = baseRadius + (isHighlighted ? 4 : 0);
      final rect = Rect.fromCircle(center: center, radius: radius);
      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = colors[i % colors.length].withValues(
          alpha: isHighlighted ? 1.0 : 0.9,
        );
      canvas.drawArc(rect, start, sweep, true, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PiePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.colors != colors ||
      oldDelegate.highlightedIndex != highlightedIndex;
}

class _InteractivePie extends StatefulWidget {
  const _InteractivePie({
    required this.labels,
    required this.values,
    required this.colors,
    this.size = 180,
  });

  final List<String> labels;
  final List<double> values;
  final List<Color> colors;
  final double size;

  @override
  State<_InteractivePie> createState() => _InteractivePieState();
}

class _InteractivePieState extends State<_InteractivePie> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    final total = widget.values.fold<double>(0, (a, b) => a + b);
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: MouseRegion(
        onExit: (_) => setState(() => _hoveredIndex = null),
        onHover: (e) {
          final box = context.findRenderObject() as RenderBox?;
          if (box == null) return;
          final local = box.globalToLocal(e.position);
          setState(() => _hoveredIndex = _segmentAt(local, box.size));
        },
        child: GestureDetector(
          onTapUp: (d) {
            final box = context.findRenderObject() as RenderBox?;
            if (box == null) return;
            final local = box.globalToLocal(d.globalPosition);
            final i = _segmentAt(local, box.size);
            if (i == null) return;
            final value = widget.values[i];
            final pct = total == 0 ? 0 : (value / total) * 100;
            showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(widget.labels[i]),
                content: Text(
                  'Amount: PKR ${NumberFormat('#,##0').format(value)}\n'
                  'Share: ${pct.toStringAsFixed(2)}%',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          },
          child: CustomPaint(
            painter: _PiePainter(
              values: widget.values,
              colors: widget.colors,
              highlightedIndex: _hoveredIndex,
            ),
          ),
        ),
      ),
    );
  }

  int? _segmentAt(Offset local, Size size) {
    final total = widget.values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return null;
    final center = Offset(size.width / 2, size.height / 2);
    final dx = local.dx - center.dx;
    final dy = local.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    final radius = math.min(size.width, size.height) / 2;
    if (dist > radius) return null;

    var angle = math.atan2(dy, dx);
    if (angle < -math.pi / 2) angle += 2 * math.pi;

    var start = -math.pi / 2;
    for (var i = 0; i < widget.values.length; i++) {
      final sweep = (widget.values[i] / total) * (2 * math.pi);
      if (angle >= start && angle <= start + sweep) {
        return i;
      }
      start += sweep;
    }
    return null;
  }
}

class _TopExpenseLegendItem extends StatelessWidget {
  const _TopExpenseLegendItem({
    required this.color,
    required this.label,
    required this.pct,
  });

  final Color color;
  final String label;
  final double pct;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 420;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label (${pct.toStringAsFixed(2)}%)',
            maxLines: 3,
            softWrap: true,
            overflow: TextOverflow.fade,
            style: AppText.bodySmall.copyWith(fontSize: narrow ? 11 : 12),
          ),
        ),
      ],
    );
  }
}

class _SalesReceiptsDuesCard extends StatelessWidget {
  const _SalesReceiptsDuesCard();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Sales, Receipts and Dues',
      icon: Icons.table_chart_outlined,
      color: _kFinanceColor,
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('finance_transactions')
            .where('type', isEqualTo: FinanceTxType.incoming)
            .snapshots(),
        builder: (context, snap) {
          final docs = snap.data?.docs ?? [];
          final now = DateTime.now();

          double salesFor(DateTime start, DateTime end) {
            return docs.fold<double>(0, (acc, d) {
              final m = d.data() as Map<String, dynamic>;
              final ts = m['createdAt'] as Timestamp?;
              if (ts == null) return acc;
              final dt = ts.toDate();
              if (dt.isBefore(start) || dt.isAfter(end)) return acc;
              return acc + ((m['amount'] as num?)?.toDouble() ?? 0);
            });
          }

          // Receipt approximation: incoming entries closed in last 15 days of each window.
          double receiptsFor(DateTime start, DateTime end) {
            return docs.fold<double>(0, (acc, d) {
              final m = d.data() as Map<String, dynamic>;
              final ts = m['createdAt'] as Timestamp?;
              if (ts == null) return acc;
              final dt = ts.toDate();
              if (dt.isBefore(start) || dt.isAfter(end)) return acc;
              final age = now.difference(dt).inDays;
              if (age <= 15) {
                return acc + ((m['amount'] as num?)?.toDouble() ?? 0);
              }
              return acc;
            });
          }

          DateTime startToday = DateTime(now.year, now.month, now.day);
          DateTime startWeek = now.subtract(Duration(days: now.weekday - 1));
          startWeek = DateTime(startWeek.year, startWeek.month, startWeek.day);
          final startMonth = DateTime(now.year, now.month, 1);
          final quarterStartMonth = ((now.month - 1) ~/ 3) * 3 + 1;
          final startQuarter = DateTime(now.year, quarterStartMonth, 1);
          final startYear = DateTime(now.year, 1, 1);
          final endNow = DateTime(now.year, now.month, now.day, 23, 59, 59);

          final rows =
              [
                _PeriodRowData('Today', startToday, endNow),
                _PeriodRowData('This Week', startWeek, endNow),
                _PeriodRowData('This Month', startMonth, endNow),
                _PeriodRowData('This Quarter', startQuarter, endNow),
                _PeriodRowData('This Year', startYear, endNow),
              ].map((r) {
                final sales = salesFor(r.start, r.end);
                final receipts = receiptsFor(r.start, r.end);
                final due = (sales - receipts)
                    .clamp(0, double.infinity)
                    .toDouble();
                return _SalesDueRow(r.label, sales, receipts, due);
              }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'This section displays your organization’s sales, receipts, and dues for different time periods.',
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Table(
                border: TableBorder.all(color: AppColors.border),
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: const {
                  0: FlexColumnWidth(1.5),
                  1: FlexColumnWidth(1),
                  2: FlexColumnWidth(1),
                  3: FlexColumnWidth(1),
                },
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: AppColors.surface),
                    children: [
                      _headCell(''),
                      _headCell('SALES'),
                      _headCell('RECEIPTS'),
                      _headCell('DUE'),
                    ],
                  ),
                  ...rows.map(
                    (r) => TableRow(
                      children: [
                        _bodyCell(r.label, alignStart: true),
                        _moneyCell(r.sales),
                        _moneyCell(r.receipts),
                        _moneyCell(r.due),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _headCell(String t) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    child: Text(
      t,
      textAlign: TextAlign.center,
      style: AppText.label.copyWith(fontWeight: FontWeight.w700),
    ),
  );

  Widget _bodyCell(String t, {bool alignStart = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    child: Text(
      t,
      textAlign: alignStart ? TextAlign.start : TextAlign.center,
      style: AppText.bodySmall,
    ),
  );

  Widget _moneyCell(double value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    child: Text(
      'PKR ${NumberFormat('#,##0').format(value)}',
      textAlign: TextAlign.center,
      style: AppText.bodySmall.copyWith(
        color: AppColors.chartBlue,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _PeriodRowData {
  const _PeriodRowData(this.label, this.start, this.end);
  final String label;
  final DateTime start;
  final DateTime end;
}

class _SalesDueRow {
  const _SalesDueRow(this.label, this.sales, this.receipts, this.due);
  final String label;
  final double sales;
  final double receipts;
  final double due;
}
