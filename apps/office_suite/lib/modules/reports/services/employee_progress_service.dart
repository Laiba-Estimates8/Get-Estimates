import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/modules/reports/models/employee_progress_report.dart';
import 'package:office_suite/services/user_management_service.dart';

class EmployeeProgressService {
  EmployeeProgressService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<EmployeeProgressSnapshot> loadMonth(DateTime month) async {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final monthKey = '${month.year}-${month.month.toString().padLeft(2, '0')}';

    final results = await Future.wait([
      _db
          .collection('users')
          .where('role', whereIn: kOfficeStaffRoles.toList())
          .get(),
      _db
          .collection('attendance')
          .where('checkIn', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('checkIn', isLessThan: Timestamp.fromDate(end))
          .get(),
      _db.collection('salary_logs').where('month', isEqualTo: monthKey).get(),
      _db.collection('office_timing').get(),
    ]);

    final users = results[0].docs;
    final attendanceDocs = results[1].docs;
    final salaryDocs = results[2].docs;
    final timingDocs = results[3].docs;

    final attendanceByUser = <String, List<Map<String, dynamic>>>{};
    for (final doc in attendanceDocs) {
      final data = doc.data();
      final userId = (data['userId'] ?? '').toString();
      attendanceByUser.putIfAbsent(userId, () => []).add(data);
    }
    final salaryByUser = <String, Map<String, dynamic>>{
      for (final doc in salaryDocs)
        (doc.data()['userId'] ?? '').toString(): doc.data(),
    };
    final timingByRole = <String, Map<String, dynamic>>{
      for (final doc in timingDocs) canonicalRole(doc.id): doc.data(),
    };

    final employees = <EmployeeProgressReport>[];
    for (final userDoc in users) {
      final user = userDoc.data();
      final role = (user['role'] ?? '').toString();
      final timing = timingByRole[canonicalRole(role)] ?? const {};
      final startHour = (timing['startHour'] as num?)?.toInt() ?? 9;
      final startMinute = (timing['startMinute'] as num?)?.toInt() ?? 0;
      final graceMinutes =
          (timing['graceMinutes'] as num?)?.toInt() ??
          (timing['lateGraceMinutes'] as num?)?.toInt() ??
          15;
      final lateFeePerDay =
          (timing['lateFeePerDay'] as num?)?.toDouble() ?? 100;
      final attendance = attendanceByUser[userDoc.id] ?? const [];

      var present = 0;
      var absent = 0;
      var leave = 0;
      var late = 0;
      var attendanceLateFine = 0.0;
      var attendanceBreakFine = 0.0;
      final lateReasons = <String>{};
      final breakReasons = <String>{};

      for (final item in attendance) {
        final status = (item['status'] ?? '').toString();
        final checkIn = (item['checkIn'] as Timestamp?)?.toDate();
        if (status == 'Present' || status == 'OnDuty') {
          present++;
          if (checkIn != null &&
              _isLate(
                checkIn,
                startHour: startHour,
                startMinute: startMinute,
                graceMinutes: graceMinutes,
              )) {
            late++;
          }
        } else if (status == 'Absent') {
          absent++;
        } else if (status == 'Leave') {
          leave++;
        }
        attendanceLateFine += _number(item['lateArrivalFineAmount']);
        attendanceBreakFine += _number(item['breakFineAmount']);
        _addReason(
          lateReasons,
          item['lateArrivalFineReason'] ?? item['lateReason'],
        );
        _addReason(
          breakReasons,
          item['breakFineReason'] ?? item['breakReason'],
        );
      }

      final salary = salaryByUser[userDoc.id] ?? const {};
      final lateFine = salary.containsKey('lateFee')
          ? _number(salary['lateFee'])
          : attendanceLateFine > 0
          ? attendanceLateFine
          : late * lateFeePerDay;
      final breakFine = salary.containsKey('breakFine')
          ? _number(salary['breakFine'])
          : attendanceBreakFine;
      final leaveFine = _number(salary['leaveFine']);
      final absentFine = _number(salary['absentDeduction']);
      final reasons = <FineReasonItem>[
        if (lateFine > 0)
          FineReasonItem(
            label: 'Late arrival',
            reason: lateReasons.isEmpty
                ? '$late late ${late == 1 ? 'day' : 'days'} recorded'
                : lateReasons.join(', '),
            amount: lateFine,
          ),
        if (breakFine > 0)
          FineReasonItem(
            label: 'Break fine',
            reason: breakReasons.isEmpty
                ? 'Break policy adjustment'
                : breakReasons.join(', '),
            amount: breakFine,
          ),
        if (leaveFine > 0)
          FineReasonItem(
            label: 'Leave fine',
            reason: '$leave leave ${leave == 1 ? 'day' : 'days'} recorded',
            amount: leaveFine,
          ),
        if (absentFine > 0)
          FineReasonItem(
            label: 'Absence deduction',
            reason: '$absent absent ${absent == 1 ? 'day' : 'days'} recorded',
            amount: absentFine,
          ),
      ];

      employees.add(
        EmployeeProgressReport(
          userId: userDoc.id,
          name: (user['name'] ?? user['fullName'] ?? 'Unknown').toString(),
          employeeId: (user['employeeId'] ?? user['employeeID'] ?? '')
              .toString(),
          role: role,
          present: present,
          absent: absent,
          late: late,
          leave: leave,
          totalFine: lateFine + breakFine + leaveFine + absentFine,
          fineReasons: reasons,
        ),
      );
    }
    employees.sort((a, b) => a.name.compareTo(b.name));
    return EmployeeProgressSnapshot(month: start, employees: employees);
  }

  static double _number(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

  static void _addReason(Set<String> reasons, dynamic value) {
    final reason = (value ?? '').toString().trim();
    if (reason.isNotEmpty) reasons.add(reason);
  }

  static bool _isLate(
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
}
