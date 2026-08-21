import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/utils/pakistan_calendar.dart';
import 'package:office_suite/utils/salary_calculation.dart';

class PayrollAttendanceMetrics {
  const PayrollAttendanceMetrics({
    required this.present,
    required this.absent,
    required this.late,
    required this.leave,
    required this.recordedBreakFine,
    required this.breakLate,
    required this.lateReasons,
    required this.breakReasons,
  });

  final int present;
  final int absent;
  final int late;
  final int leave;
  final double recordedBreakFine;
  final int breakLate;
  final Set<String> lateReasons;
  final Set<String> breakReasons;

  double get lateFine => resolvedLateFine(lateCount: late);
}

PayrollAttendanceMetrics calculatePayrollAttendanceMetrics({
  required DateTime month,
  required Map<String, dynamic> user,
  required List<Map<String, dynamic>> attendance,
  required Map<String, dynamic> roleTiming,
  DateTime? now,
  double Function(dynamic value)? parseNum,
}) {
  final joined = joiningDateFromUser(user);
  final number = parseNum ?? _number;
  final statusByDay = <int, _PayrollDayStatus>{};
  final lateDays = <int>{};
  final lateReasons = <String>{};
  final breakReasons = <String>{};
  var recordedBreakFine = 0.0;
  var breakLate = 0;

  for (final item in attendance) {
    final attendanceDate = _attendanceDate(item);
    if (attendanceDate == null) continue;
    if (attendanceDate.year != month.year ||
        attendanceDate.month != month.month) {
      continue;
    }
    if (!countsForPayrollDay(attendanceDate, joined)) continue;
    if (PakistanCalendar.isOfficialOffDay(attendanceDate)) continue;

    final day = attendanceDate.day;
    final status = _normalizeStatus((item['status'] ?? '').toString());
    final isLate = _isLateAttendance(
      item,
      roleTiming: roleTiming,
      parseNum: number,
    );

    recordedBreakFine += number(item['breakFineAmount']);
    if (_isLateBreak(item, parseNum: number)) {
      breakLate++;
    }
    _addReason(
      lateReasons,
      item['lateArrivalFineReason'] ??
          item['lateReason'] ??
          item['lateReasonText'] ??
          item['latePermissionReason'],
    );
    _addReason(
      breakReasons,
      item['breakFineReason'] ?? item['breakReason'] ?? item['breakReasonText'],
    );

    final dayStatus = isLate
        ? _PayrollDayStatus.late
        : status ?? _PayrollDayStatus.present;
    final current = statusByDay[day];
    if (current == null || dayStatus.priority >= current.priority) {
      statusByDay[day] = dayStatus;
    }
    if (isLate) lateDays.add(day);
  }

  final cutoff = payrollAttendanceCutoffDateForMonth(month, now: now);
  final monthStart = DateTime(month.year, month.month);
  final monthEnd = DateTime(month.year, month.month + 1, 0);
  final inferenceEnd = cutoff.isAfter(monthEnd) ? monthEnd : cutoff;

  if (!inferenceEnd.isBefore(monthStart)) {
    for (
      var date = monthStart;
      !date.isAfter(inferenceEnd);
      date = date.add(const Duration(days: 1))
    ) {
      if (PakistanCalendar.isOfficialOffDay(date)) continue;
      if (!countsForPayrollDay(date, joined)) continue;
      statusByDay.putIfAbsent(date.day, () => _PayrollDayStatus.absent);
    }
  }

  var present = 0;
  var absent = 0;
  var late = 0;
  var leave = 0;
  for (final entry in statusByDay.entries) {
    final status = lateDays.contains(entry.key)
        ? _PayrollDayStatus.late
        : entry.value;
    switch (status) {
      case _PayrollDayStatus.present:
        present++;
      case _PayrollDayStatus.absent:
        absent++;
      case _PayrollDayStatus.late:
        late++;
      case _PayrollDayStatus.leave:
        leave++;
    }
  }

  return PayrollAttendanceMetrics(
    present: present,
    absent: absent,
    late: late,
    leave: leave,
    recordedBreakFine: recordedBreakFine,
    breakLate: breakLate,
    lateReasons: lateReasons,
    breakReasons: breakReasons,
  );
}

DateTime payrollAttendanceCutoffDateForMonth(DateTime month, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final selectedMonth = DateTime(month.year, month.month);
  final currentMonth = DateTime(current.year, current.month);
  final monthStart = DateTime(month.year, month.month);
  final monthEnd = DateTime(month.year, month.month + 1, 0);

  if (selectedMonth.isBefore(currentMonth)) return monthEnd;
  if (selectedMonth.isAfter(currentMonth)) {
    return monthStart.subtract(const Duration(days: 1));
  }

  final today = DateTime(current.year, current.month, current.day);
  final cutoff = DateTime(current.year, current.month, current.day, 17);
  return current.isBefore(cutoff)
      ? today.subtract(const Duration(days: 1))
      : today;
}

enum _PayrollDayStatus {
  absent(0),
  present(1),
  late(2),
  leave(3);

  const _PayrollDayStatus(this.priority);

  final int priority;
}

_PayrollDayStatus? _normalizeStatus(String raw) {
  final value = raw.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
  if (value.isEmpty) return null;
  if (value == 'present' ||
      value == 'onduty' ||
      value == 'checkedin' ||
      value == 'checkedout' ||
      value == 'completed') {
    return _PayrollDayStatus.present;
  }
  if (value == 'late' || value == 'latearrival') {
    return _PayrollDayStatus.late;
  }
  if (value == 'absent') return _PayrollDayStatus.absent;
  if (value == 'leave' || value == 'onleave') return _PayrollDayStatus.leave;
  return null;
}

DateTime? _attendanceDate(Map<String, dynamic> item) {
  final checkIn = (item['checkIn'] as Timestamp?)?.toDate();
  if (checkIn != null) return checkIn;
  final date = item['date'];
  if (date is Timestamp) return date.toDate();
  if (date is DateTime) return date;
  if (date is String) return DateTime.tryParse(date);
  final attendanceDate = item['attendanceDate'];
  if (attendanceDate is Timestamp) return attendanceDate.toDate();
  if (attendanceDate is DateTime) return attendanceDate;
  if (attendanceDate is String) return DateTime.tryParse(attendanceDate);
  return null;
}

bool _isLateAttendance(
  Map<String, dynamic> item, {
  required Map<String, dynamic> roleTiming,
  required double Function(dynamic value) parseNum,
}) {
  final status = _normalizeStatus((item['status'] ?? '').toString());
  if (status == _PayrollDayStatus.late) return true;
  if (status == _PayrollDayStatus.absent || status == _PayrollDayStatus.leave) {
    return false;
  }
  if (item['isLate'] == true ||
      item['late'] == true ||
      item['lateArrival'] == true ||
      item['lateCheckIn'] == true) {
    return true;
  }
  if (parseNum(item['lateArrivalFineAmount']) > 0) return true;
  final checkIn = _attendanceDate(item);
  if (checkIn == null) return false;
  final startHour = _timingInt(
    roleTiming['startHour'],
    parseNum: parseNum,
    fallback: 9,
  );
  final startMinute = _timingInt(
    roleTiming['startMinute'],
    parseNum: parseNum,
    fallback: 0,
  );
  final graceMinutes = _timingInt(
    roleTiming['graceMinutes'],
    parseNum: parseNum,
    fallback: 15,
  );
  final lateCutoff = DateTime(
    checkIn.year,
    checkIn.month,
    checkIn.day,
    startHour,
    startMinute,
  ).add(Duration(minutes: graceMinutes));
  return checkIn.isAfter(lateCutoff);
}

bool _isLateBreak(
  Map<String, dynamic> item, {
  required double Function(dynamic value) parseNum,
}) {
  if (item['breakLate'] == true ||
      item['isBreakLate'] == true ||
      item['lateBreak'] == true ||
      item['breakEndedLate'] == true ||
      item['breakEndLate'] == true ||
      item['breakReturnLate'] == true ||
      item['lateBreakReturn'] == true ||
      item['breakOverdue'] == true) {
    return true;
  }
  if (parseNum(item['breakLateMinutes']) > 0 ||
      parseNum(item['lateBreakMinutes']) > 0 ||
      parseNum(item['breakOverMinutes']) > 0 ||
      parseNum(item['breakOverdueMinutes']) > 0) {
    return true;
  }
  if (parseNum(item['breakFineAmount']) > 0) return true;
  final status = (item['breakStatus'] ?? item['breakFineStatus'] ?? '')
      .toString()
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\s_-]+'), '');
  return status == 'late' ||
      status == 'latebreak' ||
      status == 'overdue' ||
      status == 'breaklate';
}

void _addReason(Set<String> reasons, dynamic value) {
  final reason = (value ?? '').toString().trim();
  if (reason.isNotEmpty) reasons.add(reason);
}

double _number(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

int _timingInt(
  dynamic value, {
  required double Function(dynamic value) parseNum,
  required int fallback,
}) {
  if (value == null) return fallback;
  return parseNum(value).round();
}
