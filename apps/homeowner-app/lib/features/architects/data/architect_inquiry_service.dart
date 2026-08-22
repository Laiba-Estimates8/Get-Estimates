import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';

class ArchitectInquiryService {
  ArchitectInquiryService._();

  static final instance = ArchitectInquiryService._();

  Future<void> createInquiry({
    required String architectUid,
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
      throw ArgumentError('Architect profile is missing.');
    }
    final data = <String, Object?>{
      'architectUid': architectUid,
      'homeownerUid': user.uid,
      'homeownerName': homeownerName.trim(),
      'projectTitle': projectTitle.trim(),
      'projectType': projectType.trim(),
      'location': location.trim(),
      'description': description.trim(),
      'status': 'new',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (areaSqFt case final value?) data['areaSqFt'] = value;
    // Keep inquiry creation as one permitted operation. The architect can
    // open the inquiry and start the conversation from the architect app;
    // creating a nested message here can fail when the deployed rules are
    // older than the optional conversation subcollection rules.
    await FirebaseFirestore.instance
        .collection('architect_inquiries')
        .add(data);
  }
}
