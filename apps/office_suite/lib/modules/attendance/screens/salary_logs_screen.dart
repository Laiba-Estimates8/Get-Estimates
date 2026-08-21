import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart' hide Border, TextSpan;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/services/hr_payroll_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/utils/payroll_attendance_backend.dart';
import 'package:office_suite/utils/pakistan_calendar.dart';
import 'package:office_suite/utils/payroll_attendance_metrics.dart';
import 'package:office_suite/utils/fbr_salary_tax.dart';
import 'package:office_suite/utils/salary_calculation.dart';

class SalaryLogsScreen extends StatefulWidget {
  const SalaryLogsScreen({super.key, this.role});

  final String? role;

  @override
  State<SalaryLogsScreen> createState() => _SalaryLogsScreenState();
}

class _SalaryLogsScreenState extends State<SalaryLogsScreen>
    with TickerProviderStateMixin {
  final HrPayrollService _payrollService = HrPayrollService();
  final ScrollController _tableScrollController = ScrollController();
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _exportingExcel = false;
  final Set<String> _selectedSalaryUserIds = <String>{};

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..forward();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    _tableScrollController.dispose();
    super.dispose();
  }

  bool get _canEdit {
    final key = (widget.role ?? '').trim().toLowerCase();
    return key == 'hr' || hasFullOfficeSuiteAccess(key);
  }

  bool get _canApplyTamperedDataFine {
    final key = (widget.role ?? '').trim().toLowerCase().replaceAll(' ', '');
    return key == 'admin' ||
        key == 'hr' ||
        key == 'superadmin' ||
        key == 'cto' ||
        hasFullOfficeSuiteAccess(key);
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

  double _num(dynamic value) => (value as num?)?.toDouble() ?? 0;

  static const double _tamperedDataFineAmount = 5000;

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

  String _profileText(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value == null) continue;
      final text = value.toString().trim();
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  List<_SalaryExcelRow> _buildSalaryExcelRows({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
    required Map<String, List<Map<String, dynamic>>> attendanceByUser,
    required Map<String, Map<String, dynamic>> logsByUserId,
    required Map<String, Map<String, dynamic>> officeByRole,
  }) {
    return users.map((u) {
      final user = u.data();
      final userId = u.id;
      final role = (user['role'] ?? '').toString();
      final roleTiming = officeByRole[_roleKey(role)] ?? const {};
      final canHaveCommission = _isCommissionRole(role);
      final joined = joiningDateFromUser(user);
      final attendance = attendanceByUser[userId] ?? const [];
      final attendanceMetrics = calculatePayrollAttendanceMetrics(
        month: _month,
        user: user,
        attendance: attendance,
        roleTiming: roleTiming,
        parseNum: _num,
      );

      final log = logsByUserId[userId] ?? const {};
      final salary = resolvedMonthlySalary(
        user: user,
        log: log,
        month: _month,
        parseNum: _num,
        hasSavedOverride: log['salaryManualOverride'] == true,
      );
      final commission = canHaveCommission ? _num(log['commission']) : 0.0;
      final lateFee = log.containsKey('lateFee')
          ? _num(log['lateFee'])
          : resolvedLateFine(lateCount: attendanceMetrics.late);
      final leaveFine = _num(log['leaveFine']);
      final breakFine = log.containsKey('breakFine')
          ? _num(log['breakFine'])
          : attendanceMetrics.recordedBreakFine;
      final absentDeduction = resolvedAbsentDeduction(
        log: log,
        monthlySalary: salary,
        absentCount: attendanceMetrics.absent,
        month: _month,
        joined: joined,
        parseNum: _num,
        hasSavedOverride: log['absentDeductionManualOverride'] == true,
      );
      final totalFine = lateFee + breakFine + leaveFine;
      final expectedLateFine = resolvedLateFine(
        lateCount: attendanceMetrics.late,
      );
      final hasMissingLateFine =
          attendanceMetrics.late > 0 && lateFee < expectedLateFine;
      final hasMissingBreakFine =
          attendanceMetrics.breakLate > 0 && breakFine <= 0;
      final hasTamperedRisk = hasMissingLateFine || hasMissingBreakFine;
      final savedTamperedFine = _num(log['tamperedDataFine']);
      final tamperedDataFine = savedTamperedFine > 0 ? savedTamperedFine : 0.0;
      final incomeTax = monthlySalariedIncomeTax(salary + commission);
      final netPay =
          salary +
          commission -
          totalFine -
          absentDeduction -
          tamperedDataFine -
          incomeTax;

      return _SalaryExcelRow(
        userId: userId,
        employeeName: (user['name'] ?? user['fullName'] ?? 'Unknown')
            .toString(),
        employeeId: (user['employeeId'] ?? userId).toString(),
        late: attendanceMetrics.late,
        absent: attendanceMetrics.absent,
        attendance: attendanceMetrics.present,
        baseSalary: salary,
        lateFine: lateFee,
        breakFine: breakFine,
        leaveFine: leaveFine,
        deduction: absentDeduction,
        department: _salaryRoleDisplayLabel(role),
        cnic:
            (user['cnic'] ??
                    user['cnicNumber'] ??
                    user['nationalId'] ??
                    user['nic'] ??
                    '')
                .toString(),
        bankName: _profileText(user, const ['bankName', 'bank', 'bankTitle']),
        accountNumber: _profileText(user, const [
          'accountNumber',
          'accountNo',
          'iban',
        ]),
        tamperedDataFine: tamperedDataFine,
        incomeTax: incomeTax,
        tamperedDataRisk: hasTamperedRisk,
        netPay: netPay,
      );
    }).toList();
  }

  // ignore: unused_element
  Future<void> _downloadSalaryExcel(List<_SalaryExcelRow> rows) async {
    if (_exportingExcel) return;
    setState(() => _exportingExcel = true);
    try {
      final excel = Excel.createExcel();
      excel.rename('Sheet1', 'Salary Report');
      final sheet = excel['Salary Report'];
      sheet.setColumnWidth(0, 22);
      sheet.setColumnWidth(1, 26);
      sheet.setColumnWidth(2, 36);
      sheet.setColumnWidth(3, 20);
      sheet.setColumnWidth(4, 24);
      sheet.setColumnWidth(5, 24);
      sheet.setColumnWidth(6, 10);
      sheet.setColumnWidth(7, 10);
      sheet.setColumnWidth(8, 13);
      sheet.setColumnWidth(9, 15);
      sheet.setColumnWidth(10, 15);
      sheet.setColumnWidth(11, 16);
      sheet.setColumnWidth(12, 15);
      sheet.setColumnWidth(13, 18);
      sheet.setColumnWidth(14, 30);
      sheet.setColumnWidth(15, 18);
      sheet.setColumnWidth(16, 15);
      sheet.setRowHeight(0, 28);
      sheet.setRowHeight(1, 24);
      sheet.setRowHeight(2, 24);
      sheet.setRowHeight(3, 23);
      sheet.setRowHeight(5, 24);
      sheet.setRowHeight(6, 30);
      sheet.setRowHeight(8, 26);
      sheet.setRowHeight(9, 26);

      final logoStyle = CellStyle(
        bold: true,
        fontSize: 13,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF0D4635'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final brandStyle = CellStyle(
        bold: true,
        fontSize: 20,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF0D4635'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final periodStyle = CellStyle(
        bold: true,
        fontSize: 13,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF2B765C'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final subtitleStyle = CellStyle(
        bold: true,
        fontSize: 12,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
      );
      final metaLabelStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF54657A'.excelColor,
        backgroundColorHex: 'FFF7FAF8'.excelColor,
      );
      final metaValueStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF10241D'.excelColor,
        backgroundColorHex: 'FFF7FAF8'.excelColor,
      );
      final summaryLabelStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF4F6459'.excelColor,
        backgroundColorHex: 'FFF7FAF8'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final summaryValueStyle = CellStyle(
        bold: true,
        fontSize: 15,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final sectionStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFFFFFFF'.excelColor,
        verticalAlign: VerticalAlign.Center,
      );
      final headerStyle = CellStyle(
        bold: true,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF155A46'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final textStyle = CellStyle(
        fontColorHex: 'FF10241D'.excelColor,
        verticalAlign: VerticalAlign.Center,
      );
      final numberStyle = CellStyle(
        fontColorHex: 'FF10241D'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final moneyStyle = CellStyle(
        fontColorHex: 'FF10241D'.excelColor,
        horizontalAlign: HorizontalAlign.Right,
        verticalAlign: VerticalAlign.Center,
      );
      final totalStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        verticalAlign: VerticalAlign.Center,
      );
      final totalMoneyStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        horizontalAlign: HorizontalAlign.Right,
        verticalAlign: VerticalAlign.Center,
      );
      final legacyWorkbookStyles = <CellStyle>[
        logoStyle,
        brandStyle,
        periodStyle,
        summaryLabelStyle,
        summaryValueStyle,
        sectionStyle,
      ];
      if (legacyWorkbookStyles.isEmpty) return;

      sheet.appendRow([
        TextCellValue('Complete Salary Report â€¢ ${_monthLabel(_month)}'),
      ]);
      sheet.merge(CellIndex.indexByString('A2'), CellIndex.indexByString('Q2'));
      sheet.setMergedCellStyle(CellIndex.indexByString('A2'), subtitleStyle);
      sheet.appendRow([
        TextCellValue('Generated By'),
        TextCellValue('Office Suite'),
        TextCellValue('Generated At'),
        TextCellValue(
          DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
        ),
        TextCellValue('Employees'),
        IntCellValue(rows.length),
      ]);
      sheet.appendRow([]);
      sheet.appendRow([
        TextCellValue('Employee ID'),
        TextCellValue('Employee Name'),
        TextCellValue('Department'),
        TextCellValue('CNIC'),
        TextCellValue('Bank Name'),
        TextCellValue('Account Number'),
        TextCellValue('Late'),
        TextCellValue('Absent'),
        TextCellValue('Attendance'),
        TextCellValue('Base Salary'),
        TextCellValue('Late Fine'),
        TextCellValue('Break Fine'),
        TextCellValue('Leave Fine'),
        TextCellValue('Absent Deduction'),
        TextCellValue('Tampered Data Fine (HR/CTO/Admin)'),
        TextCellValue('Total Deductions'),
        TextCellValue('Net Pay'),
      ]);
      _styleCells(sheet, 2, [0, 2, 4], metaLabelStyle);
      _styleCells(sheet, 2, [1, 3, 5], metaValueStyle);
      _styleRow(sheet, 4, 0, 16, headerStyle);

      for (final row in rows) {
        sheet.appendRow([
          TextCellValue(row.employeeId),
          TextCellValue(row.employeeName),
          TextCellValue(row.department),
          TextCellValue(row.cnic.isEmpty ? '-' : row.cnic),
          TextCellValue(row.bankName.isEmpty ? '-' : row.bankName),
          TextCellValue(row.accountNumber.isEmpty ? '-' : row.accountNumber),
          IntCellValue(row.late),
          IntCellValue(row.absent),
          IntCellValue(row.attendance),
          IntCellValue(row.baseSalary.round()),
          IntCellValue(row.lateFine.round()),
          IntCellValue(row.breakFine.round()),
          IntCellValue(row.leaveFine.round()),
          IntCellValue(row.deduction.round()),
          IntCellValue(row.tamperedDataFine.round()),
          IntCellValue(row.totalDeductions.round()),
          IntCellValue(row.netPay.round()),
        ]);
      }
      for (var rowIndex = 5; rowIndex < rows.length + 5; rowIndex++) {
        _styleCells(sheet, rowIndex, [0, 1, 2, 3, 4, 5], textStyle);
        _styleCells(sheet, rowIndex, [6, 7, 8], numberStyle);
        _styleCells(sheet, rowIndex, [
          9,
          10,
          11,
          12,
          13,
          14,
          15,
          16,
        ], moneyStyle);
      }

      final totalBaseSalary = rows.fold<double>(
        0,
        (total, row) => total + row.baseSalary,
      );
      final totalLateFine = rows.fold<double>(
        0,
        (total, row) => total + row.lateFine,
      );
      final totalBreakFine = rows.fold<double>(
        0,
        (total, row) => total + row.breakFine,
      );
      final totalLeaveFine = rows.fold<double>(
        0,
        (total, row) => total + row.leaveFine,
      );
      final totalDeduction = rows.fold<double>(
        0,
        (total, row) => total + row.deduction,
      );
      final totalTamperedDataFine = rows.fold<double>(
        0,
        (total, row) => total + row.tamperedDataFine,
      );
      final totalNetPay = rows.fold<double>(
        0,
        (total, row) => total + row.netPay,
      );
      final totalDeductions = rows.fold<double>(
        0,
        (total, row) => total + row.totalDeductions,
      );
      sheet.appendRow([]);
      final totalRowIndex = rows.length + 6;
      sheet.appendRow([
        TextCellValue('TOTAL'),
        TextCellValue('${rows.length} employees'),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        IntCellValue(totalBaseSalary.round()),
        IntCellValue(totalLateFine.round()),
        IntCellValue(totalBreakFine.round()),
        IntCellValue(totalLeaveFine.round()),
        IntCellValue(totalDeduction.round()),
        IntCellValue(totalTamperedDataFine.round()),
        IntCellValue(totalDeductions.round()),
        IntCellValue(totalNetPay.round()),
      ]);
      sheet.setRowHeight(totalRowIndex, 24);
      _styleCells(sheet, totalRowIndex, [
        0,
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
      ], totalStyle);
      _styleCells(sheet, totalRowIndex, [
        9,
        10,
        11,
        12,
        13,
        14,
        15,
        16,
      ], totalMoneyStyle);

      excel.save(
        fileName: 'salary_report_${_safeFileName(_monthLabel(_month))}.xlsx',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Salary Excel report downloaded')),
      );
    } catch (error, stackTrace) {
      OfficeSuiteLogger.hr(
        'SalaryLogsScreen excel export failed monthKey=$_monthKey error=$error stack=$stackTrace',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Excel export failed: $error')));
    } finally {
      if (mounted) setState(() => _exportingExcel = false);
    }
  }

  Future<void> _downloadPayslipStyleSalaryExcel(
    List<_SalaryExcelRow> rows, {
    String reportTitle = 'COMPLETE SALARY REPORT',
    String fileNamePrefix = 'salary_report',
    String successMessage = 'Branded salary Excel report downloaded',
  }) async {
    if (_exportingExcel) return;
    setState(() => _exportingExcel = true);
    try {
      final excel = Excel.createExcel();
      excel.rename('Sheet1', 'Salary Report');
      final sheet = excel['Salary Report'];
      final periodLabel = _salaryReportPeriodLabel(_month);
      final generatedAt = DateFormat(
        'dd MMM yyyy, hh:mm a',
      ).format(DateTime.now());

      final widths = <double>[
        22,
        26,
        36,
        20,
        24,
        24,
        10,
        10,
        13,
        15,
        15,
        15,
        15,
        18,
        30,
        18,
        15,
      ];
      for (var index = 0; index < widths.length; index++) {
        sheet.setColumnWidth(index, widths[index]);
      }
      for (final row in const [0, 1, 2]) {
        sheet.setRowHeight(row, 28);
      }
      sheet.setRowHeight(3, 23);
      sheet.setRowHeight(5, 24);
      sheet.setRowHeight(6, 30);
      sheet.setRowHeight(8, 26);
      sheet.setRowHeight(9, 26);

      final logoStyle = CellStyle(
        bold: true,
        fontSize: 13,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF0D4635'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final brandStyle = CellStyle(
        bold: true,
        fontSize: 20,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF0D4635'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final periodStyle = CellStyle(
        bold: true,
        fontSize: 13,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF2B765C'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final metaLabelStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF54657A'.excelColor,
        backgroundColorHex: 'FFF7FAF8'.excelColor,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final metaValueStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF10241D'.excelColor,
        backgroundColorHex: 'FFF7FAF8'.excelColor,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final summaryLabelStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF4F6459'.excelColor,
        backgroundColorHex: 'FFF7FAF8'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final summaryValueStyle = CellStyle(
        bold: true,
        fontSize: 15,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final sectionStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFFFFFFF'.excelColor,
        verticalAlign: VerticalAlign.Center,
      );
      final headerStyle = CellStyle(
        bold: true,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF155A46'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final textStyle = CellStyle(
        fontColorHex: 'FF10241D'.excelColor,
        verticalAlign: VerticalAlign.Center,
      );
      final numberStyle = CellStyle(
        fontColorHex: 'FF10241D'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final moneyStyle = CellStyle(
        fontColorHex: 'FF10241D'.excelColor,
        horizontalAlign: HorizontalAlign.Right,
        verticalAlign: VerticalAlign.Center,
      );
      final totalStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        verticalAlign: VerticalAlign.Center,
      );
      final totalMoneyStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        horizontalAlign: HorizontalAlign.Right,
        verticalAlign: VerticalAlign.Center,
      );

      final totalBaseSalary = rows.fold<double>(
        0,
        (total, row) => total + row.baseSalary,
      );
      final totalLateFine = rows.fold<double>(
        0,
        (total, row) => total + row.lateFine,
      );
      final totalBreakFine = rows.fold<double>(
        0,
        (total, row) => total + row.breakFine,
      );
      final totalLeaveFine = rows.fold<double>(
        0,
        (total, row) => total + row.leaveFine,
      );
      final totalDeduction = rows.fold<double>(
        0,
        (total, row) => total + row.deduction,
      );
      final totalTamperedDataFine = rows.fold<double>(
        0,
        (total, row) => total + row.tamperedDataFine,
      );
      final totalNetPay = rows.fold<double>(
        0,
        (total, row) => total + row.netPay,
      );
      final totalPayrollFine = totalLateFine + totalBreakFine + totalLeaveFine;
      final totalDeductions = rows.fold<double>(
        0,
        (total, row) => total + row.totalDeductions,
      );
      final totalAttendance = rows.fold<int>(
        0,
        (total, row) => total + row.attendance,
      );
      final totalLate = rows.fold<int>(0, (total, row) => total + row.late);

      _mergeAndStyle(
        sheet,
        'A1',
        'B3',
        TextCellValue('â–¦\nGET ESTIMATES'),
        logoStyle,
      );
      _mergeAndStyle(
        sheet,
        'C1',
        'K3',
        TextCellValue('GET ESTIMATES\n$reportTitle'),
        brandStyle,
      );
      _mergeAndStyle(
        sheet,
        'L1',
        'Q3',
        TextCellValue(periodLabel),
        periodStyle,
      );

      _setStyledCell(
        sheet,
        3,
        0,
        TextCellValue('Generated By'),
        metaLabelStyle,
      );
      _setStyledCell(
        sheet,
        3,
        1,
        TextCellValue('Office Suite'),
        metaValueStyle,
      );
      _setStyledCell(
        sheet,
        3,
        2,
        TextCellValue('Generated At'),
        metaLabelStyle,
      );
      _mergeAndStyle(
        sheet,
        'D4',
        'F4',
        TextCellValue(generatedAt),
        metaValueStyle,
      );
      _mergeAndStyle(
        sheet,
        'G4',
        'H4',
        TextCellValue('Payroll Month'),
        metaLabelStyle,
      );
      _mergeAndStyle(
        sheet,
        'I4',
        'Q4',
        TextCellValue(_monthLabel(_month)),
        metaValueStyle,
      );

      _mergeAndStyle(
        sheet,
        'A6',
        'C6',
        TextCellValue('EMPLOYEES'),
        summaryLabelStyle,
      );
      _mergeAndStyle(
        sheet,
        'D6',
        'F6',
        TextCellValue('ATTENDANCE'),
        summaryLabelStyle,
      );
      _mergeAndStyle(
        sheet,
        'G6',
        'H6',
        TextCellValue('LATE'),
        summaryLabelStyle,
      );
      _mergeAndStyle(
        sheet,
        'I6',
        'L6',
        TextCellValue('TOTAL FINE'),
        summaryLabelStyle,
      );
      _mergeAndStyle(
        sheet,
        'M6',
        'Q6',
        TextCellValue('NET PAYABLE'),
        summaryLabelStyle,
      );
      _mergeAndStyle(
        sheet,
        'A7',
        'C7',
        IntCellValue(rows.length),
        summaryValueStyle,
      );
      _mergeAndStyle(
        sheet,
        'D7',
        'F7',
        IntCellValue(totalAttendance),
        summaryValueStyle,
      );
      _mergeAndStyle(
        sheet,
        'G7',
        'H7',
        IntCellValue(totalLate),
        summaryValueStyle,
      );
      _mergeAndStyle(
        sheet,
        'I7',
        'L7',
        IntCellValue(totalPayrollFine.round()),
        summaryValueStyle,
      );
      _mergeAndStyle(
        sheet,
        'M7',
        'Q7',
        IntCellValue(totalNetPay.round()),
        summaryValueStyle,
      );

      _mergeAndStyle(
        sheet,
        'A9',
        'Q9',
        TextCellValue('SALARY STATEMENT'),
        sectionStyle,
      );

      const tableHeaderRow = 9;
      final headers = [
        'Employee ID',
        'Employee Name',
        'Department',
        'CNIC',
        'Bank Name',
        'Account Number',
        'Late',
        'Absent',
        'Attendance',
        'Base Salary',
        'Late Fine',
        'Break Fine',
        'Leave Fine',
        'Absent Deduction',
        'Tampered Data Fine (HR/CTO/Admin)',
        'Total Deductions',
        'Net Pay',
      ];
      for (var columnIndex = 0; columnIndex < headers.length; columnIndex++) {
        _setStyledCell(
          sheet,
          tableHeaderRow,
          columnIndex,
          TextCellValue(headers[columnIndex]),
          headerStyle,
        );
      }

      const dataStartRow = 10;
      for (var index = 0; index < rows.length; index++) {
        final row = rows[index];
        final rowIndex = dataStartRow + index;
        sheet.setRowHeight(rowIndex, 24);
        _setStyledCell(
          sheet,
          rowIndex,
          0,
          TextCellValue(row.employeeId),
          textStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          1,
          TextCellValue(row.employeeName),
          textStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          2,
          TextCellValue(row.department),
          textStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          3,
          TextCellValue(row.cnic.isEmpty ? '-' : row.cnic),
          textStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          4,
          TextCellValue(row.bankName.isEmpty ? '-' : row.bankName),
          textStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          5,
          TextCellValue(row.accountNumber.isEmpty ? '-' : row.accountNumber),
          textStyle,
        );
        _setStyledCell(sheet, rowIndex, 6, IntCellValue(row.late), numberStyle);
        _setStyledCell(
          sheet,
          rowIndex,
          7,
          IntCellValue(row.absent),
          numberStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          8,
          IntCellValue(row.attendance),
          numberStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          9,
          IntCellValue(row.baseSalary.round()),
          moneyStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          10,
          IntCellValue(row.lateFine.round()),
          moneyStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          11,
          IntCellValue(row.breakFine.round()),
          moneyStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          12,
          IntCellValue(row.leaveFine.round()),
          moneyStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          13,
          IntCellValue(row.deduction.round()),
          moneyStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          14,
          IntCellValue(row.tamperedDataFine.round()),
          moneyStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          15,
          IntCellValue(row.totalDeductions.round()),
          moneyStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          16,
          IntCellValue(row.netPay.round()),
          moneyStyle,
        );
      }

      final totalRowIndex = dataStartRow + rows.length + 1;
      sheet.setRowHeight(totalRowIndex, 26);
      _setStyledCell(
        sheet,
        totalRowIndex,
        0,
        TextCellValue('TOTAL'),
        totalStyle,
      );
      _setStyledCell(
        sheet,
        totalRowIndex,
        1,
        TextCellValue('${rows.length} employees'),
        totalStyle,
      );
      _styleCells(sheet, totalRowIndex, [2, 3, 4, 5, 6, 7, 8], totalStyle);
      _setStyledCell(
        sheet,
        totalRowIndex,
        9,
        IntCellValue(totalBaseSalary.round()),
        totalMoneyStyle,
      );
      _setStyledCell(
        sheet,
        totalRowIndex,
        10,
        IntCellValue(totalLateFine.round()),
        totalMoneyStyle,
      );
      _setStyledCell(
        sheet,
        totalRowIndex,
        11,
        IntCellValue(totalBreakFine.round()),
        totalMoneyStyle,
      );
      _setStyledCell(
        sheet,
        totalRowIndex,
        12,
        IntCellValue(totalLeaveFine.round()),
        totalMoneyStyle,
      );
      _setStyledCell(
        sheet,
        totalRowIndex,
        13,
        IntCellValue(totalDeduction.round()),
        totalMoneyStyle,
      );
      _setStyledCell(
        sheet,
        totalRowIndex,
        14,
        IntCellValue(totalTamperedDataFine.round()),
        totalMoneyStyle,
      );
      _setStyledCell(
        sheet,
        totalRowIndex,
        15,
        IntCellValue(totalDeductions.round()),
        totalMoneyStyle,
      );
      _setStyledCell(
        sheet,
        totalRowIndex,
        16,
        IntCellValue(totalNetPay.round()),
        totalMoneyStyle,
      );

      excel.save(
        fileName:
            '${_safeFileName(fileNamePrefix)}_${_safeFileName(_monthLabel(_month))}.xlsx',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error, stackTrace) {
      OfficeSuiteLogger.hr(
        'SalaryLogsScreen payslip excel export failed monthKey=$_monthKey error=$error stack=$stackTrace',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Excel export failed: $error')));
    } finally {
      if (mounted) setState(() => _exportingExcel = false);
    }
  }

  Future<void> _downloadBankPayableExcel(
    List<_SalaryExcelRow> rows, {
    String fileNamePrefix = 'bank_payable_salary',
    String successMessage = 'Bank payable Excel downloaded',
  }) async {
    if (_exportingExcel) return;
    setState(() => _exportingExcel = true);
    try {
      final excel = Excel.createExcel();
      excel.rename('Sheet1', 'Bank Payable');
      final sheet = excel['Bank Payable'];
      final periodLabel = _salaryReportPeriodLabel(_month);
      final generatedAt = DateFormat(
        'dd MMM yyyy, hh:mm a',
      ).format(DateTime.now());
      final totalNetPay = rows.fold<double>(
        0,
        (total, row) => total + row.netPay,
      );

      sheet.setColumnWidth(0, 32);
      sheet.setColumnWidth(1, 22);
      sheet.setColumnWidth(2, 30);
      sheet.setColumnWidth(3, 28);
      sheet.setColumnWidth(4, 26);
      for (final rowIndex in const [0, 1, 2]) {
        sheet.setRowHeight(rowIndex, 26);
      }
      sheet.setRowHeight(4, 22);
      sheet.setRowHeight(5, 28);
      sheet.setRowHeight(7, 24);
      sheet.setRowHeight(8, 30);

      final logoStyle = CellStyle(
        bold: true,
        fontSize: 12,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF0D4635'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final titleStyle = CellStyle(
        bold: true,
        fontSize: 18,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF0D4635'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final periodStyle = CellStyle(
        bold: true,
        fontSize: 12,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF2B765C'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final metaStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final metaValueStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF10241D'.excelColor,
        backgroundColorHex: 'FFF7FAF8'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final summaryLabelStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF4F6459'.excelColor,
        backgroundColorHex: 'FFF7FAF8'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final summaryValueStyle = CellStyle(
        bold: true,
        fontSize: 15,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final headerStyle = CellStyle(
        bold: true,
        fontColorHex: 'FFFFFFFF'.excelColor,
        backgroundColorHex: 'FF155A46'.excelColor,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final textStyle = CellStyle(
        fontColorHex: 'FF10241D'.excelColor,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final alternateTextStyle = CellStyle(
        fontColorHex: 'FF10241D'.excelColor,
        backgroundColorHex: 'FFF7FAF8'.excelColor,
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
      );
      final moneyStyle = CellStyle(
        fontColorHex: 'FF10241D'.excelColor,
        horizontalAlign: HorizontalAlign.Right,
        verticalAlign: VerticalAlign.Center,
      );
      final alternateMoneyStyle = CellStyle(
        fontColorHex: 'FF10241D'.excelColor,
        backgroundColorHex: 'FFF7FAF8'.excelColor,
        horizontalAlign: HorizontalAlign.Right,
        verticalAlign: VerticalAlign.Center,
      );
      final totalStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        verticalAlign: VerticalAlign.Center,
      );
      final totalMoneyStyle = CellStyle(
        bold: true,
        fontColorHex: 'FF104F3A'.excelColor,
        backgroundColorHex: 'FFE8F6EE'.excelColor,
        horizontalAlign: HorizontalAlign.Right,
        verticalAlign: VerticalAlign.Center,
      );

      _mergeAndStyle(
        sheet,
        'A1',
        'A3',
        TextCellValue('GET\nESTIMATES'),
        logoStyle,
      );
      _mergeAndStyle(
        sheet,
        'B1',
        'C3',
        TextCellValue('BANK PAYABLE SALARY'),
        titleStyle,
      );
      _mergeAndStyle(
        sheet,
        'D1',
        'E3',
        TextCellValue(periodLabel),
        periodStyle,
      );

      _setStyledCell(sheet, 4, 0, TextCellValue('Generated At'), metaStyle);
      _mergeAndStyle(
        sheet,
        'B5',
        'B5',
        TextCellValue(generatedAt),
        metaValueStyle,
      );
      _setStyledCell(sheet, 4, 2, TextCellValue('Payroll Month'), metaStyle);
      _mergeAndStyle(
        sheet,
        'D5',
        'E5',
        TextCellValue(_monthLabel(_month)),
        metaValueStyle,
      );

      _mergeAndStyle(
        sheet,
        'A6',
        'A6',
        TextCellValue('Employees'),
        summaryLabelStyle,
      );
      _mergeAndStyle(
        sheet,
        'B6',
        'C6',
        TextCellValue('Total Payable'),
        summaryLabelStyle,
      );
      _setStyledCell(
        sheet,
        5,
        3,
        TextCellValue('Tax Basis'),
        summaryLabelStyle,
      );
      _setStyledCell(sheet, 5, 4, TextCellValue('Status'), summaryLabelStyle);
      _mergeAndStyle(
        sheet,
        'A7',
        'A7',
        IntCellValue(rows.length),
        summaryValueStyle,
      );
      _mergeAndStyle(
        sheet,
        'B7',
        'C7',
        IntCellValue(totalNetPay.round()),
        summaryValueStyle,
      );
      _setStyledCell(
        sheet,
        6,
        3,
        TextCellValue('After FBR income tax'),
        summaryValueStyle,
      );
      _setStyledCell(sheet, 6, 4, TextCellValue('Ready'), summaryValueStyle);

      _mergeAndStyle(
        sheet,
        'A8',
        'E8',
        TextCellValue(
          'Payable amount is net pay after FBR income tax and payroll deductions.',
        ),
        metaStyle,
      );

      const tableHeaderRow = 8;
      final headers = [
        'Employee Name',
        'CNIC',
        'Bank Name',
        'Bank Account Number',
        'Payable After Income Tax',
      ];
      for (var columnIndex = 0; columnIndex < headers.length; columnIndex++) {
        _setStyledCell(
          sheet,
          tableHeaderRow,
          columnIndex,
          TextCellValue(headers[columnIndex]),
          headerStyle,
        );
      }

      const dataStartRow = 9;
      for (var index = 0; index < rows.length; index++) {
        final row = rows[index];
        final rowIndex = dataStartRow + index;
        final rowTextStyle = index.isEven ? textStyle : alternateTextStyle;
        final rowMoneyStyle = index.isEven ? moneyStyle : alternateMoneyStyle;
        sheet.setRowHeight(rowIndex, 24);
        _setStyledCell(
          sheet,
          rowIndex,
          0,
          TextCellValue(row.employeeName),
          rowTextStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          1,
          TextCellValue(row.cnic.isEmpty ? '-' : row.cnic),
          rowTextStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          2,
          TextCellValue(row.bankName.isEmpty ? '-' : row.bankName),
          rowTextStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          3,
          TextCellValue(row.accountNumber.isEmpty ? '-' : row.accountNumber),
          rowTextStyle,
        );
        _setStyledCell(
          sheet,
          rowIndex,
          4,
          IntCellValue(row.netPay.round()),
          rowMoneyStyle,
        );
      }

      final totalRowIndex = dataStartRow + rows.length;
      sheet.setRowHeight(totalRowIndex, 26);
      _setStyledCell(
        sheet,
        totalRowIndex,
        0,
        TextCellValue('TOTAL'),
        totalStyle,
      );
      _setStyledCell(
        sheet,
        totalRowIndex,
        1,
        TextCellValue('${rows.length} employees'),
        totalStyle,
      );
      _styleCells(sheet, totalRowIndex, [0, 1, 2, 3], totalStyle);
      _setStyledCell(
        sheet,
        totalRowIndex,
        4,
        IntCellValue(totalNetPay.round()),
        totalMoneyStyle,
      );

      final footerRowIndex = totalRowIndex + 2;
      _mergeAndStyle(
        sheet,
        'A${footerRowIndex + 1}',
        'E${footerRowIndex + 1}',
        TextCellValue('Prepared by Office Suite Payroll'),
        metaValueStyle,
      );

      excel.save(
        fileName:
            '${_safeFileName(fileNamePrefix)}_${_safeFileName(_monthLabel(_month))}.xlsx',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error, stackTrace) {
      OfficeSuiteLogger.hr(
        'SalaryLogsScreen bank payable export failed monthKey=$_monthKey error=$error stack=$stackTrace',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Excel export failed: $error')));
    } finally {
      if (mounted) setState(() => _exportingExcel = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    OfficeSuiteLogger.page(
      'salary_logs_screen_build role=${widget.role ?? ''} monthKey=$_monthKey '
      'range=$_startOfMonth..$_endOfMonth canEdit=$_canEdit',
    );
    final usersStream = _payrollService.streamOfficeStaffUsers();
    final attendanceStream = _payrollService.streamAttendanceRecordsForRange(
      start: _startOfMonth,
      end: _endOfMonth,
    );
    final salaryLogsStream = _payrollService.streamSalaryLogsForMonth(
      _monthKey,
    );
    final officeTimingStream = _payrollService.streamOfficeTiming();

    return FadeTransition(
      opacity: CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOut,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(adaptivePagePadding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeaderBar(
              entrance: _entranceController,
              ambient: _ambientController,
              month: _month,
              onPrev: () => setState(
                () => _month = DateTime(_month.year, _month.month - 1),
              ),
              onNext: () => setState(
                () => _month = DateTime(_month.year, _month.month + 1),
              ),
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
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

                final users = usersSnap.data ?? const [];
                OfficeSuiteLogger.hr(
                  'SalaryLogsScreen users snapshot monthKey=$_monthKey docs=${users.length}',
                );
                return StreamBuilder<
                  List<QueryDocumentSnapshot<Map<String, dynamic>>>
                >(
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
                      return _ErrorCard(
                        message: attendanceSnap.error.toString(),
                      );
                    }

                    final attendanceDocs =
                        attendanceSnap.data ??
                        const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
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
                          return _ErrorCard(
                            message: officeSnap.error.toString(),
                          );
                        }

                        final officeByRole = <String, Map<String, dynamic>>{};
                        for (final d in officeSnap.data?.docs ?? const []) {
                          officeByRole[d.id] = d.data();
                        }
                        OfficeSuiteLogger.hr(
                          'SalaryLogsScreen officeTiming snapshot monthKey=$_monthKey docs=${officeByRole.length}',
                        );

                        return StreamBuilder<
                          QuerySnapshot<Map<String, dynamic>>
                        >(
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
                            final logsByUserId =
                                <String, Map<String, dynamic>>{};
                            for (final logDoc in logs) {
                              final data = logDoc.data();
                              final userId = (data['userId'] ?? '').toString();
                              if (userId.isNotEmpty) {
                                logsByUserId[userId] = data;
                              }
                            }

                            final attendanceByUser =
                                groupPayrollAttendanceByUser(
                                  attendanceDocs: attendanceDocs,
                                  users: users,
                                );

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
                            final exportRows = _buildSalaryExcelRows(
                              users: rows,
                              attendanceByUser: attendanceByUser,
                              logsByUserId: logsByUserId,
                              officeByRole: officeByRole,
                            );
                            final exportRowsByUserId = {
                              for (final row in exportRows) row.userId: row,
                            };
                            final selectedExportRows = exportRows
                                .where(
                                  (row) => _selectedSalaryUserIds.contains(
                                    row.userId,
                                  ),
                                )
                                .toList(growable: false);
                            final hasSelection = selectedExportRows.isNotEmpty;
                            final selectedCount = selectedExportRows.length;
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
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _PayrollMetricsGrid(
                                      employees: rows.length,
                                      attendanceRecords: attendanceDocs.length,
                                      savedAdjustments: logs.length,
                                      animation: _entranceController,
                                    ),
                                    const SizedBox(height: 14),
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
                                              borderRadius:
                                                  BorderRadius.circular(14),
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
                                                  '${rows.length} active employees â€¢ Attendance-linked salary records',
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
                                              borderRadius:
                                                  BorderRadius.circular(10),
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
                                                      : Icons
                                                            .visibility_outlined,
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
                                                        : AppColors
                                                              .textSecondary,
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
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 10,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      alignment: WrapAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.view_week_outlined,
                                              size: 17,
                                              color: AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Payroll is grouped into attendance, earnings, deductions, and net pay',
                                              style: AppText.bodySmall.copyWith(
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (hasSelection) ...[
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 11,
                                                      vertical: 9,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFFE8F6EE,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: const Color(
                                                      0xFFCDE8D8,
                                                    ),
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons.check_circle,
                                                      size: 16,
                                                      color: AppColors.success,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      '$selectedCount selected',
                                                      style: AppText.label
                                                          .copyWith(
                                                            color: AppColors
                                                                .success,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              TextButton(
                                                onPressed: _exportingExcel
                                                    ? null
                                                    : () => setState(
                                                        _selectedSalaryUserIds
                                                            .clear,
                                                      ),
                                                child: const Text('Clear'),
                                              ),
                                              const SizedBox(width: 8),
                                            ],
                                            OutlinedButton.icon(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: const Color(
                                                  0xFF155A46,
                                                ),
                                                side: const BorderSide(
                                                  color: Color(0xFF155A46),
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 13,
                                                    ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                              ),
                                              onPressed: _exportingExcel
                                                  ? null
                                                  : () => _downloadBankPayableExcel(
                                                      hasSelection
                                                          ? selectedExportRows
                                                          : exportRows,
                                                      fileNamePrefix:
                                                          hasSelection
                                                          ? 'selected_bank_payable_salary'
                                                          : 'bank_payable_salary',
                                                      successMessage:
                                                          hasSelection
                                                          ? '$selectedCount selected bank payable Excel downloaded'
                                                          : 'Bank payable Excel downloaded',
                                                    ),
                                              icon: const Icon(
                                                Icons.account_balance_rounded,
                                                size: 18,
                                              ),
                                              label: Text(
                                                hasSelection
                                                    ? 'Download Bank Selected'
                                                    : 'Download Bank Payable',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            FilledButton.icon(
                                              style: FilledButton.styleFrom(
                                                backgroundColor: const Color(
                                                  0xFF155A46,
                                                ),
                                                foregroundColor: Colors.white,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 13,
                                                    ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                              ),
                                              onPressed: _exportingExcel
                                                  ? null
                                                  : () => _downloadPayslipStyleSalaryExcel(
                                                      hasSelection
                                                          ? selectedExportRows
                                                          : exportRows,
                                                      reportTitle: hasSelection
                                                          ? 'SELECTED SALARY REPORT'
                                                          : 'COMPLETE SALARY REPORT',
                                                      fileNamePrefix:
                                                          hasSelection
                                                          ? 'selected_salary_report'
                                                          : 'salary_report',
                                                      successMessage:
                                                          hasSelection
                                                          ? '$selectedCount selected salary Excel downloaded'
                                                          : 'Branded salary Excel report downloaded',
                                                    ),
                                              icon: _exportingExcel
                                                  ? const SizedBox(
                                                      width: 17,
                                                      height: 17,
                                                      child:
                                                          CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                            color: Colors.white,
                                                          ),
                                                    )
                                                  : const Icon(
                                                      Icons.download_rounded,
                                                      size: 18,
                                                    ),
                                              label: Text(
                                                _exportingExcel
                                                    ? 'Preparing Excel...'
                                                    : hasSelection
                                                    ? 'Download Selected'
                                                    : 'Download Excel',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ],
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
                                                headingRowHeight: 64,
                                                dataRowMinHeight: 92,
                                                dataRowMaxHeight: 104,
                                                columnSpacing: 22,
                                                horizontalMargin: 18,
                                                onSelectAll: (selected) {
                                                  setState(() {
                                                    if (selected ?? false) {
                                                      _selectedSalaryUserIds
                                                        ..clear()
                                                        ..addAll(
                                                          exportRows.map(
                                                            (row) => row.userId,
                                                          ),
                                                        );
                                                    } else {
                                                      _selectedSalaryUserIds
                                                          .clear();
                                                    }
                                                  });
                                                },
                                                headingRowColor:
                                                    WidgetStateProperty.all(
                                                      const Color(0xFF104F3A),
                                                    ),
                                                headingTextStyle: AppText.label
                                                    .copyWith(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                dividerThickness: 0,
                                                border: TableBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                  top: const BorderSide(
                                                    color: Color(0xFF104F3A),
                                                    width: 1.2,
                                                  ),
                                                  horizontalInside:
                                                      const BorderSide(
                                                        color: Color(
                                                          0xFFE1EBE5,
                                                        ),
                                                        width: 1,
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
                                                    label: _PayrollHeaderLabel(
                                                      icon:
                                                          Icons.badge_outlined,
                                                      title: 'EMPLOYEE',
                                                      subtitle:
                                                          'Identity & role',
                                                    ),
                                                  ),
                                                  DataColumn(
                                                    label: _PayrollHeaderLabel(
                                                      icon: Icons
                                                          .event_available_outlined,
                                                      title: 'ATTENDANCE',
                                                      subtitle:
                                                          'Present / absent / late',
                                                    ),
                                                  ),
                                                  DataColumn(
                                                    label: _PayrollHeaderLabel(
                                                      icon: Icons
                                                          .payments_outlined,
                                                      title: 'EARNINGS',
                                                      subtitle:
                                                          'Salary & commission',
                                                    ),
                                                  ),
                                                  DataColumn(
                                                    label: _PayrollHeaderLabel(
                                                      icon: Icons
                                                          .receipt_long_outlined,
                                                      title: 'DEDUCTIONS',
                                                      subtitle: 'Applied fines',
                                                    ),
                                                  ),
                                                  DataColumn(
                                                    label: _PayrollHeaderLabel(
                                                      icon: Icons
                                                          .account_balance_wallet_outlined,
                                                      title: 'NET PAY',
                                                      subtitle: 'Final amount',
                                                    ),
                                                  ),
                                                  DataColumn(
                                                    label: _PayrollHeaderLabel(
                                                      icon: Icons.tune_rounded,
                                                      title: 'ACTION',
                                                      subtitle: 'Export / edit',
                                                    ),
                                                  ),
                                                ],
                                                rows: rows.asMap().entries.map((
                                                  rowEntry,
                                                ) {
                                                  final rowIndex = rowEntry.key;
                                                  final u = rowEntry.value;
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
                                                  final canHaveCommission =
                                                      _isCommissionRole(role);
                                                  final joined =
                                                      joiningDateFromUser(user);
                                                  final attendance =
                                                      attendanceByUser[userId] ??
                                                      const [];
                                                  final attendanceMetrics =
                                                      calculatePayrollAttendanceMetrics(
                                                        month: _month,
                                                        user: user,
                                                        attendance: attendance,
                                                        roleTiming: roleTiming,
                                                        parseNum: _num,
                                                      );

                                                  final log =
                                                      logsByUserId[userId] ??
                                                      const {};
                                                  final salary =
                                                      resolvedMonthlySalary(
                                                        user: user,
                                                        log: log,
                                                        month: _month,
                                                        parseNum: _num,
                                                        hasSavedOverride:
                                                            log['salaryManualOverride'] ==
                                                            true,
                                                      );
                                                  final commission =
                                                      canHaveCommission
                                                      ? _num(log['commission'])
                                                      : 0.0;
                                                  final lateFee =
                                                      log.containsKey('lateFee')
                                                      ? _num(log['lateFee'])
                                                      : resolvedLateFine(
                                                          lateCount:
                                                              attendanceMetrics
                                                                  .late,
                                                        );
                                                  final leaveFine = _num(
                                                    log['leaveFine'],
                                                  );
                                                  final breakFine =
                                                      log.containsKey(
                                                        'breakFine',
                                                      )
                                                      ? _num(log['breakFine'])
                                                      : attendanceMetrics
                                                            .recordedBreakFine;
                                                  final absentDeduction =
                                                      resolvedAbsentDeduction(
                                                        log: log,
                                                        monthlySalary: salary,
                                                        absentCount:
                                                            attendanceMetrics
                                                                .absent,
                                                        month: _month,
                                                        joined: joined,
                                                        parseNum: _num,
                                                        hasSavedOverride:
                                                            log['absentDeductionManualOverride'] ==
                                                            true,
                                                      );
                                                  final tamperedDataFine = _num(
                                                    log['tamperedDataFine'],
                                                  );
                                                  final incomeTax =
                                                      monthlySalariedIncomeTax(
                                                        salary + commission,
                                                      );
                                                  final netPay =
                                                      salary +
                                                      commission -
                                                      lateFee -
                                                      breakFine -
                                                      leaveFine -
                                                      absentDeduction -
                                                      tamperedDataFine -
                                                      incomeTax;

                                                  final name =
                                                      (user['name'] ??
                                                              user['fullName'] ??
                                                              'Unknown')
                                                          .toString();
                                                  final exportRow =
                                                      exportRowsByUserId[userId];
                                                  final isSelected =
                                                      _selectedSalaryUserIds
                                                          .contains(userId);

                                                  return DataRow(
                                                    selected: isSelected,
                                                    onSelectChanged:
                                                        exportRow == null
                                                        ? null
                                                        : (selected) {
                                                            setState(() {
                                                              if (selected ??
                                                                  false) {
                                                                _selectedSalaryUserIds
                                                                    .add(
                                                                      userId,
                                                                    );
                                                              } else {
                                                                _selectedSalaryUserIds
                                                                    .remove(
                                                                      userId,
                                                                    );
                                                              }
                                                            });
                                                          },
                                                    color:
                                                        WidgetStateProperty.resolveWith((
                                                          states,
                                                        ) {
                                                          if (states.contains(
                                                            WidgetState.hovered,
                                                          )) {
                                                            return const Color(
                                                              0xFFF0F8F3,
                                                            );
                                                          }
                                                          return rowIndex.isEven
                                                              ? const Color(
                                                                  0xFFFFFFFF,
                                                                )
                                                              : const Color(
                                                                  0xFFF7FBF8,
                                                                );
                                                        }),
                                                    cells: [
                                                      DataCell(
                                                        _PayrollIdentityCell(
                                                          name: name,
                                                          role: role.isEmpty
                                                              ? '-'
                                                              : role,
                                                          animation: CurvedAnimation(
                                                            parent:
                                                                _entranceController,
                                                            curve: Interval(
                                                              (rowIndex * .045)
                                                                  .clamp(
                                                                    0.0,
                                                                    .62,
                                                                  ),
                                                              ((rowIndex *
                                                                          .045) +
                                                                      .35)
                                                                  .clamp(
                                                                    0.2,
                                                                    1.0,
                                                                  ),
                                                              curve: Curves
                                                                  .easeOutCubic,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      DataCell(
                                                        _AttendanceGroupCell(
                                                          present:
                                                              attendanceMetrics
                                                                  .present,
                                                          absent:
                                                              attendanceMetrics
                                                                  .absent,
                                                          late:
                                                              attendanceMetrics
                                                                  .late,
                                                        ),
                                                      ),
                                                      DataCell(
                                                        _EarningsGroupCell(
                                                          salary: salary,
                                                          commission:
                                                              commission,
                                                          formatter:
                                                              moneyFormat,
                                                          commissionAvailable:
                                                              canHaveCommission,
                                                        ),
                                                      ),
                                                      DataCell(
                                                        _CleanDeductionsGroupCell(
                                                          lateFine: lateFee,
                                                          breakFine: breakFine,
                                                          leaveFine: leaveFine,
                                                          absentDeduction:
                                                              absentDeduction,
                                                          tamperedDataFine:
                                                              tamperedDataFine,
                                                          incomeTax: incomeTax,
                                                          formatter:
                                                              moneyFormat,
                                                        ),
                                                      ),
                                                      DataCell(
                                                        _NetPayCell(
                                                          value: netPay,
                                                          formatter:
                                                              moneyFormat,
                                                        ),
                                                      ),
                                                      DataCell(
                                                        Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Tooltip(
                                                              message:
                                                                  'Download ${name.trim().isEmpty ? 'employee' : name} Excel',
                                                              child: OutlinedButton.icon(
                                                                style: OutlinedButton.styleFrom(
                                                                  foregroundColor:
                                                                      const Color(
                                                                        0xFF155A46,
                                                                      ),
                                                                  side: const BorderSide(
                                                                    color: Color(
                                                                      0xFFCDE8D8,
                                                                    ),
                                                                  ),
                                                                  minimumSize:
                                                                      const Size(
                                                                        104,
                                                                        42,
                                                                      ),
                                                                  padding:
                                                                      const EdgeInsets.symmetric(
                                                                        horizontal:
                                                                            12,
                                                                      ),
                                                                  shape: RoundedRectangleBorder(
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                          14,
                                                                        ),
                                                                  ),
                                                                ),
                                                                icon:
                                                                    _exportingExcel
                                                                    ? const SizedBox(
                                                                        width:
                                                                            15,
                                                                        height:
                                                                            15,
                                                                        child: CircularProgressIndicator(
                                                                          strokeWidth:
                                                                              2,
                                                                        ),
                                                                      )
                                                                    : const Icon(
                                                                        Icons
                                                                            .download_rounded,
                                                                        size:
                                                                            17,
                                                                      ),
                                                                label: const Text(
                                                                  'Excel',
                                                                  style: TextStyle(
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w900,
                                                                  ),
                                                                ),
                                                                onPressed:
                                                                    _exportingExcel ||
                                                                        exportRow ==
                                                                            null
                                                                    ? null
                                                                    : () => _downloadPayslipStyleSalaryExcel(
                                                                        [
                                                                          exportRow,
                                                                        ],
                                                                        reportTitle:
                                                                            'EMPLOYEE SALARY REPORT',
                                                                        fileNamePrefix:
                                                                            'salary_${exportRow.employeeName}_${exportRow.employeeId}',
                                                                        successMessage:
                                                                            '${exportRow.employeeName} salary Excel downloaded',
                                                                      ),
                                                              ),
                                                            ),
                                                            if (_canEdit) ...[
                                                              const SizedBox(
                                                                width: 8,
                                                              ),
                                                              Tooltip(
                                                                message:
                                                                    'Edit payroll',
                                                                child: FilledButton.icon(
                                                                  style: FilledButton.styleFrom(
                                                                    backgroundColor:
                                                                        const Color(
                                                                          0xFF155A46,
                                                                        ),
                                                                    foregroundColor:
                                                                        Colors
                                                                            .white,
                                                                    minimumSize:
                                                                        const Size(
                                                                          96,
                                                                          42,
                                                                        ),
                                                                    padding: const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          14,
                                                                    ),
                                                                    shape: RoundedRectangleBorder(
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                            14,
                                                                          ),
                                                                    ),
                                                                  ),
                                                                  icon: const Icon(
                                                                    Icons
                                                                        .edit_rounded,
                                                                    size: 17,
                                                                  ),
                                                                  label: const Text(
                                                                    'Edit',
                                                                    style: TextStyle(
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w900,
                                                                    ),
                                                                  ),
                                                                  onPressed: () => _openEditDialog(
                                                                    user: user,
                                                                    userId:
                                                                        userId,
                                                                    userName:
                                                                        name,
                                                                    monthKey:
                                                                        _monthKey,
                                                                    role: role,
                                                                    salary:
                                                                        salary,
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
                                                                    tamperedDataFine:
                                                                        tamperedDataFine,
                                                                    canEditCommission:
                                                                        canHaveCommission,
                                                                    attendanceForMonth:
                                                                        attendance,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ],
                                                        ),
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
      ),
    );
  }

  Future<void> _openEditDialog({
    required Map<String, dynamic> user,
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
    required double tamperedDataFine,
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
    final tamperedFineCtrl = TextEditingController(
      text: tamperedDataFine.toStringAsFixed(0),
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
      final dt = payrollAttendanceRecordDate(item);
      if (dt == null) continue;
      if (dt.year != _month.year || dt.month != _month.month) continue;
      if (PakistanCalendar.isOfficialOffDay(dt)) continue;
      final statusRaw = (item['status'] ?? '').toString();
      final normalized = _normalizeAttendanceStatus(statusRaw);
      if (normalized != null) {
        originalDayStatus[dt.day] = normalized;
      }
    }
    final editedDayStatus = <int, String>{...originalDayStatus};
    final pendingUpdates = <int, String>{};
    final joined = joiningDateFromUser(user);
    const lateFeePerDay = 450.0;
    var lateFeeManuallyEdited = false;
    var updatingLateFeeFromCalendar = false;
    var absentDeductionManuallyEdited = false;
    var updatingAbsentDeductionFromFormula = false;
    var salaryManuallyEdited = false;
    int editedLateCount() {
      return editedDayStatus.entries.where((entry) {
        final date = DateTime(_month.year, _month.month, entry.key);
        return entry.value == AttendanceStatus.late &&
            !PakistanCalendar.isOfficialOffDay(date);
      }).length;
    }

    int editedAbsentCount() {
      return editedDayStatus.entries.where((entry) {
        final date = DateTime(_month.year, _month.month, entry.key);
        return entry.value == AttendanceStatus.absent &&
            !PakistanCalendar.isOfficialOffDay(date);
      }).length;
    }

    void syncLateFeeFromCalendar({bool force = false}) {
      if (!force && lateFeeManuallyEdited) return;
      updatingLateFeeFromCalendar = true;
      lateFeeCtrl.text = (editedLateCount() * lateFeePerDay).toStringAsFixed(0);
      updatingLateFeeFromCalendar = false;
    }

    void syncAbsentDeductionFromFormula({bool force = false}) {
      if (!force && absentDeductionManuallyEdited) return;
      updatingAbsentDeductionFromFormula = true;
      final salaryValue = double.tryParse(salaryCtrl.text.trim()) ?? 0;
      final absentDays = editedAbsentCount();
      if (salaryValue <= 0 || absentDays <= 0) {
        absentCtrl.text = '0';
      } else {
        final rate = dailySalaryRate(
          monthlySalary: salaryValue,
          month: _month,
          joined: joined,
        );
        absentCtrl.text = (rate * absentDays).toStringAsFixed(0);
      }
      updatingAbsentDeductionFromFormula = false;
    }

    final cutoff = payrollAttendanceCutoffDateForMonth(_month);
    final monthStart = DateTime(_month.year, _month.month);
    final monthEnd = DateTime(_month.year, _month.month + 1, 0);
    final inferenceEnd = cutoff.isAfter(monthEnd) ? monthEnd : cutoff;
    if (!inferenceEnd.isBefore(monthStart)) {
      for (
        var date = monthStart;
        !date.isAfter(inferenceEnd);
        date = date.add(const Duration(days: 1))
      ) {
        if (PakistanCalendar.isOfficialOffDay(date)) continue;
        if (!countsForPayrollDay(date, joined)) continue;
        if (originalDayStatus.containsKey(date.day)) continue;
        editedDayStatus[date.day] = AttendanceStatus.absent;
        pendingUpdates[date.day] = AttendanceStatus.absent;
      }
    }
    if (lateFee <= 0 && editedLateCount() > 0) {
      syncLateFeeFromCalendar(force: true);
    }
    syncAbsentDeductionFromFormula(force: true);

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
                                    status: AttendanceStatus.late,
                                    label: 'Late',
                                    color: Color(0xFFE06A1B),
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
                syncLateFeeFromCalendar();
                syncAbsentDeductionFromFormula();
              });
            }

            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutBack,
              builder: (context, value, child) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateX((1 - value) * -0.08)
                  ..scaleByDouble(
                    0.9 + (0.1 * value),
                    0.9 + (0.1 * value),
                    1,
                    1,
                  ),
                child: Opacity(opacity: value.clamp(0, 1), child: child),
              ),
              child: AlertDialog(
                elevation: 34,
                shadowColor: const Color(0xFF062B20).withValues(alpha: 0.38),
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 24,
                ),
                backgroundColor: const Color(0xFFF4FAF6),
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                  side: const BorderSide(color: Color(0xFFC9E2D5), width: 1.2),
                ),
                titlePadding: EdgeInsets.zero,
                contentPadding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
                actionsPadding: const EdgeInsets.fromLTRB(24, 14, 24, 22),
                title: Container(
                  clipBehavior: Clip.antiAlias,
                  padding: const EdgeInsets.fromLTRB(24, 20, 20, 20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF073B2E),
                        Color(0xFF145B46),
                        Color(0xFF3B8B6C),
                      ],
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.22),
                              Colors.white.withValues(alpha: 0.08),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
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
                              '$userName  â€¢  ${_monthLabel(_month)}',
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
                          _numField(
                            controller: salaryCtrl,
                            label: 'Salary',
                            onChanged: (_) {
                              salaryManuallyEdited = true;
                              absentDeductionManuallyEdited = false;
                              syncAbsentDeductionFromFormula();
                            },
                          ),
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
                            helperText:
                                'Editable. Default is PKR 450 per late day from attendance.',
                            onChanged: (_) {
                              if (updatingLateFeeFromCalendar) return;
                              lateFeeManuallyEdited = true;
                            },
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
                            enabled: true,
                            helperText:
                                'Editable. Default is salary / non-Sunday working days x absent days.',
                            onChanged: (_) {
                              if (updatingAbsentDeductionFromFormula) return;
                              absentDeductionManuallyEdited = true;
                            },
                          ),
                          if (_canApplyTamperedDataFine) ...[
                            const SizedBox(height: 10),
                            _numField(
                              controller: tamperedFineCtrl,
                              label: 'Tampered Data Fine',
                              helperText:
                                  'Admin/CTO/Super Admin/HR only. Use PKR ${_tamperedDataFineAmount.toStringAsFixed(0)} when payroll data was changed without the required late or break fine.',
                            ),
                          ],
                          const SizedBox(height: 20),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFFFFFF), Color(0xFFF2FAF6)],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: const Color(0xFFCFE6DA),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF0E3E30,
                                  ).withValues(alpha: 0.10),
                                  blurRadius: 28,
                                  offset: const Offset(0, 16),
                                ),
                                BoxShadow(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  blurRadius: 1,
                                  offset: const Offset(-1, -1),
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
                                            AttendanceStatus.late =>
                                              const Color(
                                                0xFFE06A1B,
                                              ).withValues(alpha: 0.18),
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
                                            AttendanceStatus.late =>
                                              const Color(0xFFE06A1B),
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
                                            AttendanceStatus.late =>
                                              const Color(0xFFE06A1B),
                                            AttendanceStatus.absent =>
                                              const Color(0xFFC62828),
                                            AttendanceStatus.leave =>
                                              const Color(0xFF1565C0),
                                            _ => AppColors.textSecondary,
                                          };
                                    final statusLabel = isOffDay
                                        ? 'Off day'
                                        : switch (st) {
                                            AttendanceStatus.present =>
                                              'Present',
                                            AttendanceStatus.late => 'Late',
                                            AttendanceStatus.absent => 'Absent',
                                            AttendanceStatus.leave => 'Leave',
                                            _ => 'Tap to mark',
                                          };
                                    final hasStatus = st != null || isOffDay;
                                    return TweenAnimationBuilder<double>(
                                      tween: Tween(begin: 0, end: 1),
                                      duration: Duration(
                                        milliseconds: 260 + (day * 12),
                                      ),
                                      curve: Curves.easeOutBack,
                                      builder: (context, value, child) {
                                        return Transform.translate(
                                          offset: Offset(0, 12 * (1 - value)),
                                          child: Transform.scale(
                                            scale: 0.94 + (0.06 * value),
                                            child: Opacity(
                                              opacity: value.clamp(0, 1),
                                              child: child,
                                            ),
                                          ),
                                        );
                                      },
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(16),
                                        onTap: isOffDay
                                            ? null
                                            : () => pickStatusForDay(day),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 220,
                                          ),
                                          curve: Curves.easeOutCubic,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                hasStatus
                                                    ? bg.withValues(alpha: 0.95)
                                                    : Colors.white,
                                                hasStatus
                                                    ? bg.withValues(alpha: 0.68)
                                                    : const Color(0xFFF8FBFA),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            border: Border.all(
                                              color: border.withValues(
                                                alpha: hasStatus ? 0.9 : 0.5,
                                              ),
                                              width: hasStatus ? 1.3 : 1,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: border.withValues(
                                                  alpha: hasStatus
                                                      ? 0.16
                                                      : 0.05,
                                                ),
                                                blurRadius: hasStatus ? 14 : 8,
                                                offset: const Offset(0, 7),
                                              ),
                                              BoxShadow(
                                                color: Colors.white.withValues(
                                                  alpha: 0.9,
                                                ),
                                                blurRadius: 1,
                                                offset: const Offset(-1, -1),
                                              ),
                                            ],
                                          ),
                                          alignment: Alignment.center,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                '$day',
                                                style: AppText.bodySmall
                                                    .copyWith(
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: text,
                                                    ),
                                              ),
                                              const SizedBox(height: 5),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.76),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                  border: Border.all(
                                                    color: text.withValues(
                                                      alpha: 0.18,
                                                    ),
                                                  ),
                                                ),
                                                child: Text(
                                                  statusLabel,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppText.label.copyWith(
                                                    fontSize: 9,
                                                    height: 1,
                                                    color: text,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              if (pendingUpdates.containsKey(
                                                day,
                                              )) ...[
                                                const SizedBox(height: 4),
                                                Container(
                                                  width: 18,
                                                  height: 3,
                                                  decoration: BoxDecoration(
                                                    color: text.withValues(
                                                      alpha: 0.75,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ],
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
                                      label: 'Late',
                                      color: Color(0xFFE06A1B),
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
                      foregroundColor: const Color(0xFF155A46),
                      side: const BorderSide(color: Color(0xFFCFE5D9)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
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
                      final tamperedFine = _canApplyTamperedDataFine
                          ? double.tryParse(tamperedFineCtrl.text.trim()) ?? 0
                          : tamperedDataFine;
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
                          salaryManualOverride: salaryManuallyEdited,
                          commission: canEditCommission ? c : 0,
                          lateFee: l,
                          breakFine: breakAmount,
                          leaveFine: leave,
                          absentDeduction: a,
                          absentDeductionManualOverride:
                              absentDeductionManuallyEdited,
                          tamperedDataFine: tamperedFine,
                          tamperedDataFineAppliedByRole: widget.role,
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
                      backgroundColor: const Color(0xFF155A46),
                      foregroundColor: Colors.white,
                      elevation: 10,
                      shadowColor: const Color(
                        0xFF155A46,
                      ).withValues(alpha: 0.35),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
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
    bool enabled = true,
    String? helperText,
    ValueChanged<String>? onChanged,
  }) {
    final isDeduction =
        label.toLowerCase().contains('fee') ||
        label.toLowerCase().contains('fine') ||
        label.toLowerCase().contains('deduction');
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0E3E30).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.86),
            blurRadius: 1,
            offset: const Offset(-1, -1),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        onChanged: onChanged,
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: AppText.body.copyWith(fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          labelText: label,
          helperText: helperText,
          prefixIcon: Icon(
            isDeduction
                ? Icons.remove_circle_outline_rounded
                : Icons.add_circle_outline_rounded,
            size: 19,
            color: isDeduction ? AppColors.error : AppColors.primary,
          ),
          prefixText: 'PKR  ',
          filled: true,
          fillColor: enabled ? Colors.white : const Color(0xFFF5FAF7),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFD7E8DE)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFD7E8DE)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF2F765F), width: 1.5),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE1ECE6)),
          ),
        ),
        validator: (v) {
          if ((v ?? '').trim().isEmpty) return 'Required';
          final parsed = double.tryParse(v!.trim());
          if (parsed == null || parsed < 0) return 'Enter valid amount';
          return null;
        },
      ),
    );
  }

  String? _normalizeAttendanceStatus(String raw) {
    final s = raw.trim().toLowerCase();
    if (s == AttendanceStatus.present.toLowerCase() ||
        s == AttendanceStatus.onDuty.toLowerCase()) {
      return AttendanceStatus.present;
    }
    if (s == AttendanceStatus.late.toLowerCase() || s == 'latearrival') {
      return AttendanceStatus.late;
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

class _SalaryExcelRow {
  const _SalaryExcelRow({
    required this.userId,
    required this.employeeName,
    required this.employeeId,
    required this.late,
    required this.absent,
    required this.attendance,
    required this.baseSalary,
    required this.lateFine,
    required this.breakFine,
    required this.leaveFine,
    required this.deduction,
    required this.department,
    required this.cnic,
    required this.bankName,
    required this.accountNumber,
    required this.tamperedDataFine,
    required this.incomeTax,
    required this.tamperedDataRisk,
    required this.netPay,
  });

  final String userId;
  final String employeeName;
  final String employeeId;
  final int late;
  final int absent;
  final int attendance;
  final double baseSalary;
  final double lateFine;
  final double breakFine;
  final double leaveFine;
  final double deduction;
  final String department;
  final String cnic;
  final String bankName;
  final String accountNumber;
  final double tamperedDataFine;
  final double incomeTax;
  final bool tamperedDataRisk;
  final double netPay;

  double get payrollFine => lateFine + breakFine + leaveFine;

  double get totalDeductions =>
      payrollFine + deduction + tamperedDataFine + incomeTax;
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

class _PayrollMetricsGrid extends StatelessWidget {
  const _PayrollMetricsGrid({
    required this.employees,
    required this.attendanceRecords,
    required this.savedAdjustments,
    required this.animation,
  });

  final int employees;
  final int attendanceRecords;
  final int savedAdjustments;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        icon: Icons.groups_2_outlined,
        label: 'ACTIVE EMPLOYEES',
        value: '$employees',
        detail: 'Included in this payroll',
        color: AppColors.primary,
      ),
      (
        icon: Icons.fact_check_outlined,
        label: 'ATTENDANCE RECORDS',
        value: '$attendanceRecords',
        detail: 'Synced for this month',
        color: const Color(0xFF1683A8),
      ),
      (
        icon: Icons.tune_rounded,
        label: 'SAVED ADJUSTMENTS',
        value: '$savedAdjustments',
        detail: 'Payroll overrides stored',
        color: const Color(0xFFB46A17),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760 ? 3 : 1;
        final width = columns == 3
            ? (constraints.maxWidth - 24) / 3
            : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 10,
          children: items.asMap().entries.map((entry) {
            final item = entry.value;
            final itemAnimation = CurvedAnimation(
              parent: animation,
              curve: Interval(
                (.08 + (entry.key * .1)).clamp(0.0, .45),
                (.48 + (entry.key * .1)).clamp(.5, 1.0),
                curve: Curves.easeOutCubic,
              ),
            );
            return SizedBox(
              width: width,
              child: FadeTransition(
                opacity: itemAnimation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, .18),
                    end: Offset.zero,
                  ).animate(itemAnimation),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: const Color(0xFFDCE8E1)),
                      boxShadow: [
                        BoxShadow(
                          color: item.color.withValues(alpha: .08),
                          blurRadius: 17,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: item.color.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(item.icon, color: item.color, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.label,
                                style: AppText.label.copyWith(
                                  color: AppColors.textHint,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .45,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    item.value,
                                    style: AppText.h2.copyWith(
                                      color: item.color,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 2),
                                      child: Text(
                                        item.detail,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppText.label.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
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
            );
          }).toList(),
        );
      },
    );
  }
}

class _PayrollHeaderLabel extends StatelessWidget {
  const _PayrollHeaderLabel({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _headerWidthFor(title),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .35,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(
                    color: Colors.white.withValues(alpha: 0.66),
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  double _headerWidthFor(String title) {
    return switch (title) {
      'EMPLOYEE' => 210,
      'ATTENDANCE' => 168,
      'EARNINGS' => 170,
      'DEDUCTIONS' => 244,
      'NET PAY' => 150,
      'ACTION' => 190,
      _ => 120,
    };
  }
}

class _PayrollIdentityCell extends StatelessWidget {
  const _PayrollIdentityCell({
    required this.name,
    required this.role,
    required this.animation,
  });
  final String name;
  final String role;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-.15, 0),
          end: Offset.zero,
        ).animate(animation),
        child: SizedBox(
          width: 218,
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFDDF1E7), Color(0xFFF0F8F4)],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFFC7E2D3)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF155A46).withValues(alpha: 0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    initial,
                    style: AppText.body.copyWith(
                      color: const Color(0xFF155A46),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodySmall.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF24382F),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _RoleBadge(role: role),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttendanceGroupCell extends StatelessWidget {
  const _AttendanceGroupCell({
    required this.present,
    required this.absent,
    required this.late,
  });

  final int present;
  final int absent;
  final int late;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Row(
        children: [
          Expanded(
            child: _MetricPill(
              label: 'Present',
              value: present,
              color: AppColors.success,
              tooltip: 'Present days',
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: _MetricPill(
              label: 'Absent',
              value: absent,
              color: absent > 0 ? AppColors.error : AppColors.textSecondary,
              tooltip: 'Absent days',
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: _MetricPill(
              label: 'Late',
              value: late,
              color: late > 0
                  ? const Color(0xFFE06A1B)
                  : AppColors.textSecondary,
              tooltip: 'Late days',
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.color,
    required this.tooltip,
  });

  final String label;
  final int value;
  final Color color;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.075),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: color.withValues(alpha: 0.16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$value',
              style: AppText.bodySmall.copyWith(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.label.copyWith(
                color: color.withValues(alpha: 0.82),
                fontSize: 8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EarningsGroupCell extends StatelessWidget {
  const _EarningsGroupCell({
    required this.salary,
    required this.commission,
    required this.formatter,
    required this.commissionAvailable,
  });

  final double salary;
  final double commission;
  final NumberFormat formatter;
  final bool commissionAvailable;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CompactMoneyLine(label: 'Base', value: salary, formatter: formatter),
          const SizedBox(height: 6),
          if (commissionAvailable)
            _CompactMoneyLine(
              label: 'Commission',
              value: commission,
              formatter: formatter,
              color: commission > 0 ? AppColors.success : null,
            )
          else
            Text(
              'No commission',
              style: AppText.label.copyWith(
                color: AppColors.textHint,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

class DeductionsGroupCell extends StatelessWidget {
  const DeductionsGroupCell({
    super.key,
    required this.lateFine,
    required this.breakFine,
    required this.leaveFine,
    required this.absentDeduction,
    this.tamperedDataFine = 0,
    required this.formatter,
  });

  final double lateFine;
  final double breakFine;
  final double leaveFine;
  final double absentDeduction;
  final double tamperedDataFine;
  final NumberFormat formatter;

  @override
  Widget build(BuildContext context) {
    final items = <MapEntry<String, double>>[
      MapEntry('Late', lateFine),
      MapEntry('Break', breakFine),
      MapEntry('Leave', leaveFine),
      MapEntry('Absent', absentDeduction),
      MapEntry('Tampered', tamperedDataFine),
    ];
    final active = items.where((item) => item.value > 0).toList();
    if (active.isEmpty) {
      return SizedBox(
        width: 236,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF7FAF8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDDE9E2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle_rounded,
                size: 15,
                color: AppColors.success.withValues(alpha: .82),
              ),
              const SizedBox(width: 7),
              Text(
                'No deductions',
                style: AppText.label.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return SizedBox(
      width: 225,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: active
            .map(
              (item) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.10),
                  ),
                ),
                child: Text(
                  '${item.key} âˆ’${formatter.format(item.value)}',
                  style: AppText.label.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _CleanDeductionsGroupCell extends StatelessWidget {
  const _CleanDeductionsGroupCell({
    required this.lateFine,
    required this.breakFine,
    required this.leaveFine,
    required this.absentDeduction,
    required this.tamperedDataFine,
    required this.incomeTax,
    required this.formatter,
  });

  final double lateFine;
  final double breakFine;
  final double leaveFine;
  final double absentDeduction;
  final double tamperedDataFine;
  final double incomeTax;
  final NumberFormat formatter;

  @override
  Widget build(BuildContext context) {
    final items = <MapEntry<String, double>>[
      MapEntry('Late', lateFine),
      MapEntry('Break', breakFine),
      MapEntry('Leave', leaveFine),
      MapEntry('Absent', absentDeduction),
      MapEntry('Tampered', tamperedDataFine),
      MapEntry('Income tax', incomeTax),
    ].where((item) => item.value > 0).toList();

    if (items.isEmpty) {
      return SizedBox(
        width: 236,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF7FAF8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDDE9E2)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                size: 15,
                color: AppColors.success.withValues(alpha: .82),
              ),
              const SizedBox(width: 7),
              Text(
                'No deductions',
                style: AppText.label.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      width: 236,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBFA),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF4D6D3)),
        ),
        child: Wrap(
          spacing: 7,
          runSpacing: 7,
          children: items
              .map(
                (item) => _CleanDeductionChip(
                  label: item.key,
                  value: item.value,
                  formatter: formatter,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _CleanDeductionChip extends StatelessWidget {
  const _CleanDeductionChip({
    required this.label,
    required this.value,
    required this.formatter,
  });

  final String label;
  final double value;
  final NumberFormat formatter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.075),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.12)),
      ),
      child: Text(
        '$label - ${formatter.format(value)}',
        style: AppText.label.copyWith(
          color: AppColors.error,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _CompactMoneyLine extends StatelessWidget {
  const _CompactMoneyLine({
    required this.label,
    required this.value,
    required this.formatter,
    this.color,
  });

  final String label;
  final double value;
  final NumberFormat formatter;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: AppText.label.copyWith(color: AppColors.textSecondary),
        ),
        Text(
          'PKR ${formatter.format(value)}',
          style: AppText.bodySmall.copyWith(
            color: color ?? AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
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
        _salaryRoleDisplayLabel(role),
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

String _salaryRoleDisplayLabel(String role) {
  final label = officeRoleDisplayName(role).trim();
  if (label.isNotEmpty && label != role.trim()) return label.toUpperCase();
  final clean = role.trim();
  if (clean.isEmpty || clean == '-') return clean;
  return clean
      .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
      .split(RegExp(r'[\s_-]+'))
      .where((part) => part.isNotEmpty)
      .map(
        (part) => part.length <= 3
            ? part.toUpperCase()
            : part[0].toUpperCase() + part.substring(1).toLowerCase(),
      )
      .join(' ')
      .toUpperCase();
}

class _NetPayCell extends StatelessWidget {
  const _NetPayCell({required this.value, required this.formatter});

  final double value;
  final NumberFormat formatter;

  @override
  Widget build(BuildContext context) {
    final color = value < 0
        ? AppColors.error
        : value > 0
        ? AppColors.success
        : AppColors.textSecondary;
    return Container(
      constraints: const BoxConstraints(minWidth: 116),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.11),
            color.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TAKE HOME',
            style: AppText.label.copyWith(
              color: color.withValues(alpha: 0.78),
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'PKR ${formatter.format(value)}',
            style: AppText.bodySmall.copyWith(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar({
    required this.entrance,
    required this.ambient,
    required this.month,
    required this.onPrev,
    required this.onNext,
  });

  final Animation<double> entrance;
  final Animation<double> ambient;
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
    return AnimatedBuilder(
      animation: Listenable.merge([entrance, ambient]),
      builder: (context, _) {
        final reveal = Curves.easeOutCubic.transform(entrance.value);
        return Transform.translate(
          offset: Offset(0, 18 * (1 - reveal)),
          child: Opacity(
            opacity: entrance.value,
            child: Container(
              height: 132,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF0B4033),
                    Color(0xFF176149),
                    Color(0xFF388A69),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24104F3A),
                    blurRadius: 22,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -65 + (ambient.value * 20),
                    top: -125 + (ambient.value * 12),
                    child: const _PayrollRing(size: 250),
                  ),
                  Positioned(
                    right: 260 - (ambient.value * 15),
                    bottom: -115 + (ambient.value * 10),
                    child: const _PayrollRing(size: 180),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                    child: Row(
                      children: [
                        Transform.scale(
                          scale: 1 + (ambient.value * .05),
                          child: Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(19),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .18),
                              ),
                            ),
                            child: const Icon(
                              Icons.payments_outlined,
                              color: Colors.white,
                              size: 29,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Salary Logs',
                                style: AppText.h2.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Attendance-linked payroll management',
                                style: AppText.bodySmall.copyWith(
                                  color: Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'LIVE PAYROLL CALCULATION',
                                  style: TextStyle(
                                    color: Color(0xFFB9F6D6),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: .7,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .12),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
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
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'PAYROLL MONTH',
                                      style: TextStyle(
                                        color: AppColors.textHint,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: .6,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.calendar_month_outlined,
                                          size: 17,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${_months[month.month - 1]} ${month.year}',
                                          style: AppText.body.copyWith(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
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
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PayrollRing extends StatelessWidget {
  const _PayrollRing({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: .07),
          width: 2,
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

String _safeFileName(String value) {
  final clean = value
      .trim()
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
  return clean.isEmpty ? 'salary_report' : clean.toLowerCase();
}

String _salaryReportPeriodLabel(DateTime month) {
  final start = DateTime(month.year, month.month);
  final now = DateTime.now();
  final isCurrentMonth = now.year == month.year && now.month == month.month;
  final end = isCurrentMonth ? now : DateTime(month.year, month.month + 1, 0);
  final formatter = DateFormat('dd MMM yyyy');
  return '${formatter.format(start)} - ${formatter.format(end)}';
}

void _setStyledCell(
  Sheet sheet,
  int rowIndex,
  int columnIndex,
  CellValue value,
  CellStyle style,
) {
  final cell = sheet.cell(
    CellIndex.indexByColumnRow(columnIndex: columnIndex, rowIndex: rowIndex),
  );
  cell.value = value;
  cell.cellStyle = style;
}

void _mergeAndStyle(
  Sheet sheet,
  String startCell,
  String endCell,
  CellValue value,
  CellStyle style,
) {
  final startIndex = CellIndex.indexByString(startCell);
  sheet.merge(startIndex, CellIndex.indexByString(endCell));
  final cell = sheet.cell(startIndex);
  cell.value = value;
  cell.cellStyle = style;
}

void _styleRow(
  Sheet sheet,
  int rowIndex,
  int startColumn,
  int endColumn,
  CellStyle style,
) {
  for (var columnIndex = startColumn; columnIndex <= endColumn; columnIndex++) {
    sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: columnIndex,
                rowIndex: rowIndex,
              ),
            )
            .cellStyle =
        style;
  }
}

void _styleCells(
  Sheet sheet,
  int rowIndex,
  List<int> columnIndexes,
  CellStyle style,
) {
  for (final columnIndex in columnIndexes) {
    sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: columnIndex,
                rowIndex: rowIndex,
              ),
            )
            .cellStyle =
        style;
  }
}
