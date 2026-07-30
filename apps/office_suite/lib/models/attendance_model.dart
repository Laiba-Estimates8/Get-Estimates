import 'package:cloud_firestore/cloud_firestore.dart';

/// Status values — must match Firestore `status` exactly.
abstract class AttendanceStatus {
  static const onDuty = 'OnDuty'; // auto on login — currently working
  static const present = 'Present'; // checked out / day complete
  static const late = 'Late'; // HR/manual or late check-in
  static const absent = 'Absent'; // HR marks or no login
  static const leave = 'Leave'; // HR marks leave

  static const all = [onDuty, present, late, absent, leave];
}

class AttendanceModel {
  final String id;
  final String userId;
  final DateTime checkIn;
  final DateTime? checkOut;
  final double? latitude;
  final double? longitude;
  final double? checkOutLatitude;
  final double? checkOutLongitude;
  final String status;

  const AttendanceModel({
    required this.id,
    required this.userId,
    required this.checkIn,
    this.checkOut,
    this.latitude,
    this.longitude,
    this.checkOutLatitude,
    this.checkOutLongitude,
    required this.status,
  });

  /// Calendar date (year/month/day only, derived from checkIn).
  DateTime get date => DateTime(checkIn.year, checkIn.month, checkIn.day);

  bool get isCheckedOut => checkOut != null;

  bool get hasLocation => latitude != null && longitude != null;

  bool get hasCheckOutLocation =>
      checkOutLatitude != null && checkOutLongitude != null;

  /// Worked duration — null if not checked out yet.
  Duration? get workDuration => checkOut?.difference(checkIn);

  String get formattedWorkDuration {
    final d = workDuration;
    if (d == null) return '—';
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return '${h}h ${m}m';
  }

  factory AttendanceModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AttendanceModel(
      id: doc.id,
      userId: d['userId'] as String? ?? '',
      checkIn:
          _readDate(d['checkIn']) ??
          _readDate(d['date']) ??
          _readDate(d['attendanceDate']) ??
          DateTime.now(),
      checkOut: _readDate(d['checkOut']),
      latitude: (d['latitude'] as num?)?.toDouble(),
      longitude: (d['longitude'] as num?)?.toDouble(),
      checkOutLatitude: (d['checkOutLatitude'] as num?)?.toDouble(),
      checkOutLongitude: (d['checkOutLongitude'] as num?)?.toDouble(),
      status: d['status'] as String? ?? AttendanceStatus.onDuty,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'checkIn': Timestamp.fromDate(checkIn),
    'checkOut': checkOut != null ? Timestamp.fromDate(checkOut!) : null,
    'latitude': latitude,
    'longitude': longitude,
    'checkOutLatitude': checkOutLatitude,
    'checkOutLongitude': checkOutLongitude,
    'status': status,
  };
}

DateTime? _readDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
