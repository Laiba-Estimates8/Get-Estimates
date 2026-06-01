import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads the employee join date (`joinedAt`, falling back to `createdAt`).
DateTime? joiningDateFromUser(Map<String, dynamic> user) {
  return _asDate(user['joinedAt']) ?? _asDate(user['createdAt']);
}

DateTime? _asDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

/// Payroll days in [month] counting from the join date (inclusive).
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
  final payableDays = payableDaysInMonth(month, joined);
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
}) {
  final manual = parseNum(log['salary']);
  if (manual > 0) return manual;

  return proratedMonthlySalary(
    baseSalary: parseNum(user['baseSalary']),
    month: month,
    joined: joiningDateFromUser(user),
  );
}

/// Saved absent deduction, otherwise daily rate × absent days in payable period.
double resolvedAbsentDeduction({
  required Map<String, dynamic> log,
  required double monthlySalary,
  required int absentCount,
  required DateTime month,
  DateTime? joined,
  required double Function(dynamic value) parseNum,
  bool hasSavedOverride = false,
}) {
  if (hasSavedOverride) {
    return parseNum(log['absentDeduction']);
  }
  final saved = parseNum(log['absentDeduction']);
  if (saved > 0) return saved;

  final rate = dailySalaryRate(
    monthlySalary: monthlySalary,
    month: month,
    joined: joined,
  );
  return rate * absentCount;
}
