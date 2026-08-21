import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/utils/payroll_attendance_backend.dart';

class HrPayrollService {
  HrPayrollService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Map<String, Object?> _traceFields(
    String? traceId, [
    Map<String, Object?> fields = const <String, Object?>{},
  ]) {
    return <String, Object?>{
      if (traceId != null && traceId.trim().isNotEmpty) 'traceId': traceId,
      ...fields,
    };
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  streamOfficeStaffUsers() {
    OfficeSuiteLogger.hr('HrPayrollService streamOfficeStaffUsers subscribe');
    OfficeSuiteLogger.firestore(
      'users query start for payroll where role in officeStaffRoles',
    );
    return UserManagementService()
        .getOfficeStaffStream()
        .map((users) {
          final payrollUsers = users
              .where((doc) => !isExcludedFromPayroll(doc.data()))
              .toList(growable: false);
          OfficeSuiteLogger.hr(
            'HrPayrollService streamOfficeStaffUsers docs=${payrollUsers.length} '
            'excluded=${users.length - payrollUsers.length}',
          );
          return payrollUsers;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'HrPayrollService streamOfficeStaffUsers error=$error',
          );
          OfficeSuiteLogger.firestore(
            'users payroll query error stack=$stackTrace',
          );
        });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamAttendanceForRange({
    required DateTime start,
    required DateTime end,
    String? userId,
  }) {
    OfficeSuiteLogger.hr(
      'HrPayrollService streamAttendanceForRange subscribe '
      'start=$start end=$end userId=${userId ?? ''}',
    );
    OfficeSuiteLogger.firestore(
      'attendance query start start=$start end=$end userId=${userId ?? ''}',
    );
    var query = _db
        .collection('attendance')
        .where('checkIn', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('checkIn', isLessThanOrEqualTo: Timestamp.fromDate(end));
    if (userId != null && userId.trim().isNotEmpty) {
      query = query.where('userId', isEqualTo: userId.trim());
    }
    return query
        .snapshots()
        .map((snap) {
          OfficeSuiteLogger.hr(
            'HrPayrollService streamAttendanceForRange docs=${snap.docs.length} '
            'start=$start end=$end userId=${userId ?? ''}',
          );
          return snap;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'HrPayrollService streamAttendanceForRange error userId=${userId ?? ''} error=$error',
          );
          OfficeSuiteLogger.firestore(
            'attendance range query error stack=$stackTrace',
          );
        });
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  streamAttendanceRecordsForRange({
    required DateTime start,
    required DateTime end,
    String? userId,
  }) {
    OfficeSuiteLogger.hr(
      'HrPayrollService streamAttendanceRecordsForRange subscribe '
      'start=$start end=$end userId=${userId ?? ''}',
    );
    OfficeSuiteLogger.firestore(
      'attendance live collection scan start=$start end=$end userId=${userId ?? ''}',
    );
    return _db
        .collection('attendance')
        .snapshots()
        .map((snap) {
          final docs = snap.docs.where((doc) {
            final data = doc.data();
            if (!payrollAttendanceRecordIsInRange(
              data,
              start: start,
              end: end,
            )) {
              return false;
            }
            final requestedUserId = userId?.trim();
            if (requestedUserId == null || requestedUserId.isEmpty) {
              return true;
            }
            return payrollAttendanceRecordAliases(
              data,
            ).contains(requestedUserId);
          }).toList();
          OfficeSuiteLogger.hr(
            'HrPayrollService streamAttendanceRecordsForRange docs=${docs.length} '
            'rawDocs=${snap.docs.length} start=$start end=$end userId=${userId ?? ''}',
          );
          return docs;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'HrPayrollService streamAttendanceRecordsForRange error userId=${userId ?? ''} error=$error',
          );
          OfficeSuiteLogger.firestore(
            'attendance records range stream error stack=$stackTrace',
          );
        });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamSalaryLogsForMonth(
    String monthKey,
  ) {
    OfficeSuiteLogger.hr(
      'HrPayrollService streamSalaryLogsForMonth subscribe monthKey=$monthKey',
    );
    OfficeSuiteLogger.firestore('salary_logs query start month=$monthKey');
    return _db
        .collection('salary_logs')
        .where('month', isEqualTo: monthKey)
        .snapshots()
        .map((snap) {
          OfficeSuiteLogger.hr(
            'HrPayrollService streamSalaryLogsForMonth docs=${snap.docs.length} monthKey=$monthKey',
          );
          return snap;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'HrPayrollService streamSalaryLogsForMonth error monthKey=$monthKey error=$error',
          );
          OfficeSuiteLogger.firestore(
            'salary_logs query error month=$monthKey stack=$stackTrace',
          );
        });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamOfficeTiming() {
    OfficeSuiteLogger.hr('HrPayrollService streamOfficeTiming subscribe');
    OfficeSuiteLogger.firestore('office_timing query start');
    return _db
        .collection('office_timing')
        .snapshots()
        .map((snap) {
          OfficeSuiteLogger.hr(
            'HrPayrollService streamOfficeTiming docs=${snap.docs.length}',
          );
          return snap;
        })
        .handleError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'HrPayrollService streamOfficeTiming error=$error',
          );
          OfficeSuiteLogger.firestore(
            'office_timing query error stack=$stackTrace',
          );
        });
  }

  Future<void> saveSalaryLog({
    required String userId,
    required String role,
    required String monthKey,
    required double salary,
    required bool salaryManualOverride,
    required double commission,
    required double lateFee,
    required double breakFine,
    required double leaveFine,
    required double absentDeduction,
    required bool absentDeductionManualOverride,
    required double tamperedDataFine,
    String? tamperedDataFineAppliedByRole,
    String? traceId,
  }) {
    final docId = '${userId}_$monthKey';
    final activeTraceId = traceId ?? OfficeSuiteLogger.ensureTraceId('salary');
    OfficeSuiteLogger.hr(
      'HrPayrollService saveSalaryLog start docId=$docId userId=$userId role=$role monthKey=$monthKey',
      fields: _traceFields(activeTraceId),
    );
    OfficeSuiteLogger.info(
      'firestore_write_start',
      _traceFields(activeTraceId, <String, Object?>{
        'feature': 'hr',
        'collection': 'salary_logs',
        'docId': docId,
        'action': 'save_salary_log',
        'uid': userId,
        'monthKey': monthKey,
      }),
    );
    return _db
        .collection('salary_logs')
        .doc(docId)
        .set({
          'userId': userId,
          'role': role,
          'month': monthKey,
          'salary': salary,
          'salaryManualOverride': salaryManualOverride,
          'commission': commission,
          'lateFee': lateFee,
          'breakFine': breakFine,
          'leaveFine': leaveFine,
          'absentDeduction': absentDeduction,
          'absentDeductionManualOverride': absentDeductionManualOverride,
          'tamperedDataFine': tamperedDataFine,
          if (tamperedDataFine > 0)
            'tamperedDataFineAppliedByRole': tamperedDataFineAppliedByRole,
          if (tamperedDataFine <= 0)
            'tamperedDataFineAppliedByRole': FieldValue.delete(),
          if (tamperedDataFine > 0)
            'tamperedDataFineAppliedAt': FieldValue.serverTimestamp(),
          if (tamperedDataFine <= 0)
            'tamperedDataFineAppliedAt': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true))
        .then((_) {
          OfficeSuiteLogger.hr(
            'HrPayrollService saveSalaryLog success docId=$docId userId=$userId monthKey=$monthKey',
            fields: _traceFields(activeTraceId),
          );
          OfficeSuiteLogger.info(
            'firestore_write_success',
            _traceFields(activeTraceId, <String, Object?>{
              'feature': 'hr',
              'collection': 'salary_logs',
              'docId': docId,
              'action': 'save_salary_log',
              'uid': userId,
              'monthKey': monthKey,
            }),
          );
        })
        .catchError((error, stackTrace) {
          OfficeSuiteLogger.hr(
            'HrPayrollService saveSalaryLog error docId=$docId userId=$userId error=$error',
            fields: _traceFields(activeTraceId),
          );
          OfficeSuiteLogger.error(
            'firestore_write_error',
            _traceFields(activeTraceId, <String, Object?>{
              'feature': 'hr',
              'collection': 'salary_logs',
              'docId': docId,
              'action': 'save_salary_log',
              'uid': userId,
              'monthKey': monthKey,
            }),
            error: error,
            stackTrace: stackTrace,
          );
          throw error;
        });
  }

  Future<void> updateSalaryPaymentStatus({
    required String docId,
    required String userId,
    required String monthKey,
    required String paymentStatus,
  }) {
    return _db.collection('salary_logs').doc(docId).set({
      'userId': userId,
      'month': monthKey,
      'paymentStatus': paymentStatus,
      'paidAt': paymentStatus == 'Paid'
          ? FieldValue.serverTimestamp()
          : FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>> loadOfficeTimingForRoleKey(
    String roleKey,
  ) async {
    OfficeSuiteLogger.hr(
      'HrPayrollService loadOfficeTimingForRoleKey start roleKey=$roleKey',
    );
    final timingDoc = await _db.collection('office_timing').doc(roleKey).get();
    final timing = timingDoc.data();
    if (timing != null && timing.isNotEmpty) {
      OfficeSuiteLogger.hr(
        'HrPayrollService loadOfficeTimingForRoleKey hit roleKey=$roleKey',
      );
      return timing;
    }

    OfficeSuiteLogger.hr(
      'HrPayrollService loadOfficeTimingForRoleKey fallback roleKey=$roleKey -> general',
    );
    final fallback = await _db.collection('office_timing').doc('general').get();
    final data = fallback.data() ?? <String, dynamic>{};
    OfficeSuiteLogger.hr(
      'HrPayrollService loadOfficeTimingForRoleKey fallbackResult roleKey=$roleKey hasData=${data.isNotEmpty}',
    );
    return data;
  }

  Future<void> upsertAttendanceByDate({
    required String userId,
    required String roleKey,
    required DateTime date,
    required String status,
    String? traceId,
  }) async {
    final activeTraceId = traceId ?? OfficeSuiteLogger.ensureTraceId('salary');
    OfficeSuiteLogger.hr(
      'HrPayrollService upsertAttendanceByDate start userId=$userId roleKey=$roleKey date=$date status=$status',
      fields: _traceFields(activeTraceId),
    );
    OfficeSuiteLogger.info(
      'firestore_write_start',
      _traceFields(activeTraceId, <String, Object?>{
        'feature': 'hr',
        'collection': 'attendance',
        'action': 'upsert_attendance_by_date',
        'uid': userId,
        'status': status,
        'date': date.toIso8601String(),
      }),
    );
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = DateTime(date.year, date.month, date.day, 23, 59, 59);
    final existing = await _db
        .collection('attendance')
        .where('userId', isEqualTo: userId)
        .where('checkIn', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
        .where('checkIn', isLessThanOrEqualTo: Timestamp.fromDate(dayEnd))
        .get();
    OfficeSuiteLogger.hr(
      'HrPayrollService upsertAttendanceByDate existingDocs=${existing.docs.length} userId=$userId date=$date',
      fields: _traceFields(activeTraceId),
    );

    final timing = await loadOfficeTimingForRoleKey(roleKey);
    final startHour = (timing['startHour'] as num?)?.toInt() ?? 9;
    final startMinute = (timing['startMinute'] as num?)?.toInt() ?? 0;
    final endHour = (timing['endHour'] as num?)?.toInt() ?? 18;
    final endMinute = (timing['endMinute'] as num?)?.toInt() ?? 0;
    final graceMinutes = (timing['graceMinutes'] as num?)?.toInt() ?? 15;

    Timestamp checkInTs;
    Timestamp? checkOutTs;
    if (status == AttendanceStatus.present || status == AttendanceStatus.late) {
      final checkIn = DateTime(
        date.year,
        date.month,
        date.day,
        startHour,
        status == AttendanceStatus.late
            ? startMinute + graceMinutes + 1
            : startMinute,
      );
      final checkOut = DateTime(
        date.year,
        date.month,
        date.day,
        endHour,
        endMinute,
      );
      checkInTs = Timestamp.fromDate(checkIn);
      checkOutTs = Timestamp.fromDate(checkOut);
    } else {
      checkInTs = Timestamp.fromDate(dayStart);
      checkOutTs = null;
    }
    final isLateStatus = status == AttendanceStatus.late;
    final lateFields = <String, Object?>{
      'lateArrival': isLateStatus,
      'lateCheckIn': isLateStatus,
      'isLate': isLateStatus,
      'lateArrivalFineAmount': isLateStatus ? 450 : 0,
      'lateArrivalFineReason': isLateStatus ? 'Marked late by HR' : null,
    };

    if (existing.docs.isEmpty) {
      await _db.collection('attendance').add({
        'userId': userId,
        'date': Timestamp.fromDate(dayStart),
        'checkIn': checkInTs,
        'checkOut': checkOutTs,
        'status': status,
        'latitude': null,
        'longitude': null,
        ...lateFields,
      });
      OfficeSuiteLogger.hr(
        'HrPayrollService upsertAttendanceByDate created userId=$userId date=$date status=$status',
        fields: _traceFields(activeTraceId),
      );
      OfficeSuiteLogger.info(
        'firestore_write_success',
        _traceFields(activeTraceId, <String, Object?>{
          'feature': 'hr',
          'collection': 'attendance',
          'action': 'upsert_attendance_by_date',
          'uid': userId,
          'status': status,
          'date': date.toIso8601String(),
          'mode': 'create',
        }),
      );
      return;
    }

    final docs = [...existing.docs];
    docs.sort((a, b) {
      final aTs = (a.data()['checkIn'] as Timestamp?)?.toDate();
      final bTs = (b.data()['checkIn'] as Timestamp?)?.toDate();
      if (aTs == null || bTs == null) return 0;
      return bTs.compareTo(aTs);
    });

    await docs.first.reference.update({
      'date': Timestamp.fromDate(dayStart),
      'checkIn': checkInTs,
      'checkOut': checkOutTs,
      'status': status,
      ...lateFields,
    });
    OfficeSuiteLogger.hr(
      'HrPayrollService upsertAttendanceByDate updated docId=${docs.first.id} userId=$userId date=$date status=$status',
      fields: _traceFields(activeTraceId),
    );
    OfficeSuiteLogger.info(
      'firestore_write_success',
      _traceFields(activeTraceId, <String, Object?>{
        'feature': 'hr',
        'collection': 'attendance',
        'docId': docs.first.id,
        'action': 'upsert_attendance_by_date',
        'uid': userId,
        'status': status,
        'date': date.toIso8601String(),
        'mode': 'update',
      }),
    );

    if (docs.length > 1) {
      for (var i = 1; i < docs.length; i++) {
        await docs[i].reference.delete();
        OfficeSuiteLogger.hr(
          'HrPayrollService upsertAttendanceByDate deletedDuplicate docId=${docs[i].id} userId=$userId date=$date',
          fields: _traceFields(activeTraceId),
        );
      }
    }
  }
}
