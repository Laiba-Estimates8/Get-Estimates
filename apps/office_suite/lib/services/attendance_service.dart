import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/models/payroll_model.dart';

class AttendanceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _col     = 'attendance';
  static const _payroll = 'salary_logs';
  static const _users   = 'users';
  static const Duration _shiftDuration = Duration(hours: 9);

  // ── Date helpers ──────────────────────────────────────────────────────────

  static DateTime _startOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day);
  static DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59);
  static DateTime _startOfMonth(DateTime d) =>
      DateTime(d.year, d.month, 1);
  static DateTime _endOfMonth(DateTime d) =>
      DateTime(d.year, d.month + 1, 0, 23, 59, 59);

  // ── Auto check-in (called on login) ──────────────────────────────────────

  /// Creates an OnDuty record for today if one doesn't exist yet.
  /// Idempotent — safe to call multiple times.
  Future<String?> autoCheckIn({
    required String userId,
    double? latitude,
    double? longitude,
  }) async {
    final today = DateTime.now();
    final start = _startOfDay(today);
    final end   = _endOfDay(today);

    // Fetch today's records and decide whether current shift is expired.
    final existing = await _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .where('checkIn',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('checkIn',
            isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();
    if (existing.docs.isNotEmpty) {
      final docs = [...existing.docs];
      docs.sort((a, b) {
        final aDt = (a.data()['checkIn'] as Timestamp?)?.toDate();
        final bDt = (b.data()['checkIn'] as Timestamp?)?.toDate();
        if (aDt == null || bDt == null) return 0;
        return bDt.compareTo(aDt);
      });
      final latest = docs.first;
      final latestData = latest.data();
      final latestCheckIn = (latestData['checkIn'] as Timestamp?)?.toDate();
      final latestCheckOut = (latestData['checkOut'] as Timestamp?)?.toDate();
      if (latestCheckIn != null) {
        final expired = today.difference(latestCheckIn) >= _shiftDuration;
        if (!expired) {
          // Shift still active window — keep the same attendance record.
          return latest.id;
        }
        // Shift expired; if no checkout exists, close it before new check-in.
        if (latestCheckOut == null) {
          await _db.collection(_col).doc(latest.id).update({
            'checkOut': Timestamp.fromDate(latestCheckIn.add(_shiftDuration)),
            'status': AttendanceStatus.present,
          });
        }
      } else {
        return latest.id;
      }
    }

    final ref = await _db.collection(_col).add({
      'userId':    userId,
      'checkIn':   Timestamp.fromDate(today),
      'checkOut':  null,
      'latitude':  latitude,
      'longitude': longitude,
      'status':    AttendanceStatus.onDuty,
    });
    return ref.id;
  }

  /// For FSE: auto check-in AND try to capture GPS location.
  Future<void> autoCheckInFSE(String userId) async {
    double? lat;
    double? lng;

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (enabled) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        final canAccess = perm == LocationPermission.whileInUse ||
            perm == LocationPermission.always;
        if (canAccess) {
          try {
            final pos = await Geolocator.getCurrentPosition(
                    locationSettings: const LocationSettings(
                        accuracy: LocationAccuracy.high))
                .timeout(const Duration(seconds: 12));
            lat = pos.latitude;
            lng = pos.longitude;
          } catch (_) {
            final last = await Geolocator.getLastKnownPosition();
            if (last != null) {
              lat = last.latitude;
              lng = last.longitude;
            }
          }
        }
      }
    } catch (_) {
      // Location failed — record still created without GPS
    }

    final recordId = await autoCheckIn(
        userId: userId, latitude: lat, longitude: lng);

    // If record already existed and had no location, update it
    if (recordId != null && lat != null && lng != null) {
      final snap = await _db.collection(_col).doc(recordId).get();
      final data = snap.data();
      if (data != null &&
          data['latitude'] == null &&
          data['longitude'] == null) {
        await _db.collection(_col).doc(recordId).update({
          'latitude':  lat,
          'longitude': lng,
        });
      }
    }
  }

  /// For FSE: capture/update location for today's latest attendance record.
  /// Useful when user denied permission during initial check-in.
  Future<void> captureLocationForToday(String userId) async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw StateError('Location service is off. Please enable GPS and try again.');
    }

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    final canAccess = perm == LocationPermission.whileInUse ||
        perm == LocationPermission.always;
    if (!canAccess) {
      throw StateError('Location permission not granted.');
    }

    double? lat;
    double? lng;
    try {
      final pos = await Geolocator.getCurrentPosition(
              locationSettings:
                  const LocationSettings(accuracy: LocationAccuracy.high))
          .timeout(const Duration(seconds: 12));
      lat = pos.latitude;
      lng = pos.longitude;
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) {
        lat = last.latitude;
        lng = last.longitude;
      }
    }
    if (lat == null || lng == null) {
      throw StateError('Could not read location. Please retry outdoors or with better signal.');
    }

    final now = DateTime.now();
    final start = _startOfDay(now);
    final end = _endOfDay(now);
    final todayRecords = await _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .where('checkIn', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('checkIn', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    if (todayRecords.docs.isEmpty) {
      throw StateError('No check-in found for today. Please check in first.');
    }

    final docs = [...todayRecords.docs];
    docs.sort((a, b) {
      final aDt = (a.data()['checkIn'] as Timestamp?)?.toDate();
      final bDt = (b.data()['checkIn'] as Timestamp?)?.toDate();
      if (aDt == null || bDt == null) return 0;
      return bDt.compareTo(aDt);
    });

    await _db.collection(_col).doc(docs.first.id).update({
      'latitude': lat,
      'longitude': lng,
    });
  }

  // ── Check-out ─────────────────────────────────────────────────────────────

  Future<void> checkOut(String recordId) async {
    await _db.collection(_col).doc(recordId).update({
      'checkOut': Timestamp.now(),
      'status':   AttendanceStatus.present,
    });
  }

  /// Checks out today's latest open attendance record for [userId].
  Future<void> checkOutToday(String userId) async {
    final now = DateTime.now();
    final start = _startOfDay(now);
    final end = _endOfDay(now);
    final open = await _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .where('checkIn', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('checkIn', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();
    if (open.docs.isEmpty) {
      throw StateError('No check-in record found for today.');
    }
    open.docs.sort((a, b) {
      final aTs = (a.data()['checkIn'] as Timestamp?)?.toDate();
      final bTs = (b.data()['checkIn'] as Timestamp?)?.toDate();
      if (aTs == null || bTs == null) return 0;
      return bTs.compareTo(aTs);
    });
    await checkOut(open.docs.first.id);
  }

  // ── HR: Mark leave / absent ───────────────────────────────────────────────

  /// Upserts an Absent record for [userId] on [date].
  Future<void> markAbsent(String userId, DateTime date) async {
    await _upsertStatus(userId, date, AttendanceStatus.absent);
  }

  /// Upserts a Leave record for [userId] on [date].
  Future<void> markLeave(String userId, DateTime date) async {
    await _upsertStatus(userId, date, AttendanceStatus.leave);
  }

  Future<void> _upsertStatus(
      String userId, DateTime date, String status) async {
    final start = _startOfDay(date);
    final end   = _endOfDay(date);

    final existing = await _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .where('checkIn',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('checkIn',
            isLessThanOrEqualTo: Timestamp.fromDate(end))
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      await existing.docs.first.reference.update({'status': status});
    } else {
      await _db.collection(_col).add({
        'userId':    userId,
        'checkIn':   Timestamp.fromDate(start.copyWith(hour: 0)),
        'checkOut':  null,
        'latitude':  null,
        'longitude': null,
        'status':    status,
      });
    }
  }

  // ── Streams ───────────────────────────────────────────────────────────────

  /// Today's single record stream for [userId].
  Stream<QuerySnapshot> streamTodayRecord(String userId) {
    final now   = DateTime.now();
    final start = _startOfDay(now);
    final end   = _endOfDay(now);
    return _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .where('checkIn',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('checkIn',
            isLessThanOrEqualTo: Timestamp.fromDate(end))
        .limit(1)
        .snapshots();
  }

  /// Monthly records stream for [userId].
  Stream<QuerySnapshot> streamMonth(String userId, DateTime month) {
    final start = _startOfMonth(month);
    final end   = _endOfMonth(month);
    return _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .where('checkIn',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('checkIn',
            isLessThanOrEqualTo: Timestamp.fromDate(end))
        .snapshots();
  }

  /// All records for today — used by HR overview.
  Stream<QuerySnapshot> streamAllToday() {
    final now   = DateTime.now();
    final start = _startOfDay(now);
    final end   = _endOfDay(now);
    return _db
        .collection(_col)
        .where('checkIn',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('checkIn',
            isLessThanOrEqualTo: Timestamp.fromDate(end))
        .snapshots();
  }

  // Keep old name for backward compat with HR dashboard
  Stream<QuerySnapshot> getAttendanceStream(String userId, DateTime month) =>
      streamMonth(userId, month);

  // ── Employees ─────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getEmployees() async {
    final snap = await _db.collection(_users).get();
    return snap.docs
        .map((d) => {'id': d.id, ...d.data()})
        .toList();
  }

  Stream<QuerySnapshot> streamEmployees() =>
      _db.collection(_users).snapshots();

  // ── Payroll ───────────────────────────────────────────────────────────────

  Stream<QuerySnapshot> getPayrollStream() =>
      _db.collection(_payroll).snapshots();

  Future<void> createPayroll(PayrollModel payroll) async =>
      _db.collection(_payroll).add(payroll.toFirestore());
}
