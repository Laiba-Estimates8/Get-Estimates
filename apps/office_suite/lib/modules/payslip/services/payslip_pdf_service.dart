import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PayslipPdfService {
  const PayslipPdfService();

  Future<void> download({
    required String employeeName,
    required String employeeId,
    required String role,
    required String month,
    required int present,
    required int absent,
    required int leave,
    required int late,
    required double baseSalary,
    required double commission,
    required double lateFine,
    required double breakFine,
    required double leaveFine,
    required double absentDeduction,
    required double tamperedDataFine,
    required double incomeTax,
    required double netPay,
  }) async {
    final logoBytes = await rootBundle.load('assets/images/app_logo.png');
    final document = pw.Document(
      title: 'Payslip - $employeeName - $month',
      author: 'Get Estimates HR',
      creator: 'Get Estimates Payroll System',
    );
    final logo = pw.MemoryImage(logoBytes.buffer.asUint8List());
    final deductions =
        lateFine +
        breakFine +
        leaveFine +
        absentDeduction +
        tamperedDataFine +
        incomeTax;
    final gross = baseSalary + commission;

    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(34),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _header(logo, _payMonthLabel(month)),
            pw.SizedBox(height: 22),
            _employeeCard(employeeName, employeeId, _departmentLabel(role)),
            pw.SizedBox(height: 18),
            pw.Text(
              'ATTENDANCE SUMMARY',
              style: pw.TextStyle(
                color: const PdfColor.fromInt(0xFF526A61),
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Row(
              children: [
                _stat('PRESENT', present, const PdfColor.fromInt(0xFF168653)),
                pw.SizedBox(width: 8),
                _stat('ABSENT', absent, const PdfColor.fromInt(0xFFCC3B3B)),
                pw.SizedBox(width: 8),
                _stat('LEAVE', leave, const PdfColor.fromInt(0xFFC47A0A)),
                pw.SizedBox(width: 8),
                _stat('LATE', late, const PdfColor.fromInt(0xFFE06A1B)),
              ],
            ),
            pw.SizedBox(height: 22),
            pw.Text(
              'SALARY STATEMENT',
              style: pw.TextStyle(
                color: const PdfColor.fromInt(0xFF526A61),
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(
                  color: const PdfColor.fromInt(0xFFDCE7E1),
                ),
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Column(
                children: [
                  _moneyRow('Base salary', baseSalary),
                  _moneyRow('Commission / additions', commission),
                  _moneyRow('Gross earnings', gross, strong: true),
                  _moneyRow('Late-arrival fine', -lateFine, deduction: true),
                  _moneyRow('Break fine', -breakFine, deduction: true),
                  _moneyRow('Leave fine', -leaveFine, deduction: true),
                  _moneyRow(
                    'Absent deduction',
                    -absentDeduction,
                    deduction: true,
                  ),
                  if (tamperedDataFine > 0)
                    _moneyRow(
                      'Tampered data fine',
                      -tamperedDataFine,
                      deduction: true,
                    ),
                  if (incomeTax > 0)
                    _moneyRow('FBR income tax', -incomeTax, deduction: true),
                  _moneyRow(
                    'Total deductions',
                    -deductions,
                    strong: true,
                    deduction: true,
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFF123C32),
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'NET PAYABLE',
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 9,
                          letterSpacing: 1.1,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Final salary after additions and deductions',
                        style: const pw.TextStyle(
                          color: PdfColor.fromInt(0xFFB8D6CA),
                          fontSize: 8,
                        ),
                      ),
                    ],
                  ),
                  pw.Text(
                    _money(netPay),
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            pw.Spacer(),
            pw.Divider(color: const PdfColor.fromInt(0xFFDCE7E1)),
            pw.SizedBox(height: 7),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'This PDF was generated by the Get Estimates payroll system',
                  style: const pw.TextStyle(
                    color: PdfColor.fromInt(0xFF718078),
                    fontSize: 7.5,
                  ),
                ),
                pw.Text(
                  'Confidential employee record',
                  style: const pw.TextStyle(
                    color: PdfColor.fromInt(0xFF718078),
                    fontSize: 7.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    final bytes = await document.save();
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'payslip_${_safe(employeeName)}_${_safe(month)}.pdf',
    );
  }

  pw.Widget _header(pw.MemoryImage logo, String month) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(18),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFF123C32),
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Row(
        children: [
          pw.Container(
            width: 48,
            height: 48,
            padding: const pw.EdgeInsets.all(6),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: pw.BorderRadius.circular(9),
            ),
            child: pw.Image(logo),
          ),
          pw.SizedBox(width: 14),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'GET ESTIMATES',
                  style: pw.TextStyle(
                    color: const PdfColor.fromInt(0xFFB8D6CA),
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'EMPLOYEE PAYSLIP',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFF285F4F),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Text(
              month,
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _employeeCard(String name, String id, String role) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFF5F9F7),
        border: pw.Border.all(color: const PdfColor.fromInt(0xFFDCE7E1)),
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(child: _identity('EMPLOYEE', name)),
          _identity('EMPLOYEE ID', id),
          pw.SizedBox(width: 34),
          _identity('ROLE / DEPARTMENT', role),
        ],
      ),
    );
  }

  pw.Widget _identity(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(
            color: PdfColor.fromInt(0xFF718078),
            fontSize: 7.5,
            letterSpacing: 0.8,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          value,
          style: pw.TextStyle(
            color: const PdfColor.fromInt(0xFF17231E),
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }

  pw.Widget _stat(String label, int value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 12),
        decoration: pw.BoxDecoration(
          color: const PdfColor.fromInt(0xFFF8FAF9),
          border: pw.Border.all(color: const PdfColor.fromInt(0xFFE1E8E4)),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          children: [
            pw.Text(
              '$value',
              style: pw.TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              label,
              style: const pw.TextStyle(
                color: PdfColor.fromInt(0xFF718078),
                fontSize: 7,
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _moneyRow(
    String label,
    double value, {
    bool strong = false,
    bool deduction = false,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColor.fromInt(0xFFE8EEEB)),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              color: const PdfColor.fromInt(0xFF3D4B45),
              fontSize: 9,
              fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            _money(value),
            style: pw.TextStyle(
              color: deduction
                  ? const PdfColor.fromInt(0xFFC33D3D)
                  : const PdfColor.fromInt(0xFF17231E),
              fontSize: 9,
              fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  String _money(double amount) {
    final absolute = amount.abs().round().toString();
    final formatted = absolute.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
    return '${amount < 0 ? '-' : ''}PKR $formatted';
  }

  String _safe(String value) => value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  String _payMonthLabel(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) {
      return monthKey;
    }
    return DateFormat('MMMM yyyy').format(DateTime(year, month));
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
                  : '${word[0].toUpperCase()}'
                        '${word.substring(1).toLowerCase()}',
            )
            .join(' ');
    }
  }
}
