import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/auth/data/repositories/homeowner_auth_repository_impl.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile_data.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeownerProfileRepository {
  HomeownerProfileRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    HomeownerAuthRepositoryImpl? authenticationRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _authenticationRepository =
           authenticationRepository ?? HomeownerAuthRepositoryImpl();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final HomeownerAuthRepositoryImpl _authenticationRepository;

  Stream<HomeownerProfileData?> watchCurrentProfile() {
    final user = HomeownerAuthSessionUseCase.instance.authenticatedUser;
    if (user == null) {
      return Stream<HomeownerProfileData?>.value(null);
    }
    return _firestore.collection('users').doc(user.uid).snapshots().map((doc) {
      final data = doc.data();
      final name = _nameFromSources(user, data);
      final phone = _phoneFromSources(user, data);
      return HomeownerProfileData(
        name: name.isEmpty ? 'User' : name,
        phoneNumber: phone.isEmpty ? '+00 000 0000000' : phone,
      );
    });
  }

  Future<HomeownerProfileData?> fetchCurrentProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      final data = doc.data();
      return HomeownerProfileData(
        name: _nameFromSources(user, data),
        phoneNumber: _phoneFromSources(user, data),
      );
    } catch (_) {
      return HomeownerProfileData(
        name: _nameFromSources(user, null),
        phoneNumber: _phoneFromSources(user, null),
      );
    }
  }

  Future<void> updateProfileName(String name) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in again to save changes.');
    }
    await user.updateDisplayName(name);
    await _firestore.collection('users').doc(user.uid).set({
      'fullName': name,
      'name': name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> signOut() async {
    await _authenticationRepository.signOut();
    await LocalStorageService.instance.setIsLoggedIn(false);
  }

  Future<void> scheduleAccountDeletion() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final scheduledFor = DateTime.now().add(const Duration(days: 7));
    await _firestore.collection('users').doc(user.uid).set({
      'accountDeletionRequestedAt': FieldValue.serverTimestamp(),
      'accountDeletionScheduledFor': Timestamp.fromDate(scheduledFor),
      'accountStatus': 'pending_deletion',
    }, SetOptions(merge: true));
  }

  Stream<FabricatorProfileData?> watchFabricatorProfile({
    required String vendorId,
    required String fallbackName,
    required String fallbackCompany,
    required String fallbackAvatarUrl,
  }) {
    if (vendorId.isEmpty) return Stream<FabricatorProfileData?>.value(null);
    return _firestore.collection('fabricators').doc(vendorId).snapshots().map((
      doc,
    ) {
      final map = doc.data() ?? const <String, dynamic>{};
      return FabricatorProfileData(
        name: _firstNonEmpty([
          map['fullName'],
          map['name'],
          map['displayName'],
          fallbackName,
        ], fallback: 'Fabricator'),
        company: _firstNonEmpty([
          map['companyName'],
          map['businessName'],
          map['vendorCompany'],
          fallbackCompany,
        ]),
        role: _firstNonEmpty([
          map['profession'],
          map['trade'],
          map['roleLabel'],
        ], fallback: 'Architect & Designer'),
        city: _firstNonEmpty([map['city'], map['location'], map['address']]),
        phone: _firstNonEmpty([map['phoneNumber'], map['phone']]),
        email: _firstNonEmpty([map['email']]),
        about: _firstNonEmpty(
          [map['bio'], map['about'], map['description']],
          fallback:
              'Professional fabricator available for residential and commercial projects, with a focus on quality finishing and practical site solutions.',
        ),
        avatarUrl: _firstNonEmpty([
          resolveFirestoreImageUri(map),
          map['photoURL'],
          map['profileImageUrl'],
          map['profileImage'],
          map['avatarUrl'],
          fallbackAvatarUrl,
        ]),
        ratingValue: _numFromAny(
          map['rating'] ?? map['ratings'] ?? map['averageRating'],
        ),
        jobsValue: _intFromAny(
          map['completedProjects'] ??
              map['completedJobs'] ??
              map['jobsCompleted'] ??
              map['totalSales'],
        ),
        productsValue: _intFromAny(
          map['productsCount'] ?? map['totalProducts'] ?? map['products'],
        ),
        totalViewsValue: _intFromAny(
          map['totalViews'] ?? map['views'] ?? map['profileViews'],
        ),
      );
    });
  }

  static String _nameFromSources(User? user, Map<String, dynamic>? firestore) {
    if (firestore != null) {
      for (final key in ['fullName', 'name', 'firstName']) {
        final value = firestore[key]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
    return user?.displayName?.trim() ?? '';
  }

  static String _phoneFromSources(User? user, Map<String, dynamic>? firestore) {
    if (firestore != null) {
      for (final key in ['phoneE164', 'phoneNumber', 'phone']) {
        final value = firestore[key]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
    return user?.phoneNumber?.trim() ?? '';
  }

  static String _firstNonEmpty(List<dynamic> values, {String fallback = ''}) {
    for (final value in values) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
    return fallback;
  }

  static double _numFromAny(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}') ?? 0;
  }

  static int _intFromAny(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse('${value ?? ''}') ?? 0;
  }
}
