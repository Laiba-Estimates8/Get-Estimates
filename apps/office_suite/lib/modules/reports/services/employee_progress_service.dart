import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/modules/reports/models/employee_progress_report.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/utils/payroll_attendance_metrics.dart';
import 'package:office_suite/utils/salary_calculation.dart';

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
      final attendance = attendanceByUser[userDoc.id] ?? const [];

      final metrics = calculatePayrollAttendanceMetrics(
        month: month,
        user: user,
        attendance: attendance,
        roleTiming: timing,
        parseNum: _number,
      );

      final salary = salaryByUser[userDoc.id] ?? const {};
      final monthlySalary = resolvedMonthlySalary(
        user: user,
        log: salary,
        month: month,
        parseNum: _number,
      );
      final lateFine = resolvedLateFine(lateCount: metrics.late);
      final breakFine = salary.containsKey('breakFine')
          ? _number(salary['breakFine'])
          : metrics.recordedBreakFine;
      final leaveFine = _number(salary['leaveFine']);
      final absentFine = resolvedAbsentDeduction(
        log: salary,
        monthlySalary: monthlySalary,
        absentCount: metrics.absent,
        month: month,
        joined: joiningDateFromUser(user),
        parseNum: _number,
      );
      final reasons = <FineReasonItem>[
        if (lateFine > 0)
          FineReasonItem(
            label: 'Late arrival',
            reason: metrics.lateReasons.isEmpty
                ? '${metrics.late} late ${metrics.late == 1 ? 'day' : 'days'} recorded'
                : metrics.lateReasons.join(', '),
            amount: lateFine,
          ),
        if (breakFine > 0)
          FineReasonItem(
            label: 'Break fine',
            reason: metrics.breakReasons.isEmpty
                ? 'Break policy adjustment'
                : metrics.breakReasons.join(', '),
            amount: breakFine,
          ),
        if (leaveFine > 0)
          FineReasonItem(
            label: 'Leave fine',
            reason:
                '${metrics.leave} leave ${metrics.leave == 1 ? 'day' : 'days'} recorded',
            amount: leaveFine,
          ),
        if (absentFine > 0)
          FineReasonItem(
            label: 'Absence deduction',
            reason:
                '${metrics.absent} absent ${metrics.absent == 1 ? 'day' : 'days'} recorded',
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
          present: metrics.present,
          absent: metrics.absent,
          late: metrics.late,
          leave: metrics.leave,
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
}
