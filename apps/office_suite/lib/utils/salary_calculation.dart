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
  if (absentCount <= 0 || monthlySalary <= 0) return 0;
  return dailySalaryRate(
        monthlySalary: monthlySalary,
        month: month,
        joined: joined,
      ) *
      absentCount;
}
