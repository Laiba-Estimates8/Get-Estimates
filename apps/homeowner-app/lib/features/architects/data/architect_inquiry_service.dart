import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Homeowner authentication is required.');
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
    await FirebaseFirestore.instance
        .collection('architect_inquiries')
        .add(data);
  }
}
