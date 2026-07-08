import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/services/hr_payroll_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/utils/salary_calculation.dart';

class PayslipScreen extends StatefulWidget {
  const PayslipScreen({super.key});

  @override
  State<PayslipScreen> createState() => _PayslipScreenState();
}

class _PayslipScreenState extends State<PayslipScreen> {
  final HrPayrollService _payrollService = HrPayrollService();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  DateTime get _startOfMonth => DateTime(_month.year, _month.month, 1);
  DateTime get _endOfMonth =>
      DateTime(_month.year, _month.month + 1, 0, 23, 59, 59);
  String get _monthKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  String _roleKey(String role) {
    final key = role.trim().toLowerCase();
    switch (key) {
      case 'mag':
      case 'magmanager':
        return 'mag';
      case 'salesmanager':
        return 'sales';
      case 'fse':
        return 'fse';
      case 'qc':
        return 'qc';
      case 'vettingofficer':
        return 'vetting';
      case 'cx':
        return 'cx';
      case 'hr':
        return 'hr';
      case 'financeaccounts':
        return 'finance';
      case 'technologydevelopment':
        return 'technologydevelopment';
      case 'admin':
      case 'operationsmanager':
      case 'superadmin':
      case 'cto':
        return 'admin';
      default:
        return 'general';
    }
  }

  bool _isLate(
    DateTime checkIn, {
    required int startHour,
    required int startMinute,
    required int graceMinutes,
  }) {
    final threshold = DateTime(
      checkIn.year,
      checkIn.month,
      checkIn.day,
      startHour,
      startMinute,
    ).add(Duration(minutes: graceMinutes));
    return checkIn.isAfter(threshold);
  }

  double _num(dynamic value) => (value as num?)?.toDouble() ?? 0;

  String _monthLabel(DateTime dt) => DateFormat('MMMM yyyy').format(dt);

  @override
  Widget build(BuildContext context) {
    OfficeSuiteLogger.page(
      'payslip_screen_build monthKey=$_monthKey range=$_startOfMonth..$_endOfMonth',
    );
    final usersStream = _payrollService.streamOfficeStaffUsers();
    final attendanceStream = _payrollService.streamAttendanceForRange(
      start: _startOfMonth,
      end: _endOfMonth,
    );
    final salaryLogsStream = _payrollService.streamSalaryLogsForMonth(
      _monthKey,
    );
    final officeTimingStream = _payrollService.streamOfficeTiming();

    return SingleChildScrollView(
      padding: EdgeInsets.all(adaptivePagePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Payslips - ${_monthLabel(_month)}',
                  style: AppText.h2.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => setState(() {
                  _month = DateTime(_month.year, _month.month - 1);
                }),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: () => setState(() {
                  _month = DateTime(_month.year, _month.month + 1);
                }),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Auto-generated from attendance and joining date. Salary is pro-rated from each employee\'s join date. HR/Super Admin edits in Salary Logs reflect here live.',
            style: AppText.bodySmall.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: usersStream,
            builder: (context, usersSnap) {
              if (usersSnap.connectionState == ConnectionState.waiting) {
                OfficeSuiteLogger.hr(
                  'PayslipScreen users waiting monthKey=$_monthKey',
                );
                return const Center(child: CircularProgressIndicator());
              }
              if (usersSnap.hasError) {
                OfficeSuiteLogger.hr(
                  'PayslipScreen users error monthKey=$_monthKey error=${usersSnap.error}',
                );
                return _ErrorCard(message: usersSnap.error.toString());
              }
              final users = usersSnap.data?.docs ?? const [];
              OfficeSuiteLogger.hr(
                'PayslipScreen users snapshot monthKey=$_monthKey docs=${users.length}',
              );

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: attendanceStream,
                builder: (context, attendanceSnap) {
                  if (attendanceSnap.connectionState ==
                      ConnectionState.waiting) {
                    OfficeSuiteLogger.hr(
                      'PayslipScreen attendance waiting monthKey=$_monthKey',
                    );
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (attendanceSnap.hasError) {
                    OfficeSuiteLogger.hr(
                      'PayslipScreen attendance error monthKey=$_monthKey error=${attendanceSnap.error}',
                    );
                    return _ErrorCard(message: attendanceSnap.error.toString());
                  }
                  final attendanceDocs = attendanceSnap.data?.docs ?? const [];
                  OfficeSuiteLogger.hr(
                    'PayslipScreen attendance snapshot monthKey=$_monthKey docs=${attendanceDocs.length}',
                  );

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: officeTimingStream,
                    builder: (context, officeSnap) {
                      if (officeSnap.connectionState ==
                          ConnectionState.waiting) {
                        OfficeSuiteLogger.hr(
                          'PayslipScreen officeTiming waiting monthKey=$_monthKey',
                        );
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (officeSnap.hasError) {
                        OfficeSuiteLogger.hr(
                          'PayslipScreen officeTiming error monthKey=$_monthKey error=${officeSnap.error}',
                        );
                        return _ErrorCard(message: officeSnap.error.toString());
                      }
                      final officeByRole = <String, Map<String, dynamic>>{};
                      for (final d in officeSnap.data?.docs ?? const []) {
                        officeByRole[d.id] = d.data();
                      }
                      OfficeSuiteLogger.hr(
                        'PayslipScreen officeTiming snapshot monthKey=$_monthKey docs=${officeByRole.length}',
                      );

                      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: salaryLogsStream,
                        builder: (context, logsSnap) {
                          if (logsSnap.connectionState ==
                              ConnectionState.waiting) {
                            OfficeSuiteLogger.hr(
                              'PayslipScreen salaryLogs waiting monthKey=$_monthKey',
                            );
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (logsSnap.hasError) {
                            OfficeSuiteLogger.hr(
                              'PayslipScreen salaryLogs error monthKey=$_monthKey error=${logsSnap.error}',
                            );
                            return _ErrorCard(
                              message: logsSnap.error.toString(),
                            );
                          }

                          final logs = logsSnap.data?.docs ?? const [];
                          OfficeSuiteLogger.hr(
                            'PayslipScreen salaryLogs snapshot monthKey=$_monthKey docs=${logs.length}',
                          );
                          final logsByUserId = <String, Map<String, dynamic>>{};
                          for (final doc in logs) {
                            final data = doc.data();
                            final userId = (data['userId'] ?? '').toString();
                            if (userId.isNotEmpty) logsByUserId[userId] = data;
                          }

                          final attendanceByUser =
                              <String, List<Map<String, dynamic>>>{};
                          for (final doc in attendanceDocs) {
                            final data = doc.data();
                            final userId = (data['userId'] ?? '').toString();
                            if (userId.isEmpty) continue;
                            attendanceByUser.putIfAbsent(userId, () => []);
                            attendanceByUser[userId]!.add(data);
                          }

                          final rows = users.toList()
                            ..sort((a, b) {
                              final an =
                                  (a.data()['name'] ??
                                          a.data()['fullName'] ??
                                          '')
                                      .toString()
                                      .toLowerCase();
                              final bn =
                                  (b.data()['name'] ??
                                          b.data()['fullName'] ??
                                          '')
                                      .toString()
                                      .toLowerCase();
                              return an.compareTo(bn);
                            });
                          OfficeSuiteLogger.hr(
                            'PayslipScreen computed rows monthKey=$_monthKey users=${rows.length} '
                            'attendanceUsers=${attendanceByUser.length} savedLogs=${logsByUserId.length}',
                          );

                          if (rows.isEmpty) {
                            OfficeSuiteLogger.hr(
                              'PayslipScreen empty state monthKey=$_monthKey',
                            );
                            return const Card(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: Text('No employees found.'),
                              ),
                            );
                          }

                          final slips = <_PayslipRowData>[];
                          for (final u in rows) {
                            final user = u.data();
                            final userId = u.id;
                            final role = (user['role'] ?? '').toString();
                            final joined = joiningDateFromUser(user);
                            final attendance =
                                attendanceByUser[userId] ?? const [];
                            final timing =
                                officeByRole[_roleKey(role)] ?? const {};
                            final startHour =
                                (timing['startHour'] as num?)?.toInt() ?? 9;
                            final startMinute =
                                (timing['startMinute'] as num?)?.toInt() ?? 0;
                            final grace =
                                (timing['lateGraceMinutes'] as num?)?.toInt() ??
                                (timing['graceMinutes'] as num?)?.toInt() ??
                                15;
                            final lateFeePerDay =
                                (timing['lateFeePerDay'] as num?)?.toDouble() ??
                                100.0;

                            var present = 0;
                            var absent = 0;
                            var leave = 0;
                            var late = 0;
                            for (final item in attendance) {
                              final status = (item['status'] ?? '')
                                  .toString()
                                  .toLowerCase();
                              final checkIn = (item['checkIn'] as Timestamp?)
                                  ?.toDate();
                              if (checkIn == null) continue;
                              if (!countsForPayrollDay(checkIn, joined)) {
                                continue;
                              }
                              if (status ==
                                      AttendanceStatus.present.toLowerCase() ||
                                  status ==
                                      AttendanceStatus.onDuty.toLowerCase()) {
                                present++;
                                if (_isLate(
                                  checkIn,
                                  startHour: startHour,
                                  startMinute: startMinute,
                                  graceMinutes: grace,
                                )) {
                                  late++;
                                }
                              } else if (status ==
                                  AttendanceStatus.absent.toLowerCase()) {
                                absent++;
                              } else if (status ==
                                  AttendanceStatus.leave.toLowerCase()) {
                                leave++;
                              }
                            }

                            final log = logsByUserId[userId] ?? const {};
                            final salary = resolvedMonthlySalary(
                              user: user,
                              log: log,
                              month: _month,
                              parseNum: _num,
                            );
                            final commission = _num(log['commission']);
                            final lateFee = log.containsKey('lateFee')
                                ? _num(log['lateFee'])
                                : late * lateFeePerDay;
                            final absentDeduction = resolvedAbsentDeduction(
                              log: log,
                              monthlySalary: salary,
                              absentCount: absent,
                              month: _month,
                              joined: joined,
                              parseNum: _num,
                              hasSavedOverride: log.containsKey(
                                'absentDeduction',
                              ),
                            );
                            final net =
                                salary + commission - lateFee - absentDeduction;

                            final employeeId =
                                (user['employeeId'] as String?)?.trim() ?? '';

                            slips.add(
                              _PayslipRowData(
                                userId: userId,
                                employeeId: employeeId.isNotEmpty
                                    ? employeeId
                                    : '—',
                                name:
                                    (user['name'] ??
                                            user['fullName'] ??
                                            'Employee')
                                        .toString(),
                                role: role,
                                month: _monthKey,
                                present: present,
                                absent: absent,
                                leave: leave,
                                late: late,
                                salary: salary,
                                commission: commission,
                                lateFee: lateFee,
                                absentDeduction: absentDeduction,
                                netPay: net,
                              ),
                            );
                          }
                          OfficeSuiteLogger.hr(
                            'PayslipScreen slips built monthKey=$_monthKey count=${slips.length}',
                          );

                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                children: slips
                                    .map(
                                      (s) => _PayslipRow(
                                        data: s,
                                        onView: () => _openSlipDialog(s),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openSlipDialog(_PayslipRowData d) async {
    OfficeSuiteLogger.hr(
      'PayslipScreen openSlipDialog userId=${d.userId} employeeId=${d.employeeId} '
      'month=${d.month} netPay=${d.netPay}',
    );
    final money = NumberFormat('#,##0');
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Payslip - ${d.name}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Employee ID: ${d.employeeId}', style: AppText.label),
                Text(
                  'Role: ${d.role.isEmpty ? '-' : d.role}',
                  style: AppText.label,
                ),
                Text('Month: ${d.month}', style: AppText.label),
                const Divider(height: 20),
                _line('Present Days', '${d.present}'),
                _line('Absent Days', '${d.absent}'),
                _line('Leave Days', '${d.leave}'),
                _line('Late Days', '${d.late}'),
                const SizedBox(height: 10),
                _line('Base Salary', 'PKR ${money.format(d.salary)}'),
                _line('Commission', 'PKR ${money.format(d.commission)}'),
                _line('Late Fee', '-PKR ${money.format(d.lateFee)}'),
                _line(
                  'Absent Deduction',
                  '-PKR ${money.format(d.absentDeduction)}',
                ),
                const Divider(height: 20),
                _line(
                  'Net Payable',
                  'PKR ${money.format(d.netPay)}',
                  bold: true,
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _line(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              style: bold
                  ? AppText.body.copyWith(fontWeight: FontWeight.w700)
                  : AppText.body,
            ),
          ),
          Text(
            v,
            style: bold
                ? AppText.body.copyWith(fontWeight: FontWeight.w700)
                : AppText.body,
          ),
        ],
      ),
    );
  }
}

class _PayslipRowData {
  const _PayslipRowData({
    required this.userId,
    required this.employeeId,
    required this.name,
    required this.role,
    required this.month,
    required this.present,
    required this.absent,
    required this.leave,
    required this.late,
    required this.salary,
    required this.commission,
    required this.lateFee,
    required this.absentDeduction,
    required this.netPay,
  });

  final String userId;
  final String employeeId;
  final String name;
  final String role;
  final String month;
  final int present;
  final int absent;
  final int leave;
  final int late;
  final double salary;
  final double commission;
  final double lateFee;
  final double absentDeduction;
  final double netPay;
}

class _PayslipRow extends StatelessWidget {
  const _PayslipRow({required this.data, required this.onView});
  final _PayslipRowData data;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat('#,##0');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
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
                Icons.badge_outlined,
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
                    data.name,
                    style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${data.month}  •  P:${data.present} A:${data.absent} L:${data.leave}',
                    style: AppText.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'PKR ${money.format(data.netPay)}',
              style: AppText.body.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(onPressed: onView, child: const Text('View Slip')),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Failed to load payslips: $message',
          style: AppText.bodySmall.copyWith(color: AppColors.error),
        ),
      ),
    );
  }
}
