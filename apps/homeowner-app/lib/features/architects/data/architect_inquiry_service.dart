import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';

class ArchitectInquiryService {
  ArchitectInquiryService._();

  static final instance = ArchitectInquiryService._();

  static String directInquiryId({
    required String homeownerUid,
    required String architectUid,
  }) => 'architect_contact_${homeownerUid}_$architectUid';

  Future<String> ensureDirectConversation({
    required String architectUid,
    required String architectName,
    String architectAvatarUrl = '',
  }) async {
    final user =
        HomeownerAuthSessionUseCase.instance.authenticatedUser ??
        FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Homeowner authentication is required.');
    }
    final normalizedArchitectUid = architectUid.trim();
    if (normalizedArchitectUid.isEmpty) {
      throw ArgumentError('Designer profile is missing.');
    }
    final inquiryId = directInquiryId(
      homeownerUid: user.uid,
      architectUid: normalizedArchitectUid,
    );
    final ref = FirebaseFirestore.instance
        .collection('architect_inquiries')
        .doc(inquiryId);
    var exists = false;
    try {
      exists = (await ref.get()).exists;
    } on FirebaseException catch (error) {
      // A missing deterministic document may be unreadable under participant-
      // based rules until it is created. Creation below is still authorized.
      if (error.code != 'permission-denied') rethrow;
    }
    if (!exists) {
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
        throw StateError('Sign in again to continue.');
      }
      try {
        await ref.set(<String, Object?>{
          'architectUid': normalizedArchitectUid,
          'architectName': architectName.trim().isEmpty
              ? 'Designer'
              : architectName.trim(),
          'architectAvatarUrl': architectAvatarUrl.trim(),
          'homeownerUid': user.uid,
          'homeownerName': user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : 'Homeowner',
          'projectTitle': 'Architecture consultation',
          'projectType': 'Architecture consultation',
          'location': '',
          'description': '',
          'status': 'new',
          'homeownerUnread': false,
          'architectUnread': false,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } on FirebaseException catch (error) {
        // Another device can create this deterministic conversation after the
        // preflight. Rules reject replacement; return only the matching thread.
        if (error.code != 'permission-denied') rethrow;
        final existing = (await ref.get()).data();
        if (FirebaseAuth.instance.currentUser?.uid != user.uid ||
            existing?['homeownerUid'] != user.uid ||
            existing?['architectUid'] != normalizedArchitectUid) {
          rethrow;
        }
      }
    }
    return inquiryId;
  }

  Future<String> createInquiry({
    required String architectUid,
    String architectName = 'Designer',
    String architectAvatarUrl = '',
    required String homeownerName,
    required String projectTitle,
    required String projectType,
    required String location,
    required String description,
    int? areaSqFt,
  }) async {
    final user =
        HomeownerAuthSessionUseCase.instance.authenticatedUser ??
        FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Homeowner authentication is required.');
    }
    if (architectUid.trim().isEmpty) {
      throw ArgumentError('Designer profile is missing.');
    }
    final data = <String, Object?>{
      'architectUid': architectUid,
      'architectName': architectName.trim().isEmpty
          ? 'Designer'
          : architectName.trim(),
      'architectAvatarUrl': architectAvatarUrl.trim(),
      'homeownerUid': user.uid,
      'homeownerName': homeownerName.trim(),
      'projectTitle': projectTitle.trim(),
      'projectType': projectType.trim(),
      'location': location.trim(),
      'description': description.trim(),
      'status': 'new',
      'homeownerUnread': false,
      'architectUnread': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (areaSqFt case final value?) data['areaSqFt'] = value;
    // Keep inquiry creation as one permitted operation. The architect can
    // open the inquiry and start the conversation from the architect app;
    // creating a nested message here can fail when the deployed rules are
    // older than the optional conversation subcollection rules.
    final ref = await FirebaseFirestore.instance
        .collection('architect_inquiries')
        .add(data);
    return ref.id;
  }
}
