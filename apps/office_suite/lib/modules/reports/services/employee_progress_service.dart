import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/modules/reports/models/employee_progress_report.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/utils/payroll_attendance_backend.dart';
import 'package:office_suite/utils/payroll_attendance_metrics.dart';
import 'package:office_suite/utils/salary_calculation.dart';

class EmployeeProgressService {
  EmployeeProgressService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<EmployeeProgressSnapshot> watchMonth(DateTime month) {
    final start = DateTime(month.year, month.month);
    final endExclusive = DateTime(month.year, month.month + 1);
    final endInclusive = endExclusive.subtract(const Duration(milliseconds: 1));
    final monthKey = '${month.year}-${month.month.toString().padLeft(2, '0')}';

    late final StreamController<EmployeeProgressSnapshot> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? usersSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? attendanceSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? salarySub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? timingSub;

    QuerySnapshot<Map<String, dynamic>>? usersSnap;
    QuerySnapshot<Map<String, dynamic>>? attendanceSnap;
    QuerySnapshot<Map<String, dynamic>>? salarySnap;
    QuerySnapshot<Map<String, dynamic>>? timingSnap;

    void emitIfReady() {
      final users = usersSnap;
      final attendance = attendanceSnap;
      final salary = salarySnap;
      final timing = timingSnap;
      if (users == null ||
          attendance == null ||
          salary == null ||
          timing == null ||
          controller.isClosed) {
        return;
      }
      controller.add(
        _buildSnapshot(
          month: month,
          users: users.docs
              .where((doc) => !isExcludedFromPayroll(doc.data()))
              .toList(growable: false),
          attendanceDocs: attendance.docs
              .where(
                (doc) => payrollAttendanceRecordIsInRange(
                  doc.data(),
                  start: start,
                  end: endInclusive,
                ),
              )
              .toList(),
          salaryDocs: salary.docs,
          timingDocs: timing.docs,
        ),
      );
    }

    controller = StreamController<EmployeeProgressSnapshot>(
      onListen: () {
        usersSub = _db
            .collection('users')
            .where('role', whereIn: kOfficeStaffRoles.toList())
            .snapshots()
            .listen((snap) {
              usersSnap = snap;
              emitIfReady();
            }, onError: controller.addError);
        attendanceSub = _db.collection('attendance').snapshots().listen((snap) {
          attendanceSnap = snap;
          emitIfReady();
        }, onError: controller.addError);
        salarySub = _db
            .collection('salary_logs')
            .where('month', isEqualTo: monthKey)
            .snapshots()
            .listen((snap) {
              salarySnap = snap;
              emitIfReady();
            }, onError: controller.addError);
        timingSub = _db.collection('office_timing').snapshots().listen((snap) {
          timingSnap = snap;
          emitIfReady();
        }, onError: controller.addError);
      },
      onCancel: () async {
        await usersSub?.cancel();
        await attendanceSub?.cancel();
        await salarySub?.cancel();
        await timingSub?.cancel();
      },
    );

    return controller.stream;
  }

  Future<EmployeeProgressSnapshot> loadMonth(DateTime month) async {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final endInclusive = end.subtract(const Duration(milliseconds: 1));
    final monthKey = '${month.year}-${month.month.toString().padLeft(2, '0')}';

    final results = await Future.wait([
      _db
          .collection('users')
          .where('role', whereIn: kOfficeStaffRoles.toList())
          .get(),
      _db.collection('attendance').get(),
      _db.collection('salary_logs').where('month', isEqualTo: monthKey).get(),
      _db.collection('office_timing').get(),
    ]);

    return _buildSnapshot(
      month: month,
      users: results[0].docs
          .where((doc) => !isExcludedFromPayroll(doc.data()))
          .toList(growable: false),
      attendanceDocs: results[1].docs
          .where(
            (doc) => payrollAttendanceRecordIsInRange(
              doc.data(),
              start: start,
              end: endInclusive,
            ),
          )
          .toList(),
      salaryDocs: results[2].docs,
      timingDocs: results[3].docs,
    );
  }

  EmployeeProgressSnapshot _buildSnapshot({
    required DateTime month,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> attendanceDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> salaryDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> timingDocs,
  }) {
    final start = DateTime(month.year, month.month);
    final attendanceByUser = groupPayrollAttendanceByUser(
      attendanceDocs: attendanceDocs,
      users: users,
    );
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
        hasSavedOverride: salary['salaryManualOverride'] == true,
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
