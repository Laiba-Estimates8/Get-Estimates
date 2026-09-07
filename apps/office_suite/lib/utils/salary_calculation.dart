import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/utils/fbr_salary_tax.dart';

/// Reads the employee join date (`joinedAt`, falling back to `createdAt`).
DateTime? joiningDateFromUser(Map<String, dynamic> user) {
  return _asDate(user['joinedAt']) ?? _asDate(user['createdAt']);
}

DateTime? _asDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

const double officeSuiteLateFinePerDay = 450;

double resolvedLateFine({required int lateCount}) {
  if (lateCount <= 0) return 0;
  return lateCount * officeSuiteLateFinePerDay;
}

DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

/// Calendar payroll days in [month] counting from the join date (inclusive).
int payableDaysInMonth(DateTime month, DateTime? joined) {
  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  final monthStart = DateTime(month.year, month.month, 1);
  final monthEnd = DateTime(month.year, month.month, daysInMonth);

  if (joined == null) return daysInMonth;

  final join = _dateOnly(joined);
  if (join.isAfter(monthEnd)) return 0;
  if (!join.isAfter(monthStart)) return daysInMonth;

  return monthEnd.day - join.day + 1;
}

/// Payroll working days in [month], counting from join date and excluding Sundays.
int payableWorkingDaysExcludingSundays(DateTime month, DateTime? joined) {
  final monthStart = DateTime(month.year, month.month, 1);
  final monthEnd = DateTime(month.year, month.month + 1, 0);
  final start = joined == null || !_dateOnly(joined).isAfter(monthStart)
      ? monthStart
      : _dateOnly(joined);
  if (start.isAfter(monthEnd)) return 0;

  var days = 0;
  for (
    var date = start;
    !date.isAfter(monthEnd);
    date = date.add(const Duration(days: 1))
  ) {
    if (date.weekday == DateTime.sunday) continue;
    days++;
  }
  return days;
}

/// Monthly salary pro-rated from the employee's joining date within [month].
double proratedMonthlySalary({
  required double baseSalary,
  required DateTime month,
  DateTime? joined,
}) {
  if (baseSalary <= 0) return 0;

  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  final payableDays = payableDaysInMonth(month, joined);
  if (payableDays <= 0) return 0;
  if (payableDays >= daysInMonth) return baseSalary;

  return (baseSalary / daysInMonth) * payableDays;
}

/// Daily rate used for absent deductions (based on payable days in the month).
double dailySalaryRate({
  required double monthlySalary,
  required DateTime month,
  DateTime? joined,
}) {
  final payableDays = payableWorkingDaysExcludingSundays(month, joined);
  if (payableDays <= 0 || monthlySalary <= 0) return 0;
  return monthlySalary / payableDays;
}

/// Whether attendance on [date] should count toward payroll for this employee.
bool countsForPayrollDay(DateTime date, DateTime? joined) {
  if (joined == null) return true;
  return !_dateOnly(date).isBefore(_dateOnly(joined));
}

/// Manual salary log value, otherwise base salary pro-rated from joining date.
double resolvedMonthlySalary({
  required Map<String, dynamic> user,
  required Map<String, dynamic> log,
  required DateTime month,
  required double Function(dynamic value) parseNum,
  bool hasSavedOverride = false,
}) {
  final manual = parseNum(log['salary']);
  final hasManualOverride =
      hasSavedOverride || _toBool(log['salaryManualOverride']);
  if (hasManualOverride && manual > 0) return manual;

  return proratedMonthlySalary(
    baseSalary: parseNum(user['baseSalary']),
    month: month,
    joined: joiningDateFromUser(user),
  );
}

/// Saved absent deduction, otherwise daily rate × absent days in payable period.
bool _toBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    return normalized == 'true' || normalized == '1' || normalized == 'yes';
  }
  return false;
}

double resolvedAbsentDeduction({
  required Map<String, dynamic> log,
  required double monthlySalary,
  required int absentCount,
  required DateTime month,
  DateTime? joined,
  required double Function(dynamic value) parseNum,
  bool hasSavedOverride = false,
}) {
  final hasManualOverride =
      hasSavedOverride || _toBool(log['absentDeductionManualOverride']);
  if (hasManualOverride) return parseNum(log['absentDeduction']);
  if (absentCount <= 0 || monthlySalary <= 0) return 0;
  return dailySalaryRate(
        monthlySalary: monthlySalary,
        month: month,
        joined: joined,
      ) *
      absentCount;
}

class PayrollAmounts {
  const PayrollAmounts({
    required this.salary,
    required this.commission,
    required this.lateFine,
    required this.breakFine,
    required this.leaveFine,
    required this.absentDeduction,
    required this.tamperedDataFine,
    required this.incomeTax,
  });

  final double salary;
  final double commission;
  final double lateFine;
  final double breakFine;
  final double leaveFine;
  final double absentDeduction;
  final double tamperedDataFine;
  final double incomeTax;

  double get totalDeductions =>
      lateFine +
      breakFine +
      leaveFine +
      absentDeduction +
      tamperedDataFine +
      incomeTax;

  double get netPay => salary + commission - totalDeductions;
}

bool isPayrollCommissionRole(String role) {
  final key = role.trim().toLowerCase();
  return key == 'mag' ||
      key == 'magmanager' ||
      key == 'salesmanager' ||
      key == 'fse';
}

/// Shared amounts for salary logs, exports, payslips, and finance.
PayrollAmounts resolvePayrollAmounts({
  required Map<String, dynamic> user,
  required Map<String, dynamic> log,
  required DateTime month,
  required int lateCount,
  required int absentCount,
  required double recordedBreakFine,
  required double Function(dynamic value) parseNum,
}) {
  final salary = resolvedMonthlySalary(
    user: user,
    log: log,
    month: month,
    parseNum: parseNum,
    hasSavedOverride: log['salaryManualOverride'] == true,
  );

  final commission =
      isPayrollCommissionRole((user['role'] ?? log['role'] ?? '').toString())
      ? parseNum(log['commission'])
      : 0.0;
  return PayrollAmounts(
    salary: salary,
    commission: commission,
    lateFine: log.containsKey('lateFee')
        ? parseNum(log['lateFee'])
        : resolvedLateFine(lateCount: lateCount),
    breakFine: log.containsKey('breakFine')
        ? parseNum(log['breakFine'])
        : recordedBreakFine,
    leaveFine: parseNum(log['leaveFine']),
    absentDeduction: resolvedAbsentDeduction(
      log: log,
      monthlySalary: salary,
      absentCount: absentCount,
      month: month,
      joined: joiningDateFromUser(user),
      parseNum: parseNum,
      hasSavedOverride: log['absentDeductionManualOverride'] == true,
    ),
    tamperedDataFine: parseNum(log['tamperedDataFine']),
    incomeTax: monthlySalariedIncomeTax(salary + commission),
  );
}
