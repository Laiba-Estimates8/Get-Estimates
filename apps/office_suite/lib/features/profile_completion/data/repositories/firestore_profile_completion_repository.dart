import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:office_suite/features/profile_completion/domain/entities/profile_completion_status.dart';
import 'package:office_suite/features/profile_completion/domain/repositories/profile_completion_repository.dart';

class FirestoreProfileCompletionRepository
    implements ProfileCompletionRepository {
  FirestoreProfileCompletionRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  @override
  Future<ActiveShiftStatus?> loadActiveShift(String userId) async {
    final snapshot = await _firestore
        .collection('attendance')
        .where('userId', isEqualTo: userId)
        .get();
    final now = DateTime.now();
    DateTime? latestCheckIn;

    for (final document in snapshot.docs) {
      final data = document.data();
      if (data['checkOut'] != null) continue;
      final checkIn = (data['checkIn'] as Timestamp?)?.toDate();
      if (checkIn == null ||
          checkIn.year != now.year ||
          checkIn.month != now.month ||
          checkIn.day != now.day) {
        continue;
      }
      if (latestCheckIn == null || checkIn.isAfter(latestCheckIn)) {
        latestCheckIn = checkIn;
      }
    }

    return latestCheckIn == null
        ? null
        : ActiveShiftStatus(checkIn: latestCheckIn);
  }

  @override
  Future<ProfileCompletionStatus> loadProfileStatus({
    required String userId,
    required String fallbackRole,
  }) async {
    final users = _firestore.collection('users');
    DocumentSnapshot<Map<String, dynamic>> profile = await users
        .doc(userId)
        .get();

    if (!profile.exists) {
      final byUid = await users.where('uid', isEqualTo: userId).limit(1).get();
      if (byUid.docs.isNotEmpty) profile = byUid.docs.first;
    }

    final authEmail = _auth.currentUser?.email?.trim() ?? '';
    if (!profile.exists && authEmail.isNotEmpty) {
      final byEmail = await users
          .where('email', isEqualTo: authEmail)
          .limit(1)
          .get();
      if (byEmail.docs.isNotEmpty) profile = byEmail.docs.first;
    }

    final data = profile.data() ?? const <String, dynamic>{};
    final missing = <String>[];
    if (_isBlank(data['phone'])) missing.add('Phone number');
    if (_isBlank(data['cnic'])) missing.add('CNIC');
    if (_isBlank(data['address'])) missing.add('Address');
    if (_firstText(data, const ['bankName', 'bank', 'bankTitle']).isEmpty) {
      missing.add('Bank name');
    }
    if (_firstText(data, const [
      'accountNumber',
      'accountNo',
      'iban',
    ]).isEmpty) {
      missing.add('Account number');
    }
    if (!_hasDate(data, const ['dateOfBirth', 'dob', 'birthDate'])) {
      missing.add('Date of birth');
    }

    final fallbackId = authEmail.contains('@')
        ? authEmail.split('@').first.toUpperCase()
        : userId;
    return ProfileCompletionStatus(
      userId: userId,
      name: _firstText(data, const ['fullName', 'name']).isEmpty
          ? fallbackId
          : _firstText(data, const ['fullName', 'name']),
      role: _firstText(data, const ['role']).isEmpty
          ? fallbackRole
          : _firstText(data, const ['role']),
      employeeId: _firstText(data, const ['employeeId']).isEmpty
          ? fallbackId
          : _firstText(data, const ['employeeId']),
      missingFields: List.unmodifiable(missing),
      baseSalary: (data['baseSalary'] as num?)?.toDouble(),
    );
  }

  bool _isBlank(Object? value) =>
      value == null || value.toString().trim().isEmpty;

  String _firstText(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  bool _hasDate(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is Timestamp || value is DateTime) return true;
      if (value is String &&
          value.trim().isNotEmpty &&
          DateTime.tryParse(value.trim()) != null) {
        return true;
      }
    }
    return false;
  }
}
