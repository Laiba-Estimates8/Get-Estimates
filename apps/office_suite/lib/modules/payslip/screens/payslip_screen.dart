import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/modules/payslip/services/payslip_pdf_service.dart';
import 'package:office_suite/services/hr_payroll_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/utils/salary_calculation.dart';

String _payPeriodLabel(String monthKey, {DateTime? asOf}) {
  final parts = monthKey.split('-');
  if (parts.length != 2) return monthKey;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  if (year == null || month == null || month < 1 || month > 12) {
    return monthKey;
  }
  final start = DateTime(year, month, 1);
  final monthEnd = DateTime(year, month + 1, 0);
  final today = asOf ?? DateTime.now();
  final isCurrentMonth = today.year == year && today.month == month;
  final end = isCurrentMonth ? today : monthEnd;
  final formatter = DateFormat('dd MMM yyyy');
  return '${formatter.format(start)} - ${formatter.format(end)}';
}

String _departmentLabel(String role) {
  switch (role.trim().toLowerCase().replaceAll(' ', '')) {
    case 'mag':
    case 'magmanager':
      return 'Market Analysis & Growth';
    case 'hr':
      return 'Human Resources';
    case 'fse':
      return 'Field Sales Executive';
    case 'cto':
      return 'Chief Technology Officer';
    case 'qc':
      return 'Quality Control';
    case 'cx':
      return 'Customer Experience';
    case 'salesmanager':
      return 'Sales Management';
    case 'operationsmanager':
    case 'admin':
      return 'Operations Management';
    case 'superadmin':
      return 'Super Administration';
    case 'financeaccounts':
      return 'Finance & Accounts';
    case 'technologydevelopment':
      return 'Technology Development';
    case 'vettingofficer':
      return 'Vetting';
    default:
      final clean = role.trim();
      if (clean.isEmpty) return 'Office Employee';
      return clean
          .split(RegExp(r'\s+'))
          .map(
            (word) => word.isEmpty
                ? word
                : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
          )
          .join(' ');
  }
}

String _employeeIdFromUser(Map<String, dynamic> user, String documentId) {
  final candidates = <String>[
    for (final key in const [
      'employeeId',
      'employeeID',
      'employeeCode',
      'staffId',
    ])
      (user[key] ?? '').toString().trim(),
    documentId.trim(),
  ];
  for (final value in candidates) {
    if (RegExp(r'^[A-Za-z]{2,}\d+$').hasMatch(value)) {
      return value.toUpperCase();
    }
  }
  return 'Not assigned';
}

class PayslipScreen extends StatefulWidget {
  const PayslipScreen({super.key});

  @override
  State<PayslipScreen> createState() => _PayslipScreenState();
}

class _PayslipScreenState extends State<PayslipScreen> {
  final HrPayrollService _payrollService = HrPayrollService();
  final PayslipPdfService _pdfService = const PayslipPdfService();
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

  String _displayName(Map<String, dynamic> user) {
    for (final key in const [
      'name',
      'fullName',
      'displayName',
      'employeeName',
    ]) {
      final value = user[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }

    final email = user['email']?.toString().trim() ?? '';
    if (email.contains('@')) return email.split('@').first;

    final employeeId = user['employeeId']?.toString().trim() ?? '';
    if (employeeId.isNotEmpty) return 'Employee $employeeId';
    return 'Employee';
  }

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
          _PayslipHeader(
            monthLabel: _monthLabel(_month),
            onPrevious: () => setState(() {
              _month = DateTime(_month.year, _month.month - 1);
            }),
            onNext: () => setState(() {
              _month = DateTime(_month.year, _month.month + 1);
            }),
          ),
          const SizedBox(height: 16),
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
                              final an = _displayName(a.data()).toLowerCase();
                              final bn = _displayName(b.data()).toLowerCase();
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
                            var recordedLateFine = 0.0;
                            var recordedBreakFine = 0.0;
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
                              recordedLateFine += _num(
                                item['lateArrivalFineAmount'],
                              );
                              recordedBreakFine += _num(
                                item['breakFineAmount'],
                              );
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
                                : recordedLateFine > 0
                                ? recordedLateFine
                                : late * lateFeePerDay;
                            final leaveFine = _num(log['leaveFine']);
                            final breakFine = log.containsKey('breakFine')
                                ? _num(log['breakFine'])
                                : recordedBreakFine;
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
                                salary +
                                commission -
                                lateFee -
                                breakFine -
                                leaveFine -
                                absentDeduction;

                            slips.add(
                              _PayslipRowData(
                                userId: userId,
                                employeeId: _employeeIdFromUser(user, userId),
                                name: _displayName(user),
                                role: role,
                                month: _monthKey,
                                present: present,
                                absent: absent,
                                leave: leave,
                                late: late,
                                salary: salary,
                                commission: commission,
                                lateFee: lateFee,
                                breakFine: breakFine,
                                leaveFine: leaveFine,
                                absentDeduction: absentDeduction,
                                netPay: net,
                              ),
                            );
                          }
                          OfficeSuiteLogger.hr(
                            'PayslipScreen slips built monthKey=$_monthKey count=${slips.length}',
                          );

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: const Color(0xFFD9E8DF),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0A123C2D),
                                  blurRadius: 24,
                                  offset: Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    4,
                                    2,
                                    4,
                                    14,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.people_alt_outlined,
                                          color: AppColors.primary,
                                          size: 21,
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Employee payslips',
                                              style: AppText.h3.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              '${slips.length} statements ready for ${_monthLabel(_month)}',
                                              style: AppText.bodySmall.copyWith(
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.success.withValues(
                                            alpha: 0.09,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          'Live payroll',
                                          style: AppText.label.copyWith(
                                            color: AppColors.success,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ...slips.map(
                                  (s) => _PayslipRow(
                                    data: s,
                                    onView: () => _openSlipDialog(s),
                                    onDownload: () => _downloadSlip(s),
                                  ),
                                ),
                              ],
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
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close payslip',
      barrierColor: const Color(0xA6001710),
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (ctx, animation, secondaryAnimation) =>
          _PayslipDetailsDialog(
            data: d,
            money: money,
            onDownload: () => _downloadSlip(d),
          ),
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: const Interval(0, 0.72, curve: Curves.easeOut),
          ),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.075),
              end: Offset.zero,
            ).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.9, end: 1).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }

  Future<void> _downloadSlip(_PayslipRowData data) async {
    try {
      await _pdfService.download(
        employeeName: data.name,
        employeeId: data.employeeId,
        role: data.role,
        month: data.month,
        present: data.present,
        absent: data.absent,
        leave: data.leave,
        late: data.late,
        baseSalary: data.salary,
        commission: data.commission,
        lateFine: data.lateFee,
        breakFine: data.breakFine,
        leaveFine: data.leaveFine,
        absentDeduction: data.absentDeduction,
        netPay: data.netPay,
      );
      OfficeSuiteLogger.hr(
        'PayslipScreen downloaded payslip userId=${data.userId} '
        'employeeId=${data.employeeId} month=${data.month}',
      );
    } catch (error) {
      OfficeSuiteLogger.hr(
        'PayslipScreen download failed userId=${data.userId} '
        'month=${data.month} error=$error',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not download payslip: $error')),
      );
    }
  }
}

class _PayslipDetailsDialog extends StatelessWidget {
  const _PayslipDetailsDialog({
    required this.data,
    required this.money,
    required this.onDownload,
  });

  final _PayslipRowData data;
  final NumberFormat money;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final deductions =
        data.lateFee + data.breakFine + data.leaveFine + data.absentDeduction;
    final gross = data.salary + data.commission;
    final role = _departmentLabel(data.role);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 780),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Material(
            color: const Color(0xFFF7FAF8),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 20, 18, 20),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF0E4F39), Color(0xFF267458)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Image.asset(
                            'assets/images/app_logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'GET ESTIMATES',
                                style: AppText.label.copyWith(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Monthly Payslip',
                                style: AppText.h2.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Salary & attendance statement',
                                style: AppText.bodySmall.copyWith(
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.12,
                            ),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFD9E8DF)),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0A123C2D),
                                blurRadius: 18,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Wrap(
                            spacing: 24,
                            runSpacing: 14,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              SizedBox(
                                width: 330,
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 25,
                                      backgroundColor: AppColors.primary
                                          .withValues(alpha: 0.11),
                                      child: Text(
                                        _initials(data.name),
                                        style: AppText.body.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            data.name,
                                            style: AppText.h3.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '$role  •  ID: ${data.employeeId}',
                                            style: AppText.bodySmall.copyWith(
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _MonthBadge(month: data.month),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Attendance summary',
                          style: AppText.h3.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _AttendanceStat(
                              label: 'Present',
                              value: data.present,
                              icon: Icons.check_circle_outline_rounded,
                              color: AppColors.success,
                            ),
                            _AttendanceStat(
                              label: 'Absent',
                              value: data.absent,
                              icon: Icons.cancel_outlined,
                              color: AppColors.error,
                            ),
                            _AttendanceStat(
                              label: 'Leave',
                              value: data.leave,
                              icon: Icons.event_available_outlined,
                              color: const Color(0xFFC47A0A),
                            ),
                            _AttendanceStat(
                              label: 'Late',
                              value: data.late,
                              icon: Icons.schedule_rounded,
                              color: const Color(0xFFE06A1B),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Salary breakdown',
                          style: AppText.h3.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFD9E8DF)),
                          ),
                          child: Column(
                            children: [
                              _SalaryLine(
                                label: 'Base salary',
                                value: 'PKR ${money.format(data.salary)}',
                                icon: Icons.account_balance_wallet_outlined,
                              ),
                              _SalaryLine(
                                label: 'Commission',
                                value: '+ PKR ${money.format(data.commission)}',
                                icon: Icons.trending_up_rounded,
                                valueColor: AppColors.success,
                              ),
                              const Divider(height: 1),
                              _SalaryLine(
                                label: 'Late-arrival fine',
                                value: '- PKR ${money.format(data.lateFee)}',
                                icon: Icons.schedule_outlined,
                                valueColor: data.lateFee > 0
                                    ? AppColors.error
                                    : AppColors.textPrimary,
                              ),
                              _SalaryLine(
                                label: 'Break fine',
                                value: '- PKR ${money.format(data.breakFine)}',
                                icon: Icons.free_breakfast_outlined,
                                valueColor: data.breakFine > 0
                                    ? AppColors.error
                                    : AppColors.textPrimary,
                              ),
                              _SalaryLine(
                                label: 'Leave fine',
                                value: '- PKR ${money.format(data.leaveFine)}',
                                icon: Icons.event_busy_outlined,
                                valueColor: data.leaveFine > 0
                                    ? AppColors.error
                                    : AppColors.textPrimary,
                              ),
                              _SalaryLine(
                                label: 'Absent deduction',
                                value:
                                    '- PKR ${money.format(data.absentDeduction)}',
                                icon: Icons.person_off_outlined,
                                valueColor: data.absentDeduction > 0
                                    ? AppColors.error
                                    : AppColors.textPrimary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE5F5EB), Color(0xFFF1FAF4)],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFB9DDC6)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.success,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: const Icon(
                                  Icons.payments_outlined,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 13),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'NET PAYABLE',
                                      style: AppText.label.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Text(
                                      'Gross PKR ${money.format(gross)}  •  Deductions PKR ${money.format(deductions)}',
                                      style: AppText.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: data.netPay),
                                duration: const Duration(milliseconds: 900),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, child) => Text(
                                  'PKR ${money.format(value)}',
                                  style: AppText.h2.copyWith(
                                    color: data.netPay < 0
                                        ? AppColors.error
                                        : AppColors.success,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F5F2),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_outlined,
                                size: 19,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  'System-generated payroll statement • '
                                  'Get Estimates HR • ${_payPeriodLabel(data.month)}',
                                  style: AppText.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: onDownload,
                              icon: const Icon(
                                Icons.download_rounded,
                                size: 18,
                              ),
                              label: const Text('Download PDF'),
                            ),
                            const SizedBox(width: 10),
                            FilledButton.icon(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: const Text('Done'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _initials(String name) => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();
}

class _MonthBadge extends StatelessWidget {
  const _MonthBadge({required this.month});
  final String month;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.calendar_month_outlined,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 7),
          Text(
            _payPeriodLabel(month),
            style: AppText.label.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceStat extends StatelessWidget {
  const _AttendanceStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 154,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: value),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, animatedValue, child) => Text(
                  '$animatedValue',
                  style: AppText.h3.copyWith(
                    color: color,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                label,
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SalaryLine extends StatelessWidget {
  const _SalaryLine({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: AppText.body)),
          Text(
            value,
            style: AppText.body.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PayslipHeader extends StatelessWidget {
  const _PayslipHeader({
    required this.monthLabel,
    required this.onPrevious,
    required this.onNext,
  });

  final String monthLabel;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0E4F39), Color(0xFF2A785A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24104F3A),
            blurRadius: 24,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: Wrap(
        spacing: 18,
        runSpacing: 16,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 560,
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PAYROLL STATEMENTS',
                        style: AppText.label.copyWith(
                          color: Colors.white70,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Payslips - $monthLabel',
                        style: AppText.h2.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Authentic salary statements generated from attendance, fines, commissions, and HR-approved adjustments.',
                        style: AppText.bodySmall.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: onPrevious,
                  icon: const Icon(Icons.chevron_left_rounded),
                  color: AppColors.primary,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Text(
                    monthLabel,
                    style: AppText.body.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: onNext,
                  icon: const Icon(Icons.chevron_right_rounded),
                  color: AppColors.primary,
                ),
              ],
            ),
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
    required this.breakFine,
    required this.leaveFine,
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
  final double breakFine;
  final double leaveFine;
  final double absentDeduction;
  final double netPay;
}

class _PayslipRow extends StatelessWidget {
  const _PayslipRow({
    required this.data,
    required this.onView,
    required this.onDownload,
  });
  final _PayslipRowData data;
  final VoidCallback onView;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat('#,##0');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onView,
          borderRadius: BorderRadius.circular(16),
          hoverColor: const Color(0xFFF0F8F3),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFCFEFD),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDCE8E1)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: Text(
                    data.name.trim().isEmpty
                        ? '?'
                        : data.name.trim()[0].toUpperCase(),
                    style: AppText.body.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.name,
                        style: AppText.body.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 5,
                        children: [
                          _MiniStat(
                            label: 'Present',
                            value: data.present,
                            color: AppColors.success,
                          ),
                          _MiniStat(
                            label: 'Absent',
                            value: data.absent,
                            color: AppColors.error,
                          ),
                          _MiniStat(
                            label: 'Leave',
                            value: data.leave,
                            color: const Color(0xFFC47A0A),
                          ),
                          _MiniStat(
                            label: 'Late',
                            value: data.late,
                            color: const Color(0xFFE06A1B),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (data.netPay < 0 ? AppColors.error : AppColors.success)
                            .withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'NET PAY',
                        style: AppText.label.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'PKR ${money.format(data.netPay)}',
                        style: AppText.body.copyWith(
                          fontWeight: FontWeight.w900,
                          color: data.netPay < 0
                              ? AppColors.error
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  tooltip: 'Download PDF',
                  onPressed: onDownload,
                  icon: const Icon(Icons.download_rounded, size: 19),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: onView,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('View Slip'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label $value',
        style: AppText.label.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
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
