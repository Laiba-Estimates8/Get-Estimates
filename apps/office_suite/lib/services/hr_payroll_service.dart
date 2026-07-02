import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/core/debug/app_logger.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/services/user_management_service.dart';

class HrPayrollService {
  HrPayrollService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<QuerySnapshot<Map<String, dynamic>>> streamOfficeStaffUsers() {
    AppLogger.hr('HrPayrollService streamOfficeStaffUsers subscribe');
    AppLogger.firestore(
      'users query start for payroll where role in officeStaffRoles',
    );
    return _db
        .collection('users')
        .where('role', whereIn: kOfficeStaffRoles.toList())
        .snapshots()
        .map((snap) {
          AppLogger.hr(
            'HrPayrollService streamOfficeStaffUsers docs=${snap.docs.length}',
          );
          return snap;
        }).handleError((error, stackTrace) {
          AppLogger.hr(
            'HrPayrollService streamOfficeStaffUsers error=$error',
          );
          AppLogger.firestore(
            'users payroll query error stack=$stackTrace',
          );
        });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamAttendanceForRange({
    required DateTime start,
    required DateTime end,
    String? userId,
  }) {
    AppLogger.hr(
      'HrPayrollService streamAttendanceForRange subscribe '
      'start=$start end=$end userId=${userId ?? ''}',
    );
    AppLogger.firestore(
      'attendance query start start=$start end=$end userId=${userId ?? ''}',
    );
    var query = _db
        .collection('attendance')
        .where('checkIn', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('checkIn', isLessThanOrEqualTo: Timestamp.fromDate(end));
    if (userId != null && userId.trim().isNotEmpty) {
      query = query.where('userId', isEqualTo: userId.trim());
    }
    return query.snapshots().map((snap) {
      AppLogger.hr(
        'HrPayrollService streamAttendanceForRange docs=${snap.docs.length} '
        'start=$start end=$end userId=${userId ?? ''}',
      );
      return snap;
    }).handleError((error, stackTrace) {
      AppLogger.hr(
        'HrPayrollService streamAttendanceForRange error userId=${userId ?? ''} error=$error',
      );
      AppLogger.firestore(
        'attendance range query error stack=$stackTrace',
      );
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamSalaryLogsForMonth(
    String monthKey,
  ) {
    AppLogger.hr(
      'HrPayrollService streamSalaryLogsForMonth subscribe monthKey=$monthKey',
    );
    AppLogger.firestore(
      'salary_logs query start month=$monthKey',
    );
    return _db
        .collection('salary_logs')
        .where('month', isEqualTo: monthKey)
        .snapshots()
        .map((snap) {
          AppLogger.hr(
            'HrPayrollService streamSalaryLogsForMonth docs=${snap.docs.length} monthKey=$monthKey',
          );
          return snap;
        }).handleError((error, stackTrace) {
          AppLogger.hr(
            'HrPayrollService streamSalaryLogsForMonth error monthKey=$monthKey error=$error',
          );
          AppLogger.firestore(
            'salary_logs query error month=$monthKey stack=$stackTrace',
          );
        });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamOfficeTiming() {
    AppLogger.hr('HrPayrollService streamOfficeTiming subscribe');
    AppLogger.firestore('office_timing query start');
    return _db.collection('office_timing').snapshots().map((snap) {
      AppLogger.hr(
        'HrPayrollService streamOfficeTiming docs=${snap.docs.length}',
      );
      return snap;
    }).handleError((error, stackTrace) {
      AppLogger.hr('HrPayrollService streamOfficeTiming error=$error');
      AppLogger.firestore('office_timing query error stack=$stackTrace');
    });
  }

  Future<void> saveSalaryLog({
    required String userId,
    required String role,
    required String monthKey,
    required double salary,
    required double commission,
    required double lateFee,
    required double absentDeduction,
  }) {
    final docId = '${userId}_$monthKey';
    AppLogger.hr(
      'HrPayrollService saveSalaryLog start docId=$docId userId=$userId role=$role monthKey=$monthKey',
    );
    AppLogger.firestore(
      'salary_logs/$docId set start userId=$userId month=$monthKey',
    );
    return _db.collection('salary_logs').doc(docId).set({
      'userId': userId,
      'role': role,
      'month': monthKey,
      'salary': salary,
      'commission': commission,
      'lateFee': lateFee,
      'absentDeduction': absentDeduction,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)).then((_) {
      AppLogger.hr(
        'HrPayrollService saveSalaryLog success docId=$docId userId=$userId monthKey=$monthKey',
      );
    }).catchError((error, stackTrace) {
      AppLogger.hr(
        'HrPayrollService saveSalaryLog error docId=$docId userId=$userId error=$error',
      );
      AppLogger.firestore(
        'salary_logs/$docId set error stack=$stackTrace',
      );
      throw error;
    });
  }

  Future<Map<String, dynamic>> loadOfficeTimingForRoleKey(String roleKey) async {
    AppLogger.hr(
      'HrPayrollService loadOfficeTimingForRoleKey start roleKey=$roleKey',
    );
    final timingDoc = await _db.collection('office_timing').doc(roleKey).get();
    final timing = timingDoc.data();
    if (timing != null && timing.isNotEmpty) {
      AppLogger.hr(
        'HrPayrollService loadOfficeTimingForRoleKey hit roleKey=$roleKey',
      );
      return timing;
    }

    AppLogger.hr(
      'HrPayrollService loadOfficeTimingForRoleKey fallback roleKey=$roleKey -> general',
    );
    final fallback = await _db.collection('office_timing').doc('general').get();
    final data = fallback.data() ?? <String, dynamic>{};
    AppLogger.hr(
      'HrPayrollService loadOfficeTimingForRoleKey fallbackResult roleKey=$roleKey hasData=${data.isNotEmpty}',
    );
    return data;
  }

  Future<void> upsertAttendanceByDate({
    required String userId,
    required String roleKey,
    required DateTime date,
    required String status,
  }) async {
    AppLogger.hr(
      'HrPayrollService upsertAttendanceByDate start userId=$userId roleKey=$roleKey date=$date status=$status',
    );
    AppLogger.firestore(
      'attendance upsert start userId=$userId date=$date status=$status',
    );
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = DateTime(date.year, date.month, date.day, 23, 59, 59);
    final existing = await _db
        .collection('attendance')
        .where('userId', isEqualTo: userId)
        .where('checkIn', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
        .where('checkIn', isLessThanOrEqualTo: Timestamp.fromDate(dayEnd))
        .get();
    AppLogger.hr(
      'HrPayrollService upsertAttendanceByDate existingDocs=${existing.docs.length} userId=$userId date=$date',
    );

    final timing = await loadOfficeTimingForRoleKey(roleKey);
    final startHour = (timing['startHour'] as num?)?.toInt() ?? 9;
    final startMinute = (timing['startMinute'] as num?)?.toInt() ?? 0;
    final endHour = (timing['endHour'] as num?)?.toInt() ?? 18;
    final endMinute = (timing['endMinute'] as num?)?.toInt() ?? 0;

    Timestamp checkInTs;
    Timestamp? checkOutTs;
    if (status == AttendanceStatus.present) {
      final checkIn =
          DateTime(date.year, date.month, date.day, startHour, startMinute);
      final checkOut =
          DateTime(date.year, date.month, date.day, endHour, endMinute);
      checkInTs = Timestamp.fromDate(checkIn);
      checkOutTs = Timestamp.fromDate(checkOut);
    } else {
      checkInTs = Timestamp.fromDate(dayStart);
      checkOutTs = null;
    }

    if (existing.docs.isEmpty) {
      await _db.collection('attendance').add({
        'userId': userId,
        'checkIn': checkInTs,
        'checkOut': checkOutTs,
        'status': status,
        'latitude': null,
        'longitude': null,
      });
      AppLogger.hr(
        'HrPayrollService upsertAttendanceByDate created userId=$userId date=$date status=$status',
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
      'checkIn': checkInTs,
      'checkOut': checkOutTs,
      'status': status,
    });
    AppLogger.hr(
      'HrPayrollService upsertAttendanceByDate updated docId=${docs.first.id} userId=$userId date=$date status=$status',
    );

    if (docs.length > 1) {
      for (var i = 1; i < docs.length; i++) {
        await docs[i].reference.delete();
        AppLogger.hr(
          'HrPayrollService upsertAttendanceByDate deletedDuplicate docId=${docs[i].id} userId=$userId date=$date',
        );
      }
    }
  }
}
