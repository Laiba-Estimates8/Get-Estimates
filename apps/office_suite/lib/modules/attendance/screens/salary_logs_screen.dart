import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/services/hr_payroll_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/utils/pakistan_calendar.dart';
import 'package:office_suite/utils/salary_calculation.dart';

class SalaryLogsScreen extends StatefulWidget {
  const SalaryLogsScreen({super.key, this.role});

  final String? role;

  @override
  State<SalaryLogsScreen> createState() => _SalaryLogsScreenState();
}

class _SalaryLogsScreenState extends State<SalaryLogsScreen> {
  final HrPayrollService _payrollService = HrPayrollService();
  final ScrollController _tableScrollController = ScrollController();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void dispose() {
    _tableScrollController.dispose();
    super.dispose();
  }

  bool get _canEdit {
    final key = (widget.role ?? '').trim().toLowerCase();
    return key == 'hr' || hasFullOfficeSuiteAccess(key);
  }

  String get _monthKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  DateTime get _startOfMonth => DateTime(_month.year, _month.month, 1);
  DateTime get _endOfMonth =>
      DateTime(_month.year, _month.month + 1, 0, 23, 59, 59);

  bool _isCommissionRole(String role) {
    final key = role.trim().toLowerCase();
    return key == 'mag' ||
        key == 'magmanager' ||
        key == 'salesmanager' ||
        key == 'fse';
  }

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
    int graceMinutes = 15,
  }) {
    final shiftStart = DateTime(
      checkIn.year,
      checkIn.month,
      checkIn.day,
      startHour,
      startMinute,
    ).add(Duration(minutes: graceMinutes));
    return checkIn.isAfter(shiftStart);
  }

  double _num(dynamic value) => (value as num?)?.toDouble() ?? 0;

  String _monthLabel(DateTime dt) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    OfficeSuiteLogger.page(
      'salary_logs_screen_build role=${widget.role ?? ''} monthKey=$_monthKey '
      'range=$_startOfMonth..$_endOfMonth canEdit=$_canEdit',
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
          _HeaderBar(
            month: _month,
            onPrev: () => setState(
              () => _month = DateTime(_month.year, _month.month - 1),
            ),
            onNext: () => setState(
              () => _month = DateTime(_month.year, _month.month + 1),
            ),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: usersStream,
            builder: (context, usersSnap) {
              if (usersSnap.connectionState == ConnectionState.waiting) {
                OfficeSuiteLogger.hr(
                  'SalaryLogsScreen users waiting monthKey=$_monthKey',
                );
                return const _LoadingCard();
              }
              if (usersSnap.hasError) {
                OfficeSuiteLogger.hr(
                  'SalaryLogsScreen users error monthKey=$_monthKey error=${usersSnap.error}',
                );
                return _ErrorCard(message: usersSnap.error.toString());
              }

              final users = usersSnap.data?.docs ?? const [];
              OfficeSuiteLogger.hr(
                'SalaryLogsScreen users snapshot monthKey=$_monthKey docs=${users.length}',
              );
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: attendanceStream,
                builder: (context, attendanceSnap) {
                  if (attendanceSnap.connectionState ==
                      ConnectionState.waiting) {
                    OfficeSuiteLogger.hr(
                      'SalaryLogsScreen attendance waiting monthKey=$_monthKey',
                    );
                    return const _LoadingCard();
                  }
                  if (attendanceSnap.hasError) {
                    OfficeSuiteLogger.hr(
                      'SalaryLogsScreen attendance error monthKey=$_monthKey error=${attendanceSnap.error}',
                    );
                    return _ErrorCard(message: attendanceSnap.error.toString());
                  }

                  final attendanceDocs = attendanceSnap.data?.docs ?? const [];
                  OfficeSuiteLogger.hr(
                    'SalaryLogsScreen attendance snapshot monthKey=$_monthKey docs=${attendanceDocs.length}',
                  );
                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: officeTimingStream,
                    builder: (context, officeSnap) {
                      if (officeSnap.connectionState ==
                          ConnectionState.waiting) {
                        OfficeSuiteLogger.hr(
                          'SalaryLogsScreen officeTiming waiting monthKey=$_monthKey',
                        );
                        return const _LoadingCard();
                      }
                      if (officeSnap.hasError) {
                        OfficeSuiteLogger.hr(
                          'SalaryLogsScreen officeTiming error monthKey=$_monthKey error=${officeSnap.error}',
                        );
                        return _ErrorCard(message: officeSnap.error.toString());
                      }

                      final officeByRole = <String, Map<String, dynamic>>{};
                      for (final d in officeSnap.data?.docs ?? const []) {
                        officeByRole[d.id] = d.data();
                      }
                      OfficeSuiteLogger.hr(
                        'SalaryLogsScreen officeTiming snapshot monthKey=$_monthKey docs=${officeByRole.length}',
                      );

                      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: salaryLogsStream,
                        builder: (context, logsSnap) {
                          if (logsSnap.connectionState ==
                              ConnectionState.waiting) {
                            OfficeSuiteLogger.hr(
                              'SalaryLogsScreen salaryLogs waiting monthKey=$_monthKey',
                            );
                            return const _LoadingCard();
                          }
                          if (logsSnap.hasError) {
                            OfficeSuiteLogger.hr(
                              'SalaryLogsScreen salaryLogs error monthKey=$_monthKey error=${logsSnap.error}',
                            );
                            return _ErrorCard(
                              message: logsSnap.error.toString(),
                            );
                          }

                          final logs = logsSnap.data?.docs ?? const [];
                          OfficeSuiteLogger.hr(
                            'SalaryLogsScreen salaryLogs snapshot monthKey=$_monthKey docs=${logs.length}',
                          );
                          final logsByUserId = <String, Map<String, dynamic>>{};
                          for (final logDoc in logs) {
                            final data = logDoc.data();
                            final userId = (data['userId'] ?? '').toString();
                            if (userId.isNotEmpty) {
                              logsByUserId[userId] = data;
                            }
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

                          final rows =
                              users.where((u) {
                                final data = u.data();
                                return (data['isActive'] as bool?) ?? true;
                              }).toList()..sort((a, b) {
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
                            'SalaryLogsScreen computed rows monthKey=$_monthKey activeUsers=${rows.length} '
                            'attendanceUsers=${attendanceByUser.length} savedLogs=${logsByUserId.length}',
                          );

                          if (rows.isEmpty) {
                            OfficeSuiteLogger.hr(
                              'SalaryLogsScreen empty state monthKey=$_monthKey',
                            );
                            return const Card(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: Text('No active employees found.'),
                              ),
                            );
                          }

                          final moneyFormat = NumberFormat('#,##0');
                          return Container(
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
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                18,
                                18,
                                14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF7FAF8),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: const Color(0xFFDCE9E1),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE6F3EC),
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons
                                                .account_balance_wallet_outlined,
                                            color: AppColors.primary,
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(width: 13),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${_monthLabel(_month)} payroll',
                                                style: AppText.h3.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '${rows.length} active employees • Attendance-linked salary records',
                                                style: AppText.bodySmall
                                                    .copyWith(
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _canEdit
                                                ? const Color(0xFFE8F6EE)
                                                : const Color(0xFFF0F2F3),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: _canEdit
                                                  ? const Color(0xFFCDE8D8)
                                                  : const Color(0xFFE1E5E7),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                _canEdit
                                                    ? Icons
                                                          .verified_user_outlined
                                                    : Icons.visibility_outlined,
                                                size: 16,
                                                color: _canEdit
                                                    ? AppColors.success
                                                    : AppColors.textSecondary,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                _canEdit
                                                    ? 'Payroll editor'
                                                    : 'View only',
                                                style: AppText.label.copyWith(
                                                  color: _canEdit
                                                      ? AppColors.success
                                                      : AppColors.textSecondary,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.swipe_left_alt_rounded,
                                        size: 17,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Scroll to view deductions, net pay, and actions',
                                        style: AppText.bodySmall.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      return Scrollbar(
                                        controller: _tableScrollController,
                                        thumbVisibility: true,
                                        trackVisibility: true,
                                        scrollbarOrientation:
                                            ScrollbarOrientation.bottom,
                                        child: SingleChildScrollView(
                                          controller: _tableScrollController,
                                          scrollDirection: Axis.horizontal,
                                          padding: const EdgeInsets.only(
                                            bottom: 14,
                                          ),
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              minWidth: constraints.maxWidth,
                                            ),
                                            child: DataTable(
                                              headingRowHeight: 48,
                                              dataRowMinHeight: 62,
                                              dataRowMaxHeight: 68,
                                              columnSpacing: 28,
                                              horizontalMargin: 16,
                                              headingRowColor:
                                                  WidgetStateProperty.all(
                                                    const Color(0xFF104F3A),
                                                  ),
                                              headingTextStyle: AppText.label
                                                  .copyWith(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                              dividerThickness: 0.7,
                                              border: TableBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                top: const BorderSide(
                                                  color: Color(0xFF104F3A),
                                                  width: 1.2,
                                                ),
                                                horizontalInside:
                                                    const BorderSide(
                                                      color: Color(0xFFE1EBE5),
                                                      width: 1,
                                                    ),
                                                verticalInside:
                                                    const BorderSide(
                                                      color: Color(0xFFE8EFEA),
                                                      width: 0.8,
                                                    ),
                                                bottom: const BorderSide(
                                                  color: Color(0xFFD5E4DB),
                                                ),
                                                left: const BorderSide(
                                                  color: Color(0xFFD5E4DB),
                                                ),
                                                right: const BorderSide(
                                                  color: Color(0xFFD5E4DB),
                                                ),
                                              ),
                                              columns: const [
                                                DataColumn(
                                                  label: Text('Employee'),
                                                ),
                                                DataColumn(label: Text('Role')),
                                                DataColumn(
                                                  label: Text('Present'),
                                                ),
                                                DataColumn(
                                                  label: Text('Absent'),
                                                ),
                                                DataColumn(label: Text('Late')),
                                                DataColumn(
                                                  label: Text('Salary'),
                                                ),
                                                DataColumn(
                                                  label: Text('Commission'),
                                                ),
                                                DataColumn(
                                                  label: Text('Late Fine'),
                                                ),
                                                DataColumn(
                                                  label: Text('Break Fine'),
                                                ),
                                                DataColumn(
                                                  label: Text('Leave Fine'),
                                                ),
                                                DataColumn(
                                                  label: Text(
                                                    'Absent Deduction',
                                                  ),
                                                ),
                                                DataColumn(label: Text('Net')),
                                                DataColumn(
                                                  label: Text('Action'),
                                                ),
                                              ],
                                              rows: rows.map((u) {
                                                final user = u.data();
                                                final userId = u.id;
                                                final role =
                                                    (user['role'] ?? '')
                                                        .toString();
                                                final roleTiming =
                                                    officeByRole[_roleKey(
                                                      role,
                                                    )] ??
                                                    const {};
                                                final startHour =
                                                    (roleTiming['startHour']
                                                            as num?)
                                                        ?.toInt() ??
                                                    9;
                                                final startMinute =
                                                    (roleTiming['startMinute']
                                                            as num?)
                                                        ?.toInt() ??
                                                    0;
                                                final graceMinutes =
                                                    (roleTiming['graceMinutes']
                                                            as num?)
                                                        ?.toInt() ??
                                                    (roleTiming['lateGraceMinutes']
                                                            as num?)
                                                        ?.toInt() ??
                                                    15;
                                                final lateFeePerDay =
                                                    (roleTiming['lateFeePerDay']
                                                            as num?)
                                                        ?.toDouble() ??
                                                    100.0;
                                                final canHaveCommission =
                                                    _isCommissionRole(role);
                                                final joined =
                                                    joiningDateFromUser(user);
                                                final attendance =
                                                    attendanceByUser[userId] ??
                                                    const [];

                                                var presentCount = 0;
                                                var absentCount = 0;
                                                var lateCount = 0;
                                                var recordedLateFine = 0.0;
                                                var recordedBreakFine = 0.0;
                                                for (final item in attendance) {
                                                  final status =
                                                      (item['status'] ?? '')
                                                          .toString();
                                                  final ts =
                                                      item['checkIn']
                                                          as Timestamp?;
                                                  final checkIn = ts?.toDate();
                                                  if (checkIn == null) continue;
                                                  if (!countsForPayrollDay(
                                                    checkIn,
                                                    joined,
                                                  )) {
                                                    continue;
                                                  }
                                                  recordedLateFine += _num(
                                                    item['lateArrivalFineAmount'],
                                                  );
                                                  recordedBreakFine += _num(
                                                    item['breakFineAmount'],
                                                  );
                                                  if (status ==
                                                          AttendanceStatus
                                                              .present ||
                                                      status ==
                                                          AttendanceStatus
                                                              .onDuty) {
                                                    presentCount++;
                                                    if (_isLate(
                                                      checkIn,
                                                      startHour: startHour,
                                                      startMinute: startMinute,
                                                      graceMinutes:
                                                          graceMinutes,
                                                    )) {
                                                      lateCount++;
                                                    }
                                                  } else if (status ==
                                                      AttendanceStatus.absent) {
                                                    absentCount++;
                                                  }
                                                }

                                                final log =
                                                    logsByUserId[userId] ??
                                                    const {};
                                                final salary =
                                                    resolvedMonthlySalary(
                                                      user: user,
                                                      log: log,
                                                      month: _month,
                                                      parseNum: _num,
                                                    );
                                                final commission =
                                                    canHaveCommission
                                                    ? _num(log['commission'])
                                                    : 0.0;
                                                final lateFee =
                                                    log.containsKey('lateFee')
                                                    ? _num(log['lateFee'])
                                                    : recordedLateFine > 0
                                                    ? recordedLateFine
                                                    : lateCount * lateFeePerDay;
                                                final leaveFine = _num(
                                                  log['leaveFine'],
                                                );
                                                final breakFine =
                                                    log.containsKey('breakFine')
                                                    ? _num(log['breakFine'])
                                                    : recordedBreakFine;
                                                final absentDeduction =
                                                    resolvedAbsentDeduction(
                                                      log: log,
                                                      monthlySalary: salary,
                                                      absentCount: absentCount,
                                                      month: _month,
                                                      joined: joined,
                                                      parseNum: _num,
                                                      hasSavedOverride:
                                                          _num(
                                                            log['absentDeduction'],
                                                          ) >
                                                          0,
                                                    );
                                                final netPay =
                                                    salary +
                                                    commission -
                                                    lateFee -
                                                    breakFine -
                                                    leaveFine -
                                                    absentDeduction;

                                                final name =
                                                    (user['name'] ??
                                                            user['fullName'] ??
                                                            'Unknown')
                                                        .toString();

                                                return DataRow(
                                                  color:
                                                      WidgetStateProperty.resolveWith(
                                                        (states) {
                                                          if (states.contains(
                                                            WidgetState.hovered,
                                                          )) {
                                                            return const Color(
                                                              0xFFF0F8F3,
                                                            );
                                                          }
                                                          return Colors.white;
                                                        },
                                                      ),
                                                  cells: [
                                                    DataCell(
                                                      _EmployeeTableCell(
                                                        name: name,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _RoleBadge(
                                                        role: role.isEmpty
                                                            ? '-'
                                                            : role,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _CountBadge(
                                                        value: presentCount,
                                                        color:
                                                            AppColors.success,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _CountBadge(
                                                        value: absentCount,
                                                        color: absentCount > 0
                                                            ? AppColors.error
                                                            : AppColors
                                                                  .textSecondary,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _CountBadge(
                                                        value: lateCount,
                                                        color: lateCount > 0
                                                            ? const Color(
                                                                0xFFE06A1B,
                                                              )
                                                            : AppColors
                                                                  .textSecondary,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _MoneyCell(
                                                        value: salary,
                                                        formatter: moneyFormat,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _MoneyCell(
                                                        value: commission,
                                                        formatter: moneyFormat,
                                                        unavailable:
                                                            !canHaveCommission,
                                                        positive:
                                                            canHaveCommission &&
                                                            commission > 0,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _MoneyCell(
                                                        value: lateFee,
                                                        formatter: moneyFormat,
                                                        negative: lateFee > 0,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _MoneyCell(
                                                        value: breakFine,
                                                        formatter: moneyFormat,
                                                        negative: breakFine > 0,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _MoneyCell(
                                                        value: leaveFine,
                                                        formatter: moneyFormat,
                                                        negative: leaveFine > 0,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _MoneyCell(
                                                        value: absentDeduction,
                                                        formatter: moneyFormat,
                                                        negative:
                                                            absentDeduction > 0,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _MoneyCell(
                                                        value: netPay,
                                                        formatter: moneyFormat,
                                                        emphasize: true,
                                                        negative: netPay < 0,
                                                        positive: netPay > 0,
                                                      ),
                                                    ),
                                                    DataCell(
                                                      _canEdit
                                                          ? IconButton.filledTonal(
                                                              tooltip:
                                                                  'Edit payroll',
                                                              style: IconButton.styleFrom(
                                                                backgroundColor:
                                                                    AppColors
                                                                        .primary
                                                                        .withValues(
                                                                          alpha:
                                                                              0.1,
                                                                        ),
                                                                foregroundColor:
                                                                    AppColors
                                                                        .primary,
                                                              ),
                                                              icon: const Icon(
                                                                Icons
                                                                    .edit_rounded,
                                                                size: 19,
                                                              ),
                                                              onPressed: () => _openEditDialog(
                                                                userId: userId,
                                                                userName: name,
                                                                monthKey:
                                                                    _monthKey,
                                                                role: role,
                                                                salary: salary,
                                                                commission:
                                                                    commission,
                                                                lateFee:
                                                                    lateFee,
                                                                breakFine:
                                                                    breakFine,
                                                                leaveFine:
                                                                    leaveFine,
                                                                absentDeduction:
                                                                    absentDeduction,
                                                                canEditCommission:
                                                                    canHaveCommission,
                                                                attendanceForMonth:
                                                                    attendance,
                                                              ),
                                                            )
                                                          : const SizedBox.shrink(),
                                                    ),
                                                  ],
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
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

  Future<void> _openEditDialog({
    required String userId,
    required String userName,
    required String monthKey,
    required String role,
    required double salary,
    required double commission,
    required double lateFee,
    required double breakFine,
    required double leaveFine,
    required double absentDeduction,
    required bool canEditCommission,
    required List<Map<String, dynamic>> attendanceForMonth,
  }) async {
    OfficeSuiteLogger.hr(
      'SalaryLogsScreen openEditDialog userId=$userId userName=$userName monthKey=$monthKey role=$role '
      'attendanceItems=${attendanceForMonth.length} canEditCommission=$canEditCommission',
    );
    final salaryCtrl = TextEditingController(text: salary.toStringAsFixed(0));
    final commissionCtrl = TextEditingController(
      text: commission.toStringAsFixed(0),
    );
    final lateFeeCtrl = TextEditingController(text: lateFee.toStringAsFixed(0));
    final breakFineCtrl = TextEditingController(
      text: breakFine.toStringAsFixed(0),
    );
    final leaveFineCtrl = TextEditingController(
      text: leaveFine.toStringAsFixed(0),
    );
    final absentCtrl = TextEditingController(
      text: absentDeduction.toStringAsFixed(0),
    );
    final formKey = GlobalKey<FormState>();
    final monthDays = DateTime(_month.year, _month.month + 1, 0).day;
    final originalDayStatus = <int, String>{};
    final sortedAttendance = [...attendanceForMonth];
    sortedAttendance.sort((a, b) {
      final aTs = (a['checkIn'] as Timestamp?)?.toDate();
      final bTs = (b['checkIn'] as Timestamp?)?.toDate();
      if (aTs == null || bTs == null) return 0;
      return aTs.compareTo(bTs);
    });
    for (final item in sortedAttendance) {
      final ts = item['checkIn'] as Timestamp?;
      final dt = ts?.toDate();
      if (dt == null) continue;
      if (dt.year != _month.year || dt.month != _month.month) continue;
      final statusRaw = (item['status'] ?? '').toString();
      final normalized = _normalizeAttendanceStatus(statusRaw);
      if (normalized != null) {
        originalDayStatus[dt.day] = normalized;
      }
    }
    final editedDayStatus = <int, String>{...originalDayStatus};
    final pendingUpdates = <int, String>{};

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> pickStatusForDay(int day) async {
              final selected = await showModalBottomSheet<String>(
                context: ctx,
                builder: (bottomCtx) {
                  return SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Set attendance for ${day.toString().padLeft(2, '0')}/${_month.month.toString().padLeft(2, '0')}/${_month.year}',
                            style: AppText.body.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children:
                                const [
                                  _AttendanceStatusOption(
                                    status: AttendanceStatus.present,
                                    label: 'Present',
                                    color: Color(0xFF2E7D32),
                                  ),
                                  _AttendanceStatusOption(
                                    status: AttendanceStatus.absent,
                                    label: 'Absent',
                                    color: Color(0xFFC62828),
                                  ),
                                  _AttendanceStatusOption(
                                    status: AttendanceStatus.leave,
                                    label: 'Leave',
                                    color: Color(0xFF1565C0),
                                  ),
                                ].map((o) {
                                  return ActionChip(
                                    avatar: CircleAvatar(
                                      radius: 6,
                                      backgroundColor: o.color,
                                    ),
                                    label: Text(o.label),
                                    onPressed: () =>
                                        Navigator.of(bottomCtx).pop(o.status),
                                  );
                                }).toList(),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
              if (selected == null) return;
              setDialogState(() {
                editedDayStatus[day] = selected;
                final original = originalDayStatus[day];
                if (original == selected) {
                  pendingUpdates.remove(day);
                } else {
                  pendingUpdates[day] = selected;
                }
              });
            }

            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              builder: (context, value, child) => Transform.scale(
                scale: 0.92 + (0.08 * value),
                child: Opacity(opacity: value.clamp(0, 1), child: child),
              ),
              child: AlertDialog(
                backgroundColor: const Color(0xFFF7FAF8),
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: Color(0xFFDCE8E1)),
                ),
                titlePadding: EdgeInsets.zero,
                contentPadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
                actionsPadding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                title: Container(
                  padding: const EdgeInsets.fromLTRB(22, 18, 18, 18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF123C32), Color(0xFF2F765F)],
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Edit salary record',
                              style: AppText.h3.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$userName  •  ${_monthLabel(_month)}',
                              style: AppText.bodySmall.copyWith(
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: IconButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                        ),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                content: SizedBox(
                  width: 620,
                  child: Form(
                    key: formKey,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Earnings and deductions',
                                style: AppText.body.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _numField(controller: salaryCtrl, label: 'Salary'),
                          const SizedBox(height: 10),
                          if (canEditCommission) ...[
                            _numField(
                              controller: commissionCtrl,
                              label: 'Commission',
                            ),
                            const SizedBox(height: 10),
                          ],
                          _numField(
                            controller: lateFeeCtrl,
                            label: 'Late Fees',
                          ),
                          const SizedBox(height: 10),
                          _numField(
                            controller: breakFineCtrl,
                            label: 'Break Fine',
                          ),
                          const SizedBox(height: 10),
                          _numField(
                            controller: leaveFineCtrl,
                            label: 'Leave Fine',
                          ),
                          const SizedBox(height: 10),
                          _numField(
                            controller: absentCtrl,
                            label: 'Absent Deduction',
                          ),
                          const SizedBox(height: 20),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFDCE8E1),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x09123C32),
                                  blurRadius: 18,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEAF5F0),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.calendar_month_rounded,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Monthly attendance',
                                        style: AppText.body.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF0F5F2),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${pendingUpdates.length} changes',
                                        style: AppText.label.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _monthLabel(_month),
                                      style: AppText.bodySmall.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      'Tap any date to change status',
                                      style: AppText.label.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 7,
                                        childAspectRatio: 1.18,
                                        crossAxisSpacing: 7,
                                        mainAxisSpacing: 7,
                                      ),
                                  itemCount: monthDays,
                                  itemBuilder: (context, i) {
                                    final day = i + 1;
                                    final date = DateTime(
                                      _month.year,
                                      _month.month,
                                      day,
                                    );
                                    final isOffDay =
                                        PakistanCalendar.isOfficialOffDay(date);
                                    final st = editedDayStatus[day];
                                    final bg = isOffDay
                                        ? const Color(
                                            0xFF9E9E9E,
                                          ).withValues(alpha: 0.25)
                                        : switch (st) {
                                            AttendanceStatus.present =>
                                              const Color(
                                                0xFF2E7D32,
                                              ).withValues(alpha: 0.2),
                                            AttendanceStatus.absent =>
                                              const Color(
                                                0xFFC62828,
                                              ).withValues(alpha: 0.2),
                                            AttendanceStatus.leave =>
                                              const Color(
                                                0xFF1565C0,
                                              ).withValues(alpha: 0.2),
                                            _ => AppColors.surface,
                                          };
                                    final border = isOffDay
                                        ? const Color(0xFF9E9E9E)
                                        : switch (st) {
                                            AttendanceStatus.present =>
                                              const Color(0xFF2E7D32),
                                            AttendanceStatus.absent =>
                                              const Color(0xFFC62828),
                                            AttendanceStatus.leave =>
                                              const Color(0xFF1565C0),
                                            _ => AppColors.border,
                                          };
                                    final text = isOffDay
                                        ? const Color(0xFF616161)
                                        : switch (st) {
                                            AttendanceStatus.present =>
                                              const Color(0xFF2E7D32),
                                            AttendanceStatus.absent =>
                                              const Color(0xFFC62828),
                                            AttendanceStatus.leave =>
                                              const Color(0xFF1565C0),
                                            _ => AppColors.textSecondary,
                                          };
                                    return InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: isOffDay
                                          ? null
                                          : () => pickStatusForDay(day),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: bg,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(color: border),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '$day',
                                          style: AppText.bodySmall.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: text,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 4,
                                  children: const [
                                    _LegendItem(
                                      label: 'Off Day',
                                      color: Color(0xFF9E9E9E),
                                    ),
                                    _LegendItem(
                                      label: 'Present',
                                      color: Color(0xFF2E7D32),
                                    ),
                                    _LegendItem(
                                      label: 'Absent',
                                      color: Color(0xFFC62828),
                                    ),
                                    _LegendItem(
                                      label: 'Leave',
                                      color: Color(0xFF1565C0),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Sundays and Pakistan national holidays are marked as Off Day (grey).',
                                  style: AppText.label.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                  FilledButton.icon(
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final s = double.tryParse(salaryCtrl.text.trim()) ?? 0;
                      final c =
                          double.tryParse(commissionCtrl.text.trim()) ?? 0;
                      final l = double.tryParse(lateFeeCtrl.text.trim()) ?? 0;
                      final breakAmount =
                          double.tryParse(breakFineCtrl.text.trim()) ?? 0;
                      final leave =
                          double.tryParse(leaveFineCtrl.text.trim()) ?? 0;
                      final a = double.tryParse(absentCtrl.text.trim()) ?? 0;
                      final traceId = OfficeSuiteLogger.ensureTraceId('salary');
                      OfficeSuiteLogger.uiAction(
                        'salary_log_save_tap',
                        feature: 'hr',
                        route: '/salary-logs',
                        uid: userId,
                        fields: <String, Object?>{
                          'monthKey': monthKey,
                          'pendingAttendanceUpdates': pendingUpdates.length,
                          'traceId': traceId,
                        },
                      );
                      OfficeSuiteLogger.hr(
                        'SalaryLogsScreen save start userId=$userId monthKey=$monthKey '
                        'salary=$s commission=${canEditCommission ? c : 0} lateFee=$l breakFine=$breakAmount leaveFine=$leave absentDeduction=$a '
                        'pendingAttendanceUpdates=${pendingUpdates.length}',
                        fields: <String, Object?>{'traceId': traceId},
                      );

                      try {
                        await _payrollService.saveSalaryLog(
                          userId: userId,
                          role: role,
                          monthKey: monthKey,
                          salary: s,
                          commission: canEditCommission ? c : 0,
                          lateFee: l,
                          breakFine: breakAmount,
                          leaveFine: leave,
                          absentDeduction: a,
                          traceId: traceId,
                        );

                        for (final entry in pendingUpdates.entries) {
                          final date = DateTime(
                            _month.year,
                            _month.month,
                            entry.key,
                          );
                          OfficeSuiteLogger.hr(
                            'SalaryLogsScreen attendance patch userId=$userId monthKey=$monthKey '
                            'day=${entry.key} status=${entry.value}',
                            fields: <String, Object?>{'traceId': traceId},
                          );
                          await _payrollService.upsertAttendanceByDate(
                            userId: userId,
                            roleKey: _roleKey(role),
                            date: date,
                            status: entry.value,
                            traceId: traceId,
                          );
                        }
                      } catch (error, stackTrace) {
                        OfficeSuiteLogger.hr(
                          'SalaryLogsScreen save error userId=$userId monthKey=$monthKey error=$error',
                          fields: <String, Object?>{'traceId': traceId},
                        );
                        OfficeSuiteLogger.firestore(
                          'SalaryLogsScreen save stack userId=$userId monthKey=$monthKey stack=$stackTrace',
                          fields: <String, Object?>{'traceId': traceId},
                        );
                        rethrow;
                      }
                      OfficeSuiteLogger.hr(
                        'SalaryLogsScreen save success userId=$userId monthKey=$monthKey '
                        'pendingAttendanceUpdates=${pendingUpdates.length}',
                        fields: <String, Object?>{'traceId': traceId},
                      );

                      if (!ctx.mounted || !mounted) return;
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Salary log and attendance updated'),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 14,
                      ),
                    ),
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Save changes'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _numField({
    required TextEditingController controller,
    required String label,
  }) {
    final isDeduction =
        label.toLowerCase().contains('fee') ||
        label.toLowerCase().contains('fine') ||
        label.toLowerCase().contains('deduction');
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(
          isDeduction
              ? Icons.remove_circle_outline_rounded
              : Icons.add_circle_outline_rounded,
          size: 19,
          color: isDeduction ? AppColors.error : AppColors.primary,
        ),
        prefixText: 'PKR  ',
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCE8E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCE8E1)),
        ),
      ),
      validator: (v) {
        if ((v ?? '').trim().isEmpty) return 'Required';
        final parsed = double.tryParse(v!.trim());
        if (parsed == null || parsed < 0) return 'Enter valid amount';
        return null;
      },
    );
  }

  String? _normalizeAttendanceStatus(String raw) {
    final s = raw.trim().toLowerCase();
    if (s == AttendanceStatus.present.toLowerCase() ||
        s == AttendanceStatus.onDuty.toLowerCase()) {
      return AttendanceStatus.present;
    }
    if (s == AttendanceStatus.absent.toLowerCase()) {
      return AttendanceStatus.absent;
    }
    if (s == AttendanceStatus.leave.toLowerCase()) {
      return AttendanceStatus.leave;
    }
    return null;
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.label, required this.color});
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

class _AttendanceStatusOption {
  const _AttendanceStatusOption({
    required this.status,
    required this.label,
    required this.color,
  });

  final String status;
  final String label;
  final Color color;
}

class _EmployeeTableCell extends StatelessWidget {
  const _EmployeeTableCell({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return SizedBox(
      width: 150,
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            child: Text(
              initial,
              style: AppText.label.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});
  final String role;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4F2),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFDCE7E1)),
      ),
      child: Text(
        role,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.label.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.value, required this.color});
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        '$value',
        style: AppText.label.copyWith(
          color: color,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _MoneyCell extends StatelessWidget {
  const _MoneyCell({
    required this.value,
    required this.formatter,
    this.unavailable = false,
    this.positive = false,
    this.negative = false,
    this.emphasize = false,
  });

  final double value;
  final NumberFormat formatter;
  final bool unavailable;
  final bool positive;
  final bool negative;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final color = negative
        ? AppColors.error
        : positive
        ? AppColors.success
        : AppColors.textPrimary;
    if (unavailable) {
      return Text(
        'Not applicable',
        style: AppText.label.copyWith(color: AppColors.textHint),
      );
    }
    return Text(
      'PKR ${formatter.format(value)}',
      style: AppText.bodySmall.copyWith(
        color: color,
        fontWeight: emphasize ? FontWeight.w900 : FontWeight.w700,
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar({
    required this.month,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0E4F39), Color(0xFF2B765A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24104F3A),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.payments_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Salary Logs',
                  style: AppText.h2.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Attendance-linked payroll management',
                  style: AppText.bodySmall.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_left_rounded),
                  color: AppColors.primary,
                  onPressed: onPrev,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${_months[month.month - 1]} ${month.year}',
                        style: AppText.body.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_right_rounded),
                  color: AppColors.primary,
                  onPressed: onNext,
                ),
              ],
            ),
          ),
        ],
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
        child: Text('Failed to load salary logs: $message'),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
        ),
      ),
    );
  }
}
