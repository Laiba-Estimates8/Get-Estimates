import 'dart:async';
import 'dart:io';

import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/domain/repositories/fabricator_past_projects_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FirestoreFabricatorPastProjectsRepository
    implements FabricatorPastProjectsRepository {
  FirestoreFabricatorPastProjectsRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  @override
  Stream<List<FabricatorPastProject>> watchProjects() {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      return Stream<List<FabricatorPastProject>>.value(
        const <FabricatorPastProject>[],
      );
    }
    return _projectsRef(uid)
        .orderBy('displayOrder')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => _projectFromDoc(doc.id, doc.data()))
              .toList(growable: false),
        );
  }

  @override
  Future<FabricatorPastProject?> loadProjectById(String projectId) async {
    final uid = _requireUid();
    final snapshot = await _projectsRef(uid).doc(projectId).get();
    final data = snapshot.data();
    if (data == null) {
      return null;
    }
    return _projectFromDoc(snapshot.id, data);
  }

  @override
  Future<void> saveProject(FabricatorPastProject project) async {
    final uid = _requireUid();
    final projectId = project.id.trim().isEmpty
        ? 'pp-${DateTime.now().millisecondsSinceEpoch}'
        : project.id.trim();
    final imageUris = await _uploadLocalImages(
      uid: uid,
      projectId: projectId,
      imageUris: project.imageUris,
    );
    final docRef = _projectsRef(uid).doc(projectId);
    final existing = await docRef.get();
    final data = <String, Object?>{
      'id': projectId,
      'ownerUid': uid,
      'title': project.title.trim(),
      'summary': project.summary.trim(),
      'description': project.description.trim(),
      'locationLabel': project.locationLabel.trim(),
      'startedOn': project.startedOn.trim(),
      'completedOn': project.completedOn.trim(),
      'priceLabel': project.priceLabel.trim(),
      'displayOrder': project.displayOrder,
      'tags': project.tags,
      'coverImagePath': imageUris.isEmpty ? '' : imageUris.first,
      'imagePaths': imageUris,
      'imageCount': imageUris.length,
      'isPublishedOnProfile': project.isPublishedOnProfile,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (!existing.exists) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    await docRef.set(data, SetOptions(merge: true));
  }

  @override
  Future<void> reorderProjects(List<String> orderedIds) async {
    final uid = _requireUid();
    final batch = _firestore.batch();
    for (var index = 0; index < orderedIds.length; index += 1) {
      final id = orderedIds[index].trim();
      if (id.isEmpty) {
        continue;
      }
      batch.update(_projectsRef(uid).doc(id), <String, Object?>{
        'displayOrder': index,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  CollectionReference<Map<String, dynamic>> _projectsRef(String uid) {
    return _firestore
        .collection('fabricators')
        .doc(uid)
        .collection('past_projects');
  }

  FabricatorPastProject _projectFromDoc(
    String docId,
    Map<String, dynamic> data,
  ) {
    final imagePaths = _stringList(data['imagePaths']);
    final cover = _stringValue(data['coverImagePath']);
    final images = imagePaths.isEmpty && cover.isNotEmpty
        ? <String>[cover]
        : imagePaths;
    return FabricatorPastProject(
      id: _stringValue(data['id'], fallback: docId),
      title: _stringValue(data['title']),
      summary: _stringValue(data['summary']),
      description: _stringValue(data['description']),
      locationLabel: _stringValue(data['locationLabel']),
      startedOn: _stringValue(data['startedOn']),
      completedOn: _stringValue(data['completedOn']),
      priceLabel: _stringValue(data['priceLabel']),
      displayOrder: _intValue(data['displayOrder']),
      tags: _stringList(data['tags']),
      imageUris: images,
      isPublishedOnProfile: data['isPublishedOnProfile'] != false,
    );
  }

  Future<List<String>> _uploadLocalImages({
    required String uid,
    required String projectId,
    required List<String> imageUris,
  }) async {
    final uploaded = <String>[];
    for (var index = 0; index < imageUris.length; index += 1) {
      final uri = imageUris[index].trim();
      if (uri.isEmpty) {
        continue;
      }
      if (!_isLocalFilePath(uri)) {
        uploaded.add(uri);
        continue;
      }
      final file = File(uri);
      if (!file.existsSync()) {
        continue;
      }
      final extension = _imageExtension(uri);
      final fileName =
          'image_${index}_${DateTime.now().millisecondsSinceEpoch}$extension';
      final ref = _storage.ref(
        'fabricators/past_projects/$uid/$projectId/$fileName',
      );
      final metadata = SettableMetadata(contentType: _contentType(extension));
      await ref.putFile(file, metadata);
      uploaded.add(await ref.getDownloadURL());
    }
    return uploaded;
  }

  String _requireUid() {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      throw StateError('Sign in before managing past projects.');
    }
    return uid;
  }

  bool _isLocalFilePath(String value) {
    return !value.startsWith('assets/') &&
        !value.startsWith('http://') &&
        !value.startsWith('https://') &&
        !value.startsWith('gs://') &&
        !value.startsWith('data:');
  }

  List<String> _stringList(Object? value) {
    if (value is! Iterable) {
      return const <String>[];
    }
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  String _stringValue(Object? value, {String fallback = ''}) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  int _intValue(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _imageExtension(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) {
      return '.png';
    }
    if (lower.endsWith('.webp')) {
      return '.webp';
    }
    if (lower.endsWith('.heic')) {
      return '.heic';
    }
    if (lower.endsWith('.heif')) {
      return '.heif';
    }
    return '.jpg';
  }

  String _contentType(String extension) {
    switch (extension) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.heic':
        return 'image/heic';
      case '.heif':
        return 'image/heif';
      default:
        return 'image/jpeg';
    }
  }
}
