import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/models/payroll_model.dart';

class AttendanceService {
  AttendanceService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static const _col = 'attendance';
  static const _payroll = 'salary_logs';
  static const _users = 'users';
  static const Duration _shiftDuration = Duration(hours: 9);

  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59);
  static DateTime _startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);
  static DateTime _endOfMonth(DateTime d) =>
      DateTime(d.year, d.month + 1, 0, 23, 59, 59);

  static DateTime? _checkInDate(Map<String, dynamic> data) =>
      (data['checkIn'] as Timestamp?)?.toDate();

  static DateTime? _checkOutDate(Map<String, dynamic> data) =>
      (data['checkOut'] as Timestamp?)?.toDate();

  static bool _isInRange(DateTime dt, DateTime start, DateTime end) =>
      !dt.isBefore(start) && !dt.isAfter(end);

  static bool _shiftExpired(DateTime checkIn) =>
      DateTime.now().difference(checkIn) >= _shiftDuration;

  /// Prefer today's open (on-duty) record; otherwise the latest record today.
  static QueryDocumentSnapshot<Map<String, dynamic>>? pickTodayDisplayRecord(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    if (docs.isEmpty) return null;
    for (final d in docs) {
      final data = d.data();
      final checkIn = _checkInDate(data);
      if (checkIn == null) continue;
      if (_checkOutDate(data) == null && !_shiftExpired(checkIn)) return d;
    }
    return docs.first;
  }

  /// Filters attendance docs by [checkIn] (no composite Firestore index needed).
  static List<QueryDocumentSnapshot<Map<String, dynamic>>> filterByCheckInRange(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    DateTime start,
    DateTime end,
  ) {
    return docs.where((d) {
      final dt = _checkInDate(d.data());
      return dt != null && _isInRange(dt, start, end);
    }).toList();
  }

  static void sortByCheckInDesc(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    docs.sort((a, b) {
      final aDt = _checkInDate(a.data());
      final bDt = _checkInDate(b.data());
      if (aDt == null || bDt == null) return 0;
      return bDt.compareTo(aDt);
    });
  }

  static List<QueryDocumentSnapshot<Map<String, dynamic>>> _openTodayRecords(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return docs.where((d) {
      final data = d.data();
      final checkIn = _checkInDate(data);
      if (checkIn == null || _checkOutDate(data) != null) return false;
      return !_shiftExpired(checkIn);
    }).toList();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      _fetchUserRecordsInRange(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    final snap = await _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .get();
    final docs = filterByCheckInRange(snap.docs, start, end);
    sortByCheckInDesc(docs);
    return docs;
  }

  Future<({double latitude, double longitude})?> _readCurrentLocation({
    bool required = false,
  }) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (required) {
          throw StateError(
              'Location service is off. Please enable GPS and try again.');
        }
        return null;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      final canAccess = perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always;
      if (!canAccess) {
        if (required) {
          throw StateError('Location permission not granted.');
        }
        return null;
      }

      double? lat;
      double? lng;
      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        ).timeout(const Duration(seconds: 15));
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
        if (required) {
          throw StateError(
              'Could not read location. Please retry outdoors or with better signal.');
        }
        return null;
      }
      return (latitude: lat, longitude: lng);
    } catch (e) {
      if (required) rethrow;
      return null;
    }
  }

  /// Records check-in when the user taps **Check In** (not on login).
  Future<String?> autoCheckIn({
    required String userId,
    double? latitude,
    double? longitude,
  }) async {
    final today = DateTime.now();
    final start = _startOfDay(today);
    final end = _endOfDay(today);

    final existing = await _fetchUserRecordsInRange(userId, start, end);
    if (existing.isNotEmpty) {
      final latest = existing.first;
      final latestData = latest.data();
      final latestCheckIn = _checkInDate(latestData);
      final latestCheckOut = _checkOutDate(latestData);
      if (latestCheckIn != null) {
        final expired = _shiftExpired(latestCheckIn);
        if (!expired) {
          if (latestCheckOut == null) {
            return latest.id;
          }
          throw StateError('You have already checked out for today.');
        }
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
      'userId': userId,
      'checkIn': Timestamp.fromDate(today),
      'checkOut': null,
      'latitude': latitude,
      'longitude': longitude,
      'checkOutLatitude': null,
      'checkOutLongitude': null,
      'status': AttendanceStatus.onDuty,
    });
    return ref.id;
  }

  Future<void> autoCheckInFSE(String userId) async {
    final coords = await _readCurrentLocation(required: false);
    final recordId = await autoCheckIn(
      userId: userId,
      latitude: coords?.latitude,
      longitude: coords?.longitude,
    );

    if (recordId != null &&
        coords != null &&
        recordId.trim().isNotEmpty) {
      final snap = await _db.collection(_col).doc(recordId).get();
      final data = snap.data();
      if (data != null &&
          data['latitude'] == null &&
          data['longitude'] == null) {
        await _db.collection(_col).doc(recordId).update({
          'latitude': coords.latitude,
          'longitude': coords.longitude,
        });
      }
    }
  }

  Future<void> captureLocationForToday(String userId) async {
    final coords = await _readCurrentLocation(required: true);

    final now = DateTime.now();
    final start = _startOfDay(now);
    final end = _endOfDay(now);
    final todayRecords = await _fetchUserRecordsInRange(userId, start, end);
    final open = _openTodayRecords(todayRecords);

    if (open.isEmpty) {
      throw StateError('No check-in found for today. Please check in first.');
    }

    await _db.collection(_col).doc(open.first.id).update({
      'latitude': coords!.latitude,
      'longitude': coords.longitude,
    });
  }

  Future<void> checkOut(
    String recordId, {
    double? checkOutLatitude,
    double? checkOutLongitude,
  }) async {
    final update = <String, dynamic>{
      'checkOut': Timestamp.now(),
      'status': AttendanceStatus.present,
    };
    if (checkOutLatitude != null && checkOutLongitude != null) {
      update['checkOutLatitude'] = checkOutLatitude;
      update['checkOutLongitude'] = checkOutLongitude;
    }
    await _db.collection(_col).doc(recordId).update(update);
  }

  Future<void> checkOutToday(
    String userId, {
    double? checkOutLatitude,
    double? checkOutLongitude,
  }) async {
    final now = DateTime.now();
    final start = _startOfDay(now);
    final end = _endOfDay(now);
    final todayRecords = await _fetchUserRecordsInRange(userId, start, end);
    final open = _openTodayRecords(todayRecords);
    if (open.isEmpty) {
      throw StateError('No active check-in found for today.');
    }
    await checkOut(
      open.first.id,
      checkOutLatitude: checkOutLatitude,
      checkOutLongitude: checkOutLongitude,
    );
  }

  /// FSE check-out: records GPS when available.
  Future<void> checkOutFSE(String userId, {String? recordId}) async {
    final coords = await _readCurrentLocation(required: false);
    if (recordId != null && recordId.trim().isNotEmpty) {
      await checkOut(
        recordId,
        checkOutLatitude: coords?.latitude,
        checkOutLongitude: coords?.longitude,
      );
      return;
    }
    await checkOutToday(
      userId,
      checkOutLatitude: coords?.latitude,
      checkOutLongitude: coords?.longitude,
    );
  }

  Future<void> markAbsent(String userId, DateTime date) async {
    await _upsertStatus(userId, date, AttendanceStatus.absent);
  }

  Future<void> markLeave(String userId, DateTime date) async {
    await _upsertStatus(userId, date, AttendanceStatus.leave);
  }

  Future<void> _upsertStatus(
      String userId, DateTime date, String status) async {
    final start = _startOfDay(date);
    final end = _endOfDay(date);

    final existing = await _fetchUserRecordsInRange(userId, start, end);

    if (existing.isNotEmpty) {
      await existing.first.reference.update({'status': status});
    } else {
      await _db.collection(_col).add({
        'userId': userId,
        'checkIn': Timestamp.fromDate(start.copyWith(hour: 0)),
        'checkOut': null,
        'latitude': null,
        'longitude': null,
        'checkOutLatitude': null,
        'checkOutLongitude': null,
        'status': status,
      });
    }
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamTodayRecord(
      String userId) {
    final now = DateTime.now();
    final start = _startOfDay(now);
    final end = _endOfDay(now);
    return _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final docs = filterByCheckInRange(snap.docs, start, end);
      sortByCheckInDesc(docs);
      return docs;
    });
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamMonth(
      String userId, DateTime month) {
    final start = _startOfMonth(month);
    final end = _endOfMonth(month);
    return _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => filterByCheckInRange(snap.docs, start, end));
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamAllToday() {
    final now = DateTime.now();
    final start = _startOfDay(now);
    final end = _endOfDay(now);
    return _db.collection(_col).snapshots().map(
          (snap) => filterByCheckInRange(snap.docs, start, end),
        );
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getAttendanceStream(
          String userId, DateTime month) =>
      streamMonth(userId, month);

  Future<List<Map<String, dynamic>>> getEmployees() async {
    final snap = await _db.collection(_users).get();
    return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
  }

  Stream<QuerySnapshot> streamEmployees() => _db.collection(_users).snapshots();

  Stream<QuerySnapshot> getPayrollStream() =>
      _db.collection(_payroll).snapshots();

  Future<void> createPayroll(PayrollModel payroll) async =>
      _db.collection(_payroll).add(payroll.toFirestore());
}
