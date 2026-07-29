import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? payrollAttendanceRecordDate(Map<String, dynamic> data) {
  return _readDate(data['checkIn']) ??
      _readDate(data['date']) ??
      _readDate(data['attendanceDate']);
}

bool payrollAttendanceRecordIsInRange(
  Map<String, dynamic> data, {
  required DateTime start,
  required DateTime end,
}) {
  final date = payrollAttendanceRecordDate(data);
  if (date == null) return false;
  return !date.isBefore(start) && !date.isAfter(end);
}

Map<String, List<Map<String, dynamic>>> groupPayrollAttendanceByUser({
  required Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> attendanceDocs,
  required Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> users,
}) {
  final aliasesByUserId = <String, Set<String>>{};
  final userIdByAlias = <String, String>{};

  for (final userDoc in users) {
    final aliases = payrollUserAttendanceAliases(userDoc.id, userDoc.data());
    aliasesByUserId[userDoc.id] = aliases;
    for (final alias in aliases) {
      userIdByAlias[alias] = userDoc.id;
    }
  }

  final grouped = <String, List<Map<String, dynamic>>>{};
  final seenDocIdsByUser = <String, Set<String>>{};

  for (final doc in attendanceDocs) {
    final data = doc.data();
    final recordAliases = payrollAttendanceRecordAliases(data);
    final targetUserIds = <String>{};
    for (final alias in recordAliases) {
      final userId = userIdByAlias[alias];
      if (userId != null && userId.isNotEmpty) {
        targetUserIds.add(userId);
      }
    }

    if (targetUserIds.isEmpty) {
      final rawUserId = _readString(data['userId']);
      if (rawUserId.isNotEmpty) targetUserIds.add(rawUserId);
    }

    for (final userId in targetUserIds) {
      final seen = seenDocIdsByUser.putIfAbsent(userId, () => <String>{});
      if (!seen.add(doc.id)) continue;
      grouped.putIfAbsent(userId, () => <Map<String, dynamic>>[]).add({
        ...data,
        '_docId': doc.id,
      });
    }
  }

  return grouped;
}

Set<String> payrollUserAttendanceAliases(
  String userDocId,
  Map<String, dynamic> user,
) {
  final aliases = <String>{};
  _addAlias(aliases, userDocId);
  _addAlias(aliases, user['uid']);
  _addAlias(aliases, user['userId']);
  _addAlias(aliases, user['authUid']);
  _addAlias(aliases, user['employeeId']);
  _addAlias(aliases, user['employeeID']);
  _addAlias(aliases, user['staffId']);
  _addAlias(aliases, user['activeAttendanceUserId']);
  _addAliasList(aliases, user['attendanceAliases']);
  _addAliasList(aliases, user['legacyAttendanceUserIds']);
  return aliases;
}

Set<String> payrollAttendanceRecordAliases(Map<String, dynamic> data) {
  final aliases = <String>{};
  _addAlias(aliases, data['userId']);
  _addAlias(aliases, data['uid']);
  _addAlias(aliases, data['employeeId']);
  _addAlias(aliases, data['employeeID']);
  _addAlias(aliases, data['staffId']);
  _addAlias(aliases, data['activeAttendanceUserId']);
  _addAliasList(aliases, data['attendanceAliases']);
  _addAliasList(aliases, data['legacyAttendanceUserIds']);
  return aliases;
}

DateTime? _readDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

String _readString(dynamic value) => (value ?? '').toString().trim();

void _addAlias(Set<String> aliases, dynamic value) {
  final alias = _readString(value);
  if (alias.isNotEmpty) aliases.add(alias);
}

void _addAliasList(Set<String> aliases, dynamic value) {
  if (value is Iterable) {
    for (final item in value) {
      _addAlias(aliases, item);
    }
  }
}
