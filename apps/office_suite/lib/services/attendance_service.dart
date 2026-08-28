import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/models/attendance_model.dart';
import 'package:office_suite/models/payroll_model.dart';
import 'package:office_suite/services/user_management_service.dart'
    show kOfficeStaffRoles;

class AutoAbsentMarkResult {
  const AutoAbsentMarkResult({
    required this.eligibleEmployees,
    required this.alreadyRecorded,
    required this.markedAbsent,
  });

  final int eligibleEmployees;
  final int alreadyRecorded;
  final int markedAbsent;
}

class AttendanceService {
  AttendanceService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static const _col = 'attendance';
  static const _payroll = 'salary_logs';
  static const _users = 'users';
  static const Duration _shiftDuration = Duration(hours: 9);
  static const int _whereInChunkSize = 10;
  static const String _activeAttendanceIdField = 'activeAttendanceId';
  static const String _activeAttendanceStatusField = 'activeAttendanceStatus';
  static const String _activeAttendanceCheckInField = 'activeAttendanceCheckIn';
  static const String _activeAttendanceUserIdField = 'activeAttendanceUserId';
  static const List<String> _manualAliasFields = <String>[
    'attendanceAliases',
    'legacyAttendanceUserIds',
    'linkedProfileUids',
  ];

  static void _log(String message) {
    OfficeSuiteLogger.attendance(message);
  }

  static Map<String, Object?> _traceFields(
    String? traceId, [
    Map<String, Object?> fields = const <String, Object?>{},
  ]) {
    return <String, Object?>{
      if (traceId != null && traceId.trim().isNotEmpty) 'traceId': traceId,
      ...fields,
    };
  }

  static void _logTrace(
    String message, {
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    OfficeSuiteLogger.attendance(
      message,
      fields: _traceFields(traceId, fields),
    );
  }

  static String _formatAliasList(Iterable<String> aliases) => aliases
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .join(', ');

  static String _describeDocs(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return docs
        .map((doc) {
          final data = doc.data();
          final attendanceDate =
              _attendanceDate(data)?.toIso8601String() ?? 'null';
          final checkIn = _checkInDate(data)?.toIso8601String() ?? 'null';
          final checkOut = _checkOutDate(data)?.toIso8601String() ?? 'null';
          final status = data['status'] ?? 'null';
          final userId = data['userId'] ?? 'null';
          return '${doc.id}{userId:$userId,status:$status,date:$attendanceDate,checkIn:$checkIn,checkOut:$checkOut}';
        })
        .join(', ');
  }

  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59);
  static DateTime _startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);
  static DateTime _endOfMonth(DateTime d) =>
      DateTime(d.year, d.month + 1, 0, 23, 59, 59);
  static bool _isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  static bool _isAfterLateCheckInCutoff(DateTime d) =>
      d.isAfter(DateTime(d.year, d.month, d.day, 9, 15));

  static DateTime? _checkInDate(Map<String, dynamic> data) =>
      _readDate(data['checkIn']);

  static DateTime? _checkOutDate(Map<String, dynamic> data) =>
      _readDate(data['checkOut']);

  static DateTime? _attendanceDate(Map<String, dynamic> data) =>
      _checkInDate(data) ??
      _readDate(data['date']) ??
      _readDate(data['attendanceDate']);

  static DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static String? _readStringField(Map<String, dynamic> data, String key) {
    final value = (data[key] as String? ?? '').trim();
    return value.isEmpty ? null : value;
  }

  static bool _isInRange(DateTime dt, DateTime start, DateTime end) =>
      !dt.isBefore(start) && !dt.isAfter(end);

  static bool _shiftExpired(DateTime checkIn) =>
      DateTime.now().difference(checkIn) >= _shiftDuration;

  static bool _isOpenRecord(Map<String, dynamic> data) =>
      _checkInDate(data) != null && _checkOutDate(data) == null;

  /// Prefer today's open (on-duty) record; otherwise the latest record today.
  static QueryDocumentSnapshot<Map<String, dynamic>>? pickTodayDisplayRecord(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    if (docs.isEmpty) return null;
    for (final d in docs) {
      final data = d.data();
      final checkIn = _checkInDate(data);
      if (checkIn == null) continue;
      if (_checkOutDate(data) == null) return d;
    }
    for (final d in docs) {
      if (_checkInDate(d.data()) != null) return d;
    }
    return null;
  }

  /// Filters attendance docs by attendance date (no composite Firestore index needed).
  ///
  /// Some backend-created absent records can carry the day in `date` or
  /// `attendanceDate` instead of `checkIn`; those must still appear in monthly
  /// employee attendance and payroll views.
  static List<QueryDocumentSnapshot<Map<String, dynamic>>> filterByCheckInRange(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    DateTime start,
    DateTime end,
  ) {
    return docs.where((d) {
      final dt = _attendanceDate(d.data());
      return dt != null && _isInRange(dt, start, end);
    }).toList();
  }

  static void sortByCheckInDesc(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    docs.sort((a, b) {
      final aDt = _checkInDate(a.data());
      final bDt = _checkInDate(b.data());
      if (aDt == null && bDt == null) return 0;
      if (aDt == null) return 1;
      if (bDt == null) return -1;
      return bDt.compareTo(aDt);
    });
  }

  static List<QueryDocumentSnapshot<Map<String, dynamic>>> _openRecords(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final open = docs.where((d) {
      final data = d.data();
      return _isOpenRecord(data) && _checkInDate(data) != null;
    }).toList();
    sortByCheckInDesc(open);
    return open;
  }

  static List<QueryDocumentSnapshot<Map<String, dynamic>>> _openRecordsForDay(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    DateTime day,
  ) {
    final open = docs.where((d) {
      final data = d.data();
      final checkIn = _checkInDate(data);
      return checkIn != null &&
          _isSameCalendarDay(checkIn, day) &&
          _isOpenRecord(data);
    }).toList();
    sortByCheckInDesc(open);
    return open;
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  _fetchUserRecordsInRange(String userId, DateTime start, DateTime end) async {
    final userIds = await _resolveAttendanceUserIds(userId);
    _log(
      'Fetching attendance range for uid=$userId aliases=$userIds '
      'start=${start.toIso8601String()} end=${end.toIso8601String()}',
    );
    try {
      final snap = await _db
          .collection(_col)
          .where('userId', whereIn: userIds)
          .get();
      final docs = filterByCheckInRange(snap.docs, start, end);
      sortByCheckInDesc(docs);
      _log('Range fetch result for uid=$userId -> [${_describeDocs(docs)}]');
      return docs;
    } catch (error, stackTrace) {
      _log('Range fetch failed for uid=$userId aliases=$userIds error=$error');
      OfficeSuiteLogger.attendance(
        'Range fetch stack uid=$userId aliases=$userIds error=$error stack=$stackTrace',
      );
      rethrow;
    }
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _fetchUserRecords(
    String userId,
  ) async {
    final userIds = await _resolveAttendanceUserIds(userId);
    _log('Fetching all attendance docs for uid=$userId aliases=$userIds');
    try {
      final snap = await _db
          .collection(_col)
          .where('userId', whereIn: userIds)
          .get();
      final docs = snap.docs.toList();
      sortByCheckInDesc(docs);
      _log('All attendance docs for uid=$userId -> [${_describeDocs(docs)}]');
      return docs;
    } catch (error, stackTrace) {
      _log(
        'All attendance fetch failed for uid=$userId aliases=$userIds error=$error',
      );
      OfficeSuiteLogger.attendance(
        'All attendance fetch stack uid=$userId aliases=$userIds error=$error stack=$stackTrace',
      );
      rethrow;
    }
  }

  Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _fetchLatestOpenRecord(
    String userId,
  ) async {
    final docs = await _fetchUserRecords(userId);
    final open = _openRecords(docs);
    return open.isEmpty ? null : open.first;
  }

  Future<QueryDocumentSnapshot<Map<String, dynamic>>?>
  _fetchLatestOpenRecordForDay(String userId, DateTime day) async {
    final docs = await _fetchUserRecords(userId);
    final open = _openRecordsForDay(docs, day);
    return open.isEmpty ? null : open.first;
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _readUserDoc(String userId) {
    return _db.collection(_users).doc(userId).get();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>?>
  _readActiveAttendanceDocFromUser(String userId) async {
    final userDoc = await _readUserDoc(userId);
    final userData = userDoc.data() ?? <String, dynamic>{};
    final activeDocId = _readStringField(userData, _activeAttendanceIdField);
    if (activeDocId == null) {
      _log('Active attendance pointer missing for uid=$userId');
      return null;
    }

    try {
      final snap = await _db.collection(_col).doc(activeDocId).get();
      if (!snap.exists) {
        _log(
          'Active attendance pointer doc missing uid=$userId doc=$activeDocId',
        );
        return null;
      }
      _log(
        'Active attendance pointer doc loaded uid=$userId doc=$activeDocId data=${snap.data()}',
      );
      return snap;
    } catch (error, stackTrace) {
      _log(
        'Active attendance pointer read failed uid=$userId doc=$activeDocId error=$error',
      );
      OfficeSuiteLogger.attendance(
        'Active attendance pointer read stack uid=$userId doc=$activeDocId '
        'error=$error stack=$stackTrace',
      );
      return null;
    }
  }

  Future<void> _setActiveAttendancePointer(
    String userId,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final data = doc.data();
    final pointerUserId = _readStringField(data, 'userId') ?? userId;
    final payload = <String, dynamic>{
      _activeAttendanceIdField: doc.id,
      _activeAttendanceStatusField:
          _readStringField(data, 'status') ?? AttendanceStatus.onDuty,
      _activeAttendanceCheckInField: data['checkIn'],
      _activeAttendanceUserIdField: pointerUserId,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    _log(
      'Updating active attendance pointer uid=$userId doc=${doc.id} '
      'status=${payload[_activeAttendanceStatusField]} pointerUserId=$pointerUserId',
    );
    await _db
        .collection(_users)
        .doc(userId)
        .set(payload, SetOptions(merge: true));
  }

  Future<void> _clearActiveAttendancePointer(
    String userId, {
    String? expectedDocId,
  }) async {
    final userDoc = await _readUserDoc(userId);
    final userData = userDoc.data() ?? <String, dynamic>{};
    final currentDocId = _readStringField(userData, _activeAttendanceIdField);
    if (expectedDocId != null &&
        currentDocId != null &&
        currentDocId != expectedDocId) {
      _log(
        'Skipping pointer clear uid=$userId expectedDoc=$expectedDocId currentDoc=$currentDocId',
      );
      return;
    }
    _log('Clearing active attendance pointer uid=$userId doc=$currentDocId');
    await _db.collection(_users).doc(userId).set({
      _activeAttendanceIdField: null,
      _activeAttendanceStatusField: null,
      _activeAttendanceCheckInField: null,
      _activeAttendanceUserIdField: null,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _runAttendanceParityDiagnostics(
    String userId,
    List<String> aliases,
  ) async {
    try {
      final userDoc = await _readUserDoc(userId);
      final userData = userDoc.data() ?? <String, dynamic>{};
      _log(
        'Parity user doc uid=$userId exists=${userDoc.exists} '
        'activeAttendanceId=${_readStringField(userData, _activeAttendanceIdField)} '
        'activeAttendanceUserId=${_readStringField(userData, _activeAttendanceUserIdField)} '
        'activeAttendanceStatus=${_readStringField(userData, _activeAttendanceStatusField)}',
      );

      _log(
        'Parity diagnostics start uid=$userId aliases=[${_formatAliasList(aliases)}]',
      );
      final equalSnap = await _db
          .collection(_col)
          .where('userId', isEqualTo: userId)
          .limit(5)
          .get();
      _log(
        'Parity equality query uid=$userId count=${equalSnap.docs.length} '
        'docs=[${_describeDocs(equalSnap.docs)}]',
      );

      final whereInIds = aliases.isEmpty
          ? <String>[userId]
          : aliases.take(10).toList();
      final whereInSnap = await _db
          .collection(_col)
          .where('userId', whereIn: whereInIds)
          .limit(10)
          .get();
      _log(
        'Parity whereIn query uid=$userId aliases=$whereInIds count=${whereInSnap.docs.length} '
        'docs=[${_describeDocs(whereInSnap.docs)}]',
      );

      final pointerDoc = await _readActiveAttendanceDocFromUser(userId);
      if (userDoc.exists &&
          pointerDoc == null &&
          equalSnap.docs.isEmpty &&
          whereInSnap.docs.isEmpty) {
        OfficeSuiteLogger.attendance(
          'Attendance parity mismatch uid=$userId '
          'userDocReadable=true attendanceQueryCount=0 '
          'diagnosis=runtime-mismatch-or-unreadable-attendance-dataset',
        );
      }
    } catch (error, stackTrace) {
      _log('Attendance parity diagnostics failed uid=$userId error=$error');
      OfficeSuiteLogger.attendance(
        'Attendance parity diagnostics stack uid=$userId error=$error stack=$stackTrace',
      );
    }
  }

  Future<List<String>> _resolveAttendanceUserIds(String userId) async {
    final ids = <String>{};
    final trimmedUid = userId.trim();
    if (trimmedUid.isEmpty) return const <String>[];
    ids.add(trimmedUid);

    try {
      final currentUserDoc = await _db.collection(_users).doc(trimmedUid).get();
      final currentData = currentUserDoc.data() ?? <String, dynamic>{};
      final employeeId = (currentData['employeeId'] as String? ?? '').trim();
      final email = (currentData['email'] as String? ?? '')
          .trim()
          .toLowerCase();
      final manualAliases = _readManualAliases(currentData);
      _log(
        'Resolving attendance aliases for uid=$trimmedUid '
        'employeeId=$employeeId email=$email currentDocExists=${currentUserDoc.exists}',
      );
      if (manualAliases.isNotEmpty) {
        ids.addAll(manualAliases);
        _log(
          'Applied manual attendance aliases for uid=$trimmedUid -> $manualAliases',
        );
      }

      final pointerAlias = _readStringField(
        currentData,
        _activeAttendanceUserIdField,
      );
      if (pointerAlias != null) {
        ids.add(pointerAlias);
        _log(
          'Applied active attendance pointer alias for uid=$trimmedUid -> $pointerAlias',
        );
      }

      final hasPointer =
          _readStringField(currentData, _activeAttendanceIdField) != null;
      if (hasPointer || ids.length > 1) {
        final resolved = ids.take(10).toList(growable: false);
        _log(
          'Skipping directory lookup for uid=$trimmedUid because '
          'hasPointer=$hasPointer aliases=$resolved',
        );
        return resolved;
      }

      try {
        final directAttendance = await _db
            .collection(_col)
            .where('userId', isEqualTo: trimmedUid)
            .limit(1)
            .get();
        _log(
          'Direct attendance existence check uid=$trimmedUid count=${directAttendance.docs.length}',
        );
        if (directAttendance.docs.isNotEmpty) {
          final resolved = ids.take(10).toList(growable: false);
          _log(
            'Skipping directory lookup for uid=$trimmedUid because same-uid attendance exists',
          );
          return resolved;
        }
      } catch (error, stackTrace) {
        _log(
          'Direct attendance existence check failed uid=$trimmedUid error=$error',
        );
        OfficeSuiteLogger.attendance(
          'Direct attendance existence stack uid=$trimmedUid error=$error stack=$stackTrace',
        );
      }

      if (employeeId.isNotEmpty) {
        final variants = <String>{
          employeeId,
          employeeId.toLowerCase(),
          employeeId.toUpperCase(),
        };
        for (final variant in variants) {
          await _addOfficeDirectoryMatches(
            ids,
            equalityField: 'employeeId',
            equalityValue: variant,
          );
        }
      }

      if (email.isNotEmpty) {
        await _addOfficeDirectoryMatches(
          ids,
          equalityField: 'email',
          equalityValue: email,
        );
      }
    } catch (error, stackTrace) {
      _log(
        'Attendance alias resolution failed for uid=$trimmedUid error=$error',
      );
      OfficeSuiteLogger.attendance(
        'Attendance alias resolution stacktrace uid=$trimmedUid '
        'error=$error stack=$stackTrace',
      );
      // Fallback to the signed-in UID only when alias discovery fails.
    }

    final resolved = ids.take(10).toList(growable: false);
    _log('Resolved attendance aliases for uid=$trimmedUid -> $resolved');
    return resolved.isEmpty ? <String>[trimmedUid] : resolved;
  }

  List<String> _readManualAliases(Map<String, dynamic> data) {
    final out = <String>{};
    for (final field in _manualAliasFields) {
      final raw = data[field];
      if (raw is List) {
        for (final value in raw) {
          final id = value?.toString().trim() ?? '';
          if (id.isNotEmpty) out.add(id);
        }
      }
    }
    return out.toList(growable: false);
  }

  Future<void> _addOfficeDirectoryMatches(
    Set<String> ids, {
    required String equalityField,
    required String equalityValue,
  }) async {
    final roles = kOfficeStaffRoles.toList(growable: false);
    for (var i = 0; i < roles.length; i += _whereInChunkSize) {
      final chunk = roles.sublist(
        i,
        (i + _whereInChunkSize).clamp(0, roles.length),
      );
      _log(
        'Directory lookup field=$equalityField value=$equalityValue roles=$chunk',
      );
      final snap = await _db
          .collection(_users)
          .where('role', whereIn: chunk)
          .where(equalityField, isEqualTo: equalityValue)
          .limit(10)
          .get();
      _log(
        'Directory lookup result field=$equalityField value=$equalityValue '
        'roles=$chunk count=${snap.docs.length}',
      );
      for (final doc in snap.docs) {
        final id = doc.id.trim();
        if (id.isNotEmpty) ids.add(id);
      }
    }
  }

  Future<({double latitude, double longitude, double accuracy})?> _readCurrentLocation({
    bool required = false,
  }) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (required) {
          throw StateError(
            'Location service is off. Please enable GPS and try again.',
          );
        }
        return null;
      }

      // On web, the browser is the permission authority. Calling the
      // geolocator permission preflight can report `denied` even when the
      // current origin is already allowed, so let getCurrentPosition perform
      // the authoritative browser check.
      if (!kIsWeb) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        final canAccess =
            perm == LocationPermission.whileInUse ||
            perm == LocationPermission.always;
        if (!canAccess) {
          if (required) {
            throw StateError(
              perm == LocationPermission.deniedForever
                  ? 'Location permission is blocked. Enable it in device settings.'
                  : 'Location permission not granted.',
            );
          }
          return null;
        }
      }

      double? lat;
      double? lng;
      double? accuracy;
      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        ).timeout(const Duration(seconds: 15));
        lat = pos.latitude;
        lng = pos.longitude;
        accuracy = pos.accuracy;
      } catch (error) {
        if (kIsWeb && error is PermissionDeniedException && required) {
          throw StateError(
            'Browser location permission is blocked. Allow Location for this site and try again.',
          );
        }
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          lat = last.latitude;
          lng = last.longitude;
          accuracy = last.accuracy;
        }
      }

      if (lat == null || lng == null) {
        if (required) {
          throw StateError(
            'Could not read location. Please retry outdoors or with better signal.',
          );
        }
        return null;
      }
      return (latitude: lat, longitude: lng, accuracy: accuracy ?? 0);
    } catch (e) {
      if (required) rethrow;
      return null;
    }
  }

  /// Reads the current device/browser position for a field visit form.
  Future<({double latitude, double longitude, double accuracy})> readCurrentLocation() async {
    final position = await _readCurrentLocation(required: true);
    if (position == null) {
      throw StateError('Could not read the current location.');
    }
    return position;
  }

  /// Records check-in when the user taps **Check In** (not on login).
  Future<String?> autoCheckIn({
    required String userId,
    double? latitude,
    double? longitude,
    String? lateReason,
    String? traceId,
  }) async {
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('attendance');
    _logTrace(
      'autoCheckIn start uid=$userId latitude=$latitude longitude=$longitude',
      traceId: activeTraceId,
    );
    final today = DateTime.now();
    final openRecord = await _fetchLatestOpenRecord(userId);
    if (openRecord != null) {
      final openData = openRecord.data();
      final openCheckIn = _checkInDate(openData);
      if (openCheckIn != null) {
        final staleDay = !_isSameCalendarDay(openCheckIn, today);
        final expired = _shiftExpired(openCheckIn);
        _logTrace(
          'Found open record during check-in doc=${openRecord.id} '
          'checkIn=${openCheckIn.toIso8601String()} expired=$expired staleDay=$staleDay',
          traceId: activeTraceId,
        );
        if (!expired && !staleDay) {
          await _setActiveAttendancePointer(userId, openRecord);
          return openRecord.id;
        }
        OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
          'feature': 'attendance',
          'collection': _col,
          'docId': openRecord.id,
          'action': 'close_stale_open_shift',
          'uid': userId,
          'traceId': activeTraceId,
        });
        final staleCloseOut = _endOfDay(openCheckIn);
        await _db.collection(_col).doc(openRecord.id).update({
          'checkOut': Timestamp.fromDate(
            staleDay ? staleCloseOut : openCheckIn.add(_shiftDuration),
          ),
          'status': AttendanceStatus.present,
        });
        OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
          'feature': 'attendance',
          'collection': _col,
          'docId': openRecord.id,
          'action': 'close_stale_open_shift',
          'uid': userId,
          'traceId': activeTraceId,
        });
        await _clearActiveAttendancePointer(
          userId,
          expectedDocId: openRecord.id,
        );
      }
    }

    final start = _startOfDay(today);
    final end = _endOfDay(today);

    final existing = await _fetchUserRecordsInRange(userId, start, end);
    if (existing.isNotEmpty) {
      final latest = existing.first;
      final latestData = latest.data();
      final latestStatus = (latestData['status'] ?? '').toString().trim();
      if (latestStatus == AttendanceStatus.absent &&
          latestData['autoMarkedAbsent'] == true) {
        throw StateError(
          'You were marked absent for today after missing the 5:00 PM check-in cutoff. Please contact HR.',
        );
      }
      final latestCheckIn = _checkInDate(latestData);
      final latestCheckOut = _checkOutDate(latestData);
      _logTrace(
        'Found same-day record during check-in doc=${latest.id} '
        'checkIn=${latestCheckIn?.toIso8601String()} '
        'checkOut=${latestCheckOut?.toIso8601String()}',
        traceId: activeTraceId,
      );
      if (latestCheckIn != null) {
        final expired = _shiftExpired(latestCheckIn);
        if (!expired) {
          if (latestCheckOut == null) {
            await _setActiveAttendancePointer(userId, latest);
            return latest.id;
          }
          throw StateError('You have already checked out for today.');
        }
        if (latestCheckOut == null) {
          OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
            'feature': 'attendance',
            'collection': _col,
            'docId': latest.id,
            'action': 'close_expired_same_day_shift',
            'uid': userId,
            'traceId': activeTraceId,
          });
          await _db.collection(_col).doc(latest.id).update({
            'checkOut': Timestamp.fromDate(latestCheckIn.add(_shiftDuration)),
            'status': AttendanceStatus.present,
          });
          OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
            'feature': 'attendance',
            'collection': _col,
            'docId': latest.id,
            'action': 'close_expired_same_day_shift',
            'uid': userId,
            'traceId': activeTraceId,
          });
        }
      } else {
        return latest.id;
      }
    }

    OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
      'feature': 'attendance',
      'collection': _col,
      'action': 'check_in_create',
      'uid': userId,
      'traceId': activeTraceId,
    });
    final ref = await _db.collection(_col).add({
      'userId': userId,
      'checkIn': Timestamp.fromDate(today),
      'checkOut': null,
      'latitude': latitude,
      'longitude': longitude,
      'checkOutLatitude': null,
      'checkOutLongitude': null,
      'status': AttendanceStatus.onDuty,
      if (_isAfterLateCheckInCutoff(today)) ...{
        'lateArrivalPermissionRequired': true,
        'lateArrivalApprovalStatus': 'Pending',
        'lateArrivalReason': lateReason?.trim() ?? '',
        'lateArrivalReasonSubmittedAt': Timestamp.fromDate(today),
        'lateArrivalCutoff': '09:15',
        'lateArrival': true,
        'lateCheckIn': true,
        'lateArrivalFineAmount': 450,
        'lateArrivalFineReason': 'Checked in after 09:15 AM',
      },
    });
    final createdQuery = await _db
        .collection(_col)
        .where(FieldPath.documentId, isEqualTo: ref.id)
        .limit(1)
        .get();
    if (createdQuery.docs.isNotEmpty) {
      await _setActiveAttendancePointer(userId, createdQuery.docs.first);
    }
    OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
      'feature': 'attendance',
      'collection': _col,
      'docId': ref.id,
      'action': 'check_in_create',
      'uid': userId,
      'traceId': activeTraceId,
    });
    _logTrace(
      'Created new attendance doc=${ref.id} for uid=$userId',
      traceId: activeTraceId,
    );
    return ref.id;
  }

  Future<void> autoCheckInFSE(
    String userId, {
    String? lateReason,
    String? traceId,
  }) async {
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('attendance');
    final coords = await _readCurrentLocation(required: false);
    final recordId = await autoCheckIn(
      userId: userId,
      latitude: coords?.latitude,
      longitude: coords?.longitude,
      lateReason: lateReason,
      traceId: activeTraceId,
    );

    if (recordId != null && coords != null && recordId.trim().isNotEmpty) {
      final snap = await _db.collection(_col).doc(recordId).get();
      final data = snap.data();
      if (data != null &&
          data['latitude'] == null &&
          data['longitude'] == null) {
        OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
          'feature': 'attendance',
          'collection': _col,
          'docId': recordId,
          'action': 'backfill_check_in_location',
          'uid': userId,
          'traceId': activeTraceId,
        });
        await _db.collection(_col).doc(recordId).update({
          'latitude': coords.latitude,
          'longitude': coords.longitude,
        });
        OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
          'feature': 'attendance',
          'collection': _col,
          'docId': recordId,
          'action': 'backfill_check_in_location',
          'uid': userId,
          'traceId': activeTraceId,
        });
      }
    }
  }

  Future<void> captureLocationForToday(String userId, {String? traceId}) async {
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('attendance');
    final coords = await _readCurrentLocation(required: true);

    final latestOpen = await _fetchLatestOpenRecordForDay(
      userId,
      DateTime.now(),
    );
    if (latestOpen == null) {
      throw StateError('No active check-in found. Please check in first.');
    }

    OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
      'feature': 'attendance',
      'collection': _col,
      'docId': latestOpen.id,
      'action': 'capture_location',
      'uid': userId,
      'traceId': activeTraceId,
    });
    await _db.collection(_col).doc(latestOpen.id).update({
      'latitude': coords!.latitude,
      'longitude': coords.longitude,
    });
    OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
      'feature': 'attendance',
      'collection': _col,
      'docId': latestOpen.id,
      'action': 'capture_location',
      'uid': userId,
      'traceId': activeTraceId,
    });
  }

  Future<void> checkOut(
    String recordId, {
    double? checkOutLatitude,
    double? checkOutLongitude,
    String? traceId,
  }) async {
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('attendance');
    _logTrace(
      'checkOut doc=$recordId latitude=$checkOutLatitude longitude=$checkOutLongitude',
      traceId: activeTraceId,
    );
    final update = <String, dynamic>{
      'checkOut': Timestamp.now(),
      'status': AttendanceStatus.present,
    };
    if (checkOutLatitude != null && checkOutLongitude != null) {
      update['checkOutLatitude'] = checkOutLatitude;
      update['checkOutLongitude'] = checkOutLongitude;
    }
    final ref = _db.collection(_col).doc(recordId);
    final before = await ref.get();
    final data = before.data() ?? <String, dynamic>{};
    final pointerUserId = _readStringField(data, 'userId');
    OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
      'feature': 'attendance',
      'collection': _col,
      'docId': recordId,
      'action': 'check_out',
      'uid': pointerUserId,
      'traceId': activeTraceId,
    });
    await ref.update(update);
    OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
      'feature': 'attendance',
      'collection': _col,
      'docId': recordId,
      'action': 'check_out',
      'uid': pointerUserId,
      'traceId': activeTraceId,
    });
    if (pointerUserId != null) {
      await _clearActiveAttendancePointer(
        pointerUserId,
        expectedDocId: recordId,
      );
    }
  }

  Future<void> checkOutToday(
    String userId, {
    double? checkOutLatitude,
    double? checkOutLongitude,
    String? traceId,
  }) async {
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('attendance');
    _logTrace('checkOutToday uid=$userId', traceId: activeTraceId);
    final latestOpen = await _fetchLatestOpenRecordForDay(
      userId,
      DateTime.now(),
    );
    if (latestOpen == null) {
      _logTrace(
        'checkOutToday found no open record for uid=$userId',
        traceId: activeTraceId,
      );
      throw StateError('No active check-in found.');
    }
    _logTrace(
      'checkOutToday using doc=${latestOpen.id} for uid=$userId',
      traceId: activeTraceId,
    );
    await checkOut(
      latestOpen.id,
      checkOutLatitude: checkOutLatitude,
      checkOutLongitude: checkOutLongitude,
      traceId: activeTraceId,
    );
  }

  Future<void> closeExpiredOpenShift(String userId, {String? traceId}) async {
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('attendance');
    _logTrace('closeExpiredOpenShift uid=$userId', traceId: activeTraceId);
    final latestOpen = await _fetchLatestOpenRecord(userId);
    if (latestOpen == null) {
      _logTrace(
        'closeExpiredOpenShift found no open record for uid=$userId',
        traceId: activeTraceId,
      );
      throw StateError('No active check-in found.');
    }

    final latest = latestOpen;
    final data = latest.data();
    final checkIn = _checkInDate(data);
    if (checkIn == null) {
      _logTrace(
        'closeExpiredOpenShift doc=${latest.id} missing checkIn',
        traceId: activeTraceId,
      );
      throw StateError('Could not read the active check-in time.');
    }

    final coords = await _readCurrentLocation(required: false);
    _logTrace(
      'closeExpiredOpenShift closing doc=${latest.id} '
      'checkIn=${checkIn.toIso8601String()} expired=${_shiftExpired(checkIn)} '
      'coords=${coords == null ? 'null' : '${coords.latitude},${coords.longitude}'}',
      traceId: activeTraceId,
    );
    OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
      'feature': 'attendance',
      'collection': _col,
      'docId': latest.id,
      'action': 'close_expired_shift',
      'uid': userId,
      'traceId': activeTraceId,
    });
    await _db.collection(_col).doc(latest.id).update({
      'checkOut': Timestamp.fromDate(
        _shiftExpired(checkIn) ? checkIn.add(_shiftDuration) : DateTime.now(),
      ),
      'checkOutLatitude':
          coords?.latitude ?? (data['checkOutLatitude'] as num?)?.toDouble(),
      'checkOutLongitude':
          coords?.longitude ?? (data['checkOutLongitude'] as num?)?.toDouble(),
      'status': AttendanceStatus.present,
    });
    OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
      'feature': 'attendance',
      'collection': _col,
      'docId': latest.id,
      'action': 'close_expired_shift',
      'uid': userId,
      'traceId': activeTraceId,
    });
    await _clearActiveAttendancePointer(userId, expectedDocId: latest.id);
  }

  /// FSE check-out: records GPS when available.
  Future<void> checkOutFSE(
    String userId, {
    String? recordId,
    String? traceId,
  }) async {
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('attendance');
    final coords = await _readCurrentLocation(required: false);
    if (recordId != null && recordId.trim().isNotEmpty) {
      await checkOut(
        recordId,
        checkOutLatitude: coords?.latitude,
        checkOutLongitude: coords?.longitude,
        traceId: activeTraceId,
      );
      return;
    }
    await checkOutToday(
      userId,
      checkOutLatitude: coords?.latitude,
      checkOutLongitude: coords?.longitude,
      traceId: activeTraceId,
    );
  }

  Future<void> markAbsent(String userId, DateTime date) async {
    await _upsertStatus(userId, date, AttendanceStatus.absent);
  }

  Future<AutoAbsentMarkResult> markEmployeesAbsentAfterCutoff({
    DateTime? now,
    int cutoffHour = 17,
    String? traceId,
  }) async {
    final effectiveNow = now ?? DateTime.now();
    final activeTraceId =
        traceId ?? OfficeSuiteLogger.ensureTraceId('attendance');
    final cutoff = DateTime(
      effectiveNow.year,
      effectiveNow.month,
      effectiveNow.day,
      cutoffHour,
    );
    if (effectiveNow.isBefore(cutoff)) {
      _logTrace(
        'markEmployeesAbsentAfterCutoff skipped before cutoff now=${effectiveNow.toIso8601String()} cutoff=${cutoff.toIso8601String()}',
        traceId: activeTraceId,
      );
      return const AutoAbsentMarkResult(
        eligibleEmployees: 0,
        alreadyRecorded: 0,
        markedAbsent: 0,
      );
    }

    final start = _startOfDay(effectiveNow);
    final end = _endOfDay(effectiveNow);
    final usersSnap = await _db
        .collection(_users)
        .where('role', whereIn: kOfficeStaffRoles.toList())
        .get();
    final employees = usersSnap.docs.where((doc) {
      final data = doc.data();
      if (data['isActive'] == false) return false;
      final status = (data['status'] ?? '').toString().trim().toLowerCase();
      return status != 'inactive';
    }).toList();

    var alreadyRecorded = 0;
    var markedAbsent = 0;
    final batch = _db.batch();
    for (final employee in employees) {
      final existing = await _fetchUserRecordsInRange(employee.id, start, end);
      if (existing.isNotEmpty) {
        alreadyRecorded++;
        continue;
      }

      final ref = _db.collection(_col).doc();
      batch.set(ref, {
        'userId': employee.id,
        'checkIn': Timestamp.fromDate(start),
        'checkOut': null,
        'latitude': null,
        'longitude': null,
        'checkOutLatitude': null,
        'checkOutLongitude': null,
        'status': AttendanceStatus.absent,
        'autoMarkedAbsent': true,
        'autoMarkedAbsentAt': Timestamp.fromDate(effectiveNow),
        'autoMarkedAbsentReason': 'No check-in recorded by 5:00 PM',
      });
      markedAbsent++;
    }

    if (markedAbsent > 0) {
      OfficeSuiteLogger.info('firestore_write_start', <String, Object?>{
        'feature': 'attendance',
        'collection': _col,
        'action': 'auto_mark_absent_after_cutoff',
        'count': markedAbsent,
        'traceId': activeTraceId,
      });
      await batch.commit();
      OfficeSuiteLogger.info('firestore_write_success', <String, Object?>{
        'feature': 'attendance',
        'collection': _col,
        'action': 'auto_mark_absent_after_cutoff',
        'count': markedAbsent,
        'traceId': activeTraceId,
      });
    }

    _logTrace(
      'markEmployeesAbsentAfterCutoff completed eligible=${employees.length} alreadyRecorded=$alreadyRecorded markedAbsent=$markedAbsent',
      traceId: activeTraceId,
    );
    return AutoAbsentMarkResult(
      eligibleEmployees: employees.length,
      alreadyRecorded: alreadyRecorded,
      markedAbsent: markedAbsent,
    );
  }

  Future<void> markLeave(String userId, DateTime date) async {
    await _upsertStatus(userId, date, AttendanceStatus.leave);
  }

  Future<void> _upsertStatus(
    String userId,
    DateTime date,
    String status,
  ) async {
    final start = _startOfDay(date);
    final end = _endOfDay(date);

    final existing = await _fetchUserRecordsInRange(userId, start, end);

    if (existing.isNotEmpty) {
      await existing.first.reference.update({'status': status});
      if (status != AttendanceStatus.onDuty) {
        await _clearActiveAttendancePointer(
          userId,
          expectedDocId: existing.first.id,
        );
      }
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
      if (status != AttendanceStatus.onDuty) {
        await _clearActiveAttendancePointer(userId);
      }
    }
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamTodayRecord(
    String userId,
  ) async* {
    _log('streamTodayRecord compatibility subscribe uid=$userId');
    yield* streamTodayDisplayRecord(userId)
        .map((doc) {
          if (doc == null) {
            _log('streamTodayRecord compatibility no doc uid=$userId');
            return <QueryDocumentSnapshot<Map<String, dynamic>>>[];
          }
          if (doc is QueryDocumentSnapshot<Map<String, dynamic>>) {
            _log(
              'streamTodayRecord compatibility returning query doc uid=$userId doc=${doc.id}',
            );
            return <QueryDocumentSnapshot<Map<String, dynamic>>>[doc];
          }
          _log(
            'streamTodayRecord compatibility received non-query doc uid=$userId doc=${doc.id}',
          );
          return <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        })
        .handleError((error, stackTrace) {
          _log(
            'streamTodayRecord compatibility error uid=$userId error=$error',
          );
          OfficeSuiteLogger.attendance(
            'streamTodayRecord compatibility stack uid=$userId error=$error stack=$stackTrace',
          );
        });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>?> streamTodayDisplayRecord(
    String userId,
  ) async* {
    final userIds = await _resolveAttendanceUserIds(userId);
    await _runAttendanceParityDiagnostics(userId, userIds);
    _log('streamTodayDisplayRecord subscribe uid=$userId aliases=$userIds');
    yield* _db
        .collection(_users)
        .doc(userId)
        .snapshots()
        .asyncMap((userSnap) async {
          final now = DateTime.now();
          final start = _startOfDay(now);
          final end = _endOfDay(now);
          _log(
            'streamTodayDisplayRecord user snapshot uid=$userId exists=${userSnap.exists} data=${userSnap.data()}',
          );
          final userData = userSnap.data() ?? <String, dynamic>{};
          final pointerDocId = _readStringField(
            userData,
            _activeAttendanceIdField,
          );

          if (pointerDocId != null) {
            try {
              // _log(
              //   'streamTodayDisplayRecord pointer doc start uid=$userId doc=$pointerDocId',
              // );
              final pointerDoc = await _db
                  .collection(_col)
                  .doc(pointerDocId)
                  .get();
              if (pointerDoc.exists) {
                final pointerData = pointerDoc.data() ?? <String, dynamic>{};
                final pointerCheckIn = _checkInDate(pointerData);
                final pointerCheckOut = _checkOutDate(pointerData);
                final isPointerToday =
                    pointerCheckIn != null &&
                    _isSameCalendarDay(pointerCheckIn, now);
                final isPointerOpenToday =
                    isPointerToday && pointerCheckOut == null;
                final isPointerClosedToday =
                    isPointerToday && pointerCheckOut != null;
                if (isPointerOpenToday || isPointerClosedToday) {
                  _log(
                    'streamTodayDisplayRecord using pointer doc=$pointerDocId uid=$userId '
                    'checkIn=${pointerCheckIn.toIso8601String()} checkOut=${pointerCheckOut?.toIso8601String()}',
                  );
                  return pointerDoc;
                }
                _log(
                  'streamTodayDisplayRecord ignoring stale pointer doc=$pointerDocId uid=$userId '
                  'checkIn=${pointerCheckIn?.toIso8601String()} checkOut=${pointerCheckOut?.toIso8601String()}',
                );
                await _clearActiveAttendancePointer(
                  userId,
                  expectedDocId: pointerDocId,
                );
              }
              // _log(
              //   'streamTodayDisplayRecord pointer doc missing uid=$userId doc=$pointerDocId',
              // );
            } catch (error) {
              // _log(
              //   'streamTodayDisplayRecord pointer doc failed uid=$userId doc=$pointerDocId error=$error',
              // );
              // OfficeSuiteLogger.attendance(
              //   'streamTodayDisplayRecord pointer doc stack uid=$userId doc=$pointerDocId '
              //   'error=$error stack=$stackTrace',
              // );
            }
          }

          try {
            _log(
              'streamTodayDisplayRecord whereIn fallback start uid=$userId aliases=[${_formatAliasList(userIds)}] '
              'start=${start.toIso8601String()} end=${end.toIso8601String()}',
            );
            final snap = await _db
                .collection(_col)
                .where('userId', whereIn: userIds)
                .get();
            _log(
              'streamTodayDisplayRecord fallback snapshot uid=$userId rawDocs=[${_describeDocs(snap.docs)}]',
            );
            final open = _openRecordsForDay(snap.docs, now);
            if (open.isNotEmpty) {
              await _setActiveAttendancePointer(userId, open.first);
              _log(
                'streamTodayDisplayRecord fallback selected open doc=${open.first.id} for uid=$userId',
              );
              return open.first;
            }
            final docs = filterByCheckInRange(snap.docs, start, end);
            sortByCheckInDesc(docs);
            if (docs.isNotEmpty) {
              await _setActiveAttendancePointer(userId, docs.first);
              _log(
                'streamTodayDisplayRecord fallback selected same-day doc=${docs.first.id} for uid=$userId',
              );
              return docs.first;
            }
          } catch (error, stackTrace) {
            _log(
              'streamTodayDisplayRecord fallback query failed uid=$userId error=$error',
            );
            OfficeSuiteLogger.attendance(
              'streamTodayDisplayRecord fallback query stack uid=$userId error=$error stack=$stackTrace',
            );
          }

          _log('streamTodayDisplayRecord no display doc for uid=$userId');
          return null;
        })
        .handleError((error, stackTrace) {
          _log(
            'streamTodayDisplayRecord stream error uid=$userId error=$error',
          );
          OfficeSuiteLogger.attendance(
            'streamTodayDisplayRecord stream stack uid=$userId error=$error stack=$stackTrace',
          );
        });
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamMonth(
    String userId,
    DateTime month,
  ) async* {
    final start = _startOfMonth(month);
    final end = _endOfMonth(month);
    final userIds = await _resolveAttendanceUserIds(userId);
    _log(
      'streamMonth subscribe uid=$userId aliases=[${_formatAliasList(userIds)}] '
      'start=${start.toIso8601String()} end=${end.toIso8601String()}',
    );
    yield* _db
        .collection(_col)
        .where('userId', whereIn: userIds)
        .snapshots()
        .map((snap) {
          _log(
            'streamMonth snapshot uid=$userId rawDocs=[${_describeDocs(snap.docs)}]',
          );
          return filterByCheckInRange(snap.docs, start, end);
        })
        .handleError((error, stackTrace) {
          _log('streamMonth stream error uid=$userId error=$error');
          OfficeSuiteLogger.attendance(
            'streamMonth stream stack uid=$userId error=$error stack=$stackTrace',
          );
        });
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamAllToday() {
    final now = DateTime.now();
    final start = _startOfDay(now);
    final end = _endOfDay(now);
    return _db
        .collection(_col)
        .snapshots()
        .map((snap) => filterByCheckInRange(snap.docs, start, end));
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getAttendanceStream(
    String userId,
    DateTime month,
  ) => streamMonth(userId, month);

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
