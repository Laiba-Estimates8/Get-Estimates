import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:app/features/architect_workspace/domain/architect_design_taxonomy.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cross_file/cross_file.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/workspace_recovery.dart';
import '../domain/project_uploads.dart';
import 'project_upload_repository.dart';

class ArchitectPortfolioItem {
  const ArchitectPortfolioItem({
    required this.title,
    required this.detail,
    this.imagePath,
    this.documentUrl,
    this.documentPath,
    this.fileName,
  });

  final String title;
  final String detail;
  final String? imagePath;
  final String? documentUrl;
  final String? documentPath;
  final String? fileName;

  Map<String, Object?> toJson() => {
    'title': title,
    'detail': detail,
    'imagePath': imagePath,
    'documentUrl': documentUrl,
    'documentPath': documentPath,
    'fileName': fileName,
  };

  factory ArchitectPortfolioItem.fromJson(Map<String, dynamic> json) =>
      ArchitectPortfolioItem(
        title: json['title'] as String? ?? 'Untitled project',
        detail: json['detail'] as String? ?? '',
        imagePath: json['imagePath'] as String?,
        documentUrl: json['documentUrl'] as String?,
        documentPath: json['documentPath'] as String?,
        fileName: json['fileName'] as String?,
      );
}

class ArchitectProjectItem {
  const ArchitectProjectItem({
    required this.title,
    required this.client,
    required this.status,
    this.description = '',
    this.descriptionHtml = '',
    this.assetUrls = const [],
    this.id = '',
    this.uploadOperationId,
  });

  final String title;
  final String client;
  final String status;
  final String description;
  final String descriptionHtml;
  final List<String> assetUrls;
  final String id;
  final String? uploadOperationId;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'client': client,
    'status': status,
    'description': description,
    if (descriptionHtml.isNotEmpty) 'descriptionHtml': descriptionHtml,
    'assetUrls': assetUrls,
    if (uploadOperationId != null) 'uploadOperationId': uploadOperationId,
  };

  factory ArchitectProjectItem.fromJson(Map<String, dynamic> json) =>
      ArchitectProjectItem(
        id: json['id'] as String? ?? '',
        uploadOperationId: json['uploadOperationId'] as String?,
        title: json['title'] as String? ?? 'Untitled project',
        client: json['client'] as String? ?? '',
        status: json['status'] as String? ?? 'Planning',
        description: json['description'] as String? ?? '',
        descriptionHtml: json['descriptionHtml'] as String? ?? '',
        assetUrls:
            (json['assetUrls'] as List?)?.whereType<String>().toList() ??
            const [],
      );
}

class ArchitectServiceItem {
  const ArchitectServiceItem({required this.name, required this.rate});

  final String name;
  final String rate;

  Map<String, Object?> toJson() => {'name': name, 'rate': rate};

  factory ArchitectServiceItem.fromJson(Map<String, dynamic> json) =>
      ArchitectServiceItem(
        name: json['name'] as String? ?? '',
        rate: json['rate'] as String? ?? '',
      );
}

class ArchitectWorkspaceStore extends ChangeNotifier
    implements WorkspaceRecoveryRepository {
  ArchitectWorkspaceStore._() {
    try {
      FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user == null) {
          unawaited(clearActiveSession());
        } else if (_activeUid != null && _activeUid != user.uid) {
          _resetActiveState();
          notifyListeners();
        }
      });
    } catch (_) {
      // Pure widget tests may construct the compatibility store without
      // initializing Firebase. Runtime sessions always install this listener.
    }
  }

  static final instance = ArchitectWorkspaceStore._();

  static const _portfolioKey = 'architectPortfolio';
  static const _projectsKey = 'architectProjects';
  static const _designsKey = 'architectDesigns';
  static const _profileKey = 'architectProfileComplete';
  static const _professionalInfoKey = 'architectProfessionalInfo';
  static const _serviceRatesKey = 'architectServiceRates';
  static const _profileNameKey = 'architectProfileName';
  static const _studioNameKey = 'architectStudioName';
  static const _profileRoleKey = 'architectProfileRole';
  static const _profileLocationKey = 'architectProfileLocation';
  static const _profileBioKey = 'architectProfileBio';
  static const _profileSpecialtiesKey = 'architectProfileSpecialties';
  static const _completeRateKey = 'architectCompleteRate';
  static const _drawingsRateKey = 'architectDrawingsRate';
  static const _profilePhotoUrlKey = 'architectProfilePhotoUrl';
  static const _additionalServicesKey = 'architectAdditionalServices';
  static const _cachePrefix = 'architectWorkspace.v2';
  static const _activeUidKey = 'architectWorkspace.v2.activeUid';
  static const _migrationKey = 'architectWorkspace.v2.legacyCleared';

  final List<ArchitectPortfolioItem> portfolio = [];
  final List<ArchitectProjectItem> projects = [];
  final List<String> designs = [];
  final List<ArchitectServiceItem> additionalServices = [];
  bool profileComplete = false;
  bool professionalInfoAdded = false;
  bool serviceRatesAdded = false;
  String profileName = '';
  String studioName = '';
  String profileRole = 'Designer';
  String profileLocation = '';
  String profileBio = '';
  String profileSpecialties = '';
  String completePackageRate = '';
  String drawingsRate = '';
  String profilePhotoUrl = '';
  bool isSyncing = false;
  String? syncError;
  bool pendingChanges = false;
  int _revision = 0;
  DateTime? lastSyncedAt;
  String? _activeUid;
  int _sessionGeneration = 0;
  Future<void> _saveTail = Future.value();
  int _remoteRevision = 0;
  Future<void>? _loadFuture;
  bool isLoading = false;

  Future<void> refreshAfterProjectUpload() async {
    // A read already in flight may have started before the upload committed.
    await _loadFuture;
    await load();
  }

  (String, int) _captureSession() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sign in again before saving.');
    return (uid, _sessionGeneration);
  }

  void _checkSession((String, int) session) {
    if (FirebaseAuth.instance.currentUser?.uid != session.$1 ||
        _sessionGeneration != session.$2) {
      throw StateError(
        'Your session changed. Reopen the editor before saving.',
      );
    }
  }

  String _key(String base, String uid) => '$_cachePrefix.$uid.$base';

  Future<void> load() {
    return _loadFuture ??= _loadAndNotify().whenComplete(() {
      _loadFuture = null;
    });
  }

  Future<void> _loadAndNotify() async {
    isLoading = true;
    // Defer notification past initState/build of a newly opened workspace page.
    await Future<void>.value();
    notifyListeners();
    try {
      await _saveTail;
      await _loadWorkspace();
    } catch (_) {
      syncError =
          'Unable to load your workspace. Check your connection and retry.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadWorkspace() async {
    final preferences = await SharedPreferences.getInstance();
    await _clearLegacyCache(preferences);
    final uid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) {
      _resetActiveState();
      await preferences.remove(_activeUidKey);
      notifyListeners();
      return;
    }
    if (_activeUid == uid) {
      // Do not replace newer in-memory edits with an older device cache.
      await _loadRemote();
      return;
    }
    if (_activeUid != uid) _resetActiveState();
    _activeUid = uid;
    final session = _captureSession();
    await preferences.setString(_activeUidKey, uid);
    if (FirebaseAuth.instance.currentUser?.uid != uid ||
        _sessionGeneration != session.$2) {
      return;
    }
    pendingChanges = preferences.getBool(_key('pendingChanges', uid)) ?? false;
    _remoteRevision = preferences.getInt(_key('remoteRevision', uid)) ?? 0;
    if (pendingChanges) {
      syncError = 'Some changes are waiting to sync. Pull to retry.';
    }
    _decodeList(
      preferences.getString(_key(_portfolioKey, uid)),
      portfolio,
      ArchitectPortfolioItem.fromJson,
    );
    _decodeList(
      preferences.getString(_key(_projectsKey, uid)),
      projects,
      ArchitectProjectItem.fromJson,
    );
    designs
      ..clear()
      ..addAll(preferences.getStringList(_key(_designsKey, uid)) ?? const []);
    _decodeList(
      preferences.getString(_key(_additionalServicesKey, uid)),
      additionalServices,
      ArchitectServiceItem.fromJson,
    );
    profileComplete = preferences.getBool(_key(_profileKey, uid)) ?? false;
    professionalInfoAdded =
        preferences.getBool(_key(_professionalInfoKey, uid)) ?? false;
    serviceRatesAdded =
        preferences.getBool(_key(_serviceRatesKey, uid)) ?? false;
    profileName =
        preferences.getString(_key(_profileNameKey, uid)) ?? profileName;
    studioName = preferences.getString(_key(_studioNameKey, uid)) ?? studioName;
    profileRole =
        preferences.getString(_key(_profileRoleKey, uid)) ?? profileRole;
    profileLocation =
        preferences.getString(_key(_profileLocationKey, uid)) ??
        profileLocation;
    profileBio = preferences.getString(_key(_profileBioKey, uid)) ?? profileBio;
    profileSpecialties =
        preferences.getString(_key(_profileSpecialtiesKey, uid)) ??
        profileSpecialties;
    completePackageRate =
        preferences.getString(_key(_completeRateKey, uid)) ??
        completePackageRate;
    drawingsRate =
        preferences.getString(_key(_drawingsRateKey, uid)) ?? drawingsRate;
    profilePhotoUrl =
        preferences.getString(_key(_profilePhotoUrlKey, uid)) ??
        profilePhotoUrl;
    final recovery = preferences.getString(_key('recoverySnapshot', uid));
    if (recovery != null) {
      final previous = Map<String, dynamic>.from(_workspaceSnapshot());
      try {
        final envelope = jsonDecode(recovery) as Map<String, dynamic>;
        _applyRecoveryWorkspace(
          Map<String, dynamic>.from(envelope['workspace'] as Map),
        );
        _remoteRevision = (envelope['remoteRevision'] as num?)?.toInt() ?? 0;
        pendingChanges = envelope['pending'] == true;
        syncError = pendingChanges
            ? 'Changes on this device are waiting to sync.'
            : null;
      } catch (_) {
        _applyRecoveryWorkspace(previous);
        pendingChanges = true;
        syncError =
            'Recovery data could not be read. Review the cloud and device versions before syncing.';
      }
    }
    _checkSession(session);
    await _loadRemote();
    notifyListeners();
  }

  Future<void> savePortfolio(ArchitectPortfolioItem item) async {
    portfolio.add(item);
    await _persist();
  }

  Future<void> updatePortfolio(int index, ArchitectPortfolioItem item) async {
    if (index < 0 || index >= portfolio.length) return;
    portfolio[index] = item;
    await _persist();
  }

  Future<void> deletePortfolio(int index) async {
    if (index < 0 || index >= portfolio.length) return;
    final item = portfolio.removeAt(index);
    if (item.documentPath != null && item.documentPath!.isNotEmpty) {
      try {
        await FirebaseStorage.instance.ref(item.documentPath!).delete();
      } catch (_) {}
    }
    await _persist();
  }

  Future<void> savePortfolioDocument({
    required XFile file,
    required String title,
    required String detail,
  }) async {
    final session = _captureSession();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Please sign in before importing a portfolio document.');
    }
    final safeName = file.name.trim().isEmpty
        ? 'portfolio-document.pdf'
        : file.name.trim();
    final ref = FirebaseStorage.instance.ref(
      'architect_portfolio/${user.uid}/${DateTime.now().microsecondsSinceEpoch}_$safeName',
    );
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw StateError('The selected portfolio document is empty.');
    }
    final upload = await ref.putData(
      bytes,
      SettableMetadata(
        contentType: _portfolioContentType(safeName),
        customMetadata: {'ownerUid': user.uid, 'role': 'architect'},
      ),
    );
    final documentUrl = await upload.ref.getDownloadURL();
    _checkSession(session);
    await savePortfolio(
      ArchitectPortfolioItem(
        title: title.trim().isEmpty ? safeName : title.trim(),
        detail: detail.trim(),
        documentUrl: documentUrl,
        documentPath: ref.fullPath,
        fileName: safeName,
      ),
    );
  }

  String _portfolioContentType(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.doc')) return 'application/msword';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    return 'application/pdf';
  }

  Future<void> saveProject(ArchitectProjectItem item) async {
    _revision++;
    final existing = item.id.isEmpty
        ? -1
        : projects.indexWhere((project) => project.id == item.id);
    if (existing < 0) {
      projects.add(item);
    } else {
      projects[existing] = item;
    }
    await _persist();
  }

  Future<void> updateProject(int index, ArchitectProjectItem item) async {
    _revision++;
    if (index < 0 || index >= projects.length) return;
    projects[index] = item;
    await _persist();
  }

  Future<void> deleteProject(int index) async {
    _revision++;
    if (index < 0 || index >= projects.length) return;
    projects.removeAt(index);
    await _persist();
  }

  // Compatibility entry points; new presentation flows use ProjectUploadCubit.
  Future<void> saveProjectWithAssets({
    required String operationId,
    required String title,
    required String client,
    required String description,
    required List<XFile> assets,
  }) => ProjectUploadRepository.instance.enqueue(
    ProjectUploadDraft(
      sessionKey: ProjectUploadRepository.instance.captureSession(),
      operationId: operationId,
      project: {
        'id': '',
        'title': title.trim(),
        'client': client.trim(),
        'description': description.trim(),
        'status': 'Planning',
        'assetUrls': <String>[],
      },
      assetPaths: assets.map((asset) => asset.path).toList(),
    ),
  );

  Future<void> updateProjectWithAssets({
    required int index,
    required String title,
    required String client,
    required String description,
    required List<XFile> newAssets,
  }) async {
    if (index < 0 || index >= projects.length) {
      throw StateError('This project is no longer available.');
    }
    final current = projects[index];
    await ProjectUploadRepository.instance.enqueue(
      ProjectUploadDraft(
        sessionKey: ProjectUploadRepository.instance.captureSession(),
        operationId: newProjectUploadId(),
        baseProject: Map<String, dynamic>.from(current.toJson()),
        project: {
          ...current.toJson(),
          'title': title.trim(),
          'client': client.trim(),
          'description': description.trim(),
        },
        assetPaths: newAssets.map((asset) => asset.path).toList(),
      ),
    );
  }

  Future<void> saveDesignSet({
    String? documentId,
    String? submissionId,
    required List<XFile> files,
    required String title,
    required String categoryId,
    String? subcategoryId,
    required String description,
    String descriptionHtml = '',
    required List<String> tags,
    List<String> categoryTags = const [],
    required List<String> features,
  }) async {
    final session = _captureSession();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to upload architect designs.');
    if (files.isEmpty || files.length > 12) {
      throw ArgumentError('Choose 1 to 12 pictures.');
    }
    final category = ArchitectDesignTaxonomy.categoryById(categoryId);
    if (category == null) {
      throw ArgumentError('Choose a valid design category.');
    }
    ArchitectDesignSubcategory? subcategory;
    for (final candidate in category.subcategories) {
      if (candidate.id == subcategoryId) {
        subcategory = candidate;
        break;
      }
    }
    if ((category.requiredSubcategory ||
            (subcategoryId?.isNotEmpty ?? false)) &&
        subcategory == null) {
      throw ArgumentError('Choose a valid design subcategory.');
    }

    final draft = FirebaseFirestore.instance
        .collection('product_drafts')
        .doc(documentId ?? submissionId);
    if (documentId == null && submissionId != null) {
      final committed = await draft.get(
        const GetOptions(source: Source.server),
      );
      _checkSession(session);
      if (committed.exists) {
        if (committed.data()?['uid'] != user.uid) {
          throw StateError('This submission belongs to another account.');
        }
        return;
      }
    }
    final original = documentId == null ? null : (await draft.get()).data();
    _checkSession(session);
    if (documentId != null &&
        (original == null ||
            original['uid'] != user.uid ||
            !['pending', 'draft', 'rejected'].contains(original['status']))) {
      throw StateError('Only your unpublished designs can be edited.');
    }
    final existingUrls =
        (original?['assetUrls'] as List? ?? [original?['assetUrl']])
            .whereType<String>()
            .toList();
    final existingPaths =
        (original?['assetPaths'] as List? ?? [original?['assetPath']])
            .whereType<String>()
            .toList();
    final existingNames =
        (original?['fileNames'] as List? ?? [original?['fileName']])
            .whereType<String>()
            .toList();
    final assetUrls = <String>[];
    final assetPaths = <String>[];
    final fileNames = <String>[];
    for (final file in files) {
      final existingIndex = existingUrls.indexOf(file.path);
      if (existingIndex >= 0) {
        assetUrls.add(file.path);
        assetPaths.add(
          existingIndex < existingPaths.length
              ? existingPaths[existingIndex]
              : '',
        );
        fileNames.add(
          existingIndex < existingNames.length
              ? existingNames[existingIndex]
              : 'design.jpg',
        );
        continue;
      }
      if (Uri.tryParse(file.path)?.scheme == 'https') {
        throw StateError('Unknown picture.');
      }
      final fileName = file.name.trim().isEmpty ? 'design.jpg' : file.name;
      final storagePath = submissionId == null
          ? 'architect_designs/${user.uid}/${DateTime.now().microsecondsSinceEpoch}_$fileName'
          : 'architect_designs/${user.uid}/$submissionId/${files.indexOf(file)}_$fileName';
      final storageRef = FirebaseStorage.instance.ref(storagePath);
      if (submissionId != null) {
        try {
          final uploadedUrl = await storageRef.getDownloadURL();
          _checkSession(session);
          assetUrls.add(uploadedUrl);
          assetPaths.add(storagePath);
          fileNames.add(fileName);
          continue;
        } on FirebaseException catch (error) {
          if (error.code != 'object-not-found') rethrow;
        }
      }
      final bytes = await file.readAsBytes();
      _checkSession(session);
      final extension = fileName.split('.').last.toLowerCase();
      final contentType = extension == 'png'
          ? 'image/png'
          : extension == 'webp'
          ? 'image/webp'
          : 'image/jpeg';
      final snapshot = await storageRef.putData(
        bytes,
        SettableMetadata(
          contentType: contentType,
          customMetadata: {
            'ownerUid': user.uid,
            'role': 'architect',
            'category': category.label,
            'categoryId': category.id,
            if (subcategory != null) 'subCategoryId': subcategory.id,
          },
        ),
      );
      assetUrls.add(await snapshot.ref.getDownloadURL());
      _checkSession(session);
      assetPaths.add(storagePath);
      fileNames.add(fileName);
    }

    final cleanTags = tags
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();
    final cleanFeatures = features
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();
    final payload = <String, dynamic>{
      'type': 'architect_design',
      'role': 'architect',
      'ownerRole': 'architect',
      'uid': user.uid,
      'createdBy': user.uid,
      'title': title.trim(),
      'fileName': fileNames.first,
      'fileNames': fileNames,
      'assetUrl': assetUrls.first,
      'assetUrls': assetUrls,
      'assetPath': assetPaths.first,
      'assetPaths': assetPaths,
      // Shared admin/gallery contract; keep cover and ordering in sync.
      'imageUrl': assetUrls.first,
      'imageUrls': assetUrls,
      'galleryImageUrls': assetUrls,
      'thumbnailUrl': assetUrls.first,
      'storagePath': assetPaths.first,
      'category': category.label,
      'categoryId': category.id,
      'categoryLabel': category.label,
      'subCategoryId': subcategory?.id ?? '',
      'subCategory': subcategory?.label ?? '',
      'subCategoryLabel': subcategory?.label ?? '',
      'tags': cleanTags,
      'categoryTags': categoryTags.toSet().toList(),
      'features': cleanFeatures,
      'description': description.trim(),
      'descriptionText': description.trim(),
      'descriptionHtml': descriptionHtml,
      'status': original?['status'] ?? 'pending',
      'source': 'architect_design_upload_workspace',
      if (documentId == null) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    _checkSession(session);
    if (documentId == null) {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final current = await transaction.get(draft);
        _checkSession(session);
        if (current.exists && current.data()?['uid'] != user.uid) {
          throw StateError('This submission belongs to another account.');
        }
        if (!current.exists) transaction.set(draft, payload);
      });
    } else {
      for (final key in [
        'type',
        'role',
        'ownerRole',
        'uid',
        'createdBy',
        'status',
        'source',
        'features',
      ]) {
        payload.remove(key);
      }
      await draft.update(payload);
      _checkSession(session);
      return;
    }
    _checkSession(session);
    designs.add(files.first.path);
    // The draft is committed. Workspace sync has its own pending/error UI and
    // must never cause the user to resubmit the successful design.
    unawaited(_persist().catchError((Object _) {}));
  }

  Future<void> updateDesignDescription(
    String documentId,
    String description, {
    String descriptionHtml = '',
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in again before saving.');
    if (description.trim().isEmpty) {
      throw ArgumentError('Description is required.');
    }
    // The document ID is the design identity; Storage paths are not IDs.
    await FirebaseFirestore.instance
        .collection('product_drafts')
        .doc(documentId)
        .update({
          'description': description.trim(),
          'descriptionText': description.trim(),
          'descriptionHtml': descriptionHtml,
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(const Duration(seconds: 20));
  }

  Future<void> deleteDesign(String documentId) async {
    final session = _captureSession();
    final reference = FirebaseFirestore.instance
        .collection('product_drafts')
        .doc(documentId);
    final snapshot = await reference.get().timeout(const Duration(seconds: 20));
    _checkSession(session);
    final data = snapshot.data();
    if (data == null || data['uid'] != session.$1) {
      throw StateError('The editable design could not be found.');
    }
    // Delete the record first: a rejected permission must never delete media
    // belonging to a published product.
    await reference.delete().timeout(const Duration(seconds: 20));
    final paths = <String>{
      if (data['assetPath'] is String) data['assetPath'] as String,
      ...(data['assetPaths'] as List? ?? const []).whereType<String>(),
    };
    for (final path in paths) {
      _checkSession(session);
      if (!path.startsWith('architect_designs/${session.$1}/')) continue;
      try {
        await FirebaseStorage.instance.ref(path).delete();
      } catch (_) {}
    }
  }

  Future<void> saveProfilePhoto(XFile file) async {
    final session = _captureSession();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final ref = FirebaseStorage.instance.ref(
      'architect_profile_images/${user.uid}/profile.jpg',
    );
    final upload = await ref.putData(
      await file.readAsBytes(),
      SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {'ownerUid': user.uid, 'role': 'architect'},
      ),
    );
    final url = await upload.ref.getDownloadURL();
    _checkSession(session);
    await FirebaseFirestore.instance.collection('users').doc(session.$1).set({
      'photoUrl': url,
      'profileImageUrl': url,
    }, SetOptions(merge: true));
    _checkSession(session);
    profilePhotoUrl = url;
    await _persist();
  }

  Future<void> setProfileComplete(bool value) async {
    profileComplete = value;
    await _persist();
  }

  Future<void> setProfessionalInfoAdded(bool value) async {
    professionalInfoAdded = value;
    await _persist();
  }

  Future<void> setServiceRatesAdded(bool value) async {
    serviceRatesAdded = value;
    await _persist();
  }

  Future<void> updateServiceRates({
    required String completeRate,
    required String drawingsRate,
  }) async {
    completePackageRate = completeRate.trim();
    this.drawingsRate = drawingsRate.trim();
    serviceRatesAdded =
        completePackageRate.isNotEmpty && this.drawingsRate.isNotEmpty;
    await _persist();
  }

  Future<void> addAdditionalService(ArchitectServiceItem service) async {
    additionalServices.add(service);
    await _persist();
  }

  Future<void> removeAdditionalService(ArchitectServiceItem service) async {
    additionalServices.remove(service);
    await _persist();
  }

  Future<void> updateAdditionalService(
    int index,
    ArchitectServiceItem service,
  ) async {
    if (index < 0 || index >= additionalServices.length) return;
    additionalServices[index] = service;
    await _persist();
  }

  Future<void> deleteAdditionalService(int index) async {
    if (index < 0 || index >= additionalServices.length) return;
    additionalServices.removeAt(index);
    await _persist();
  }

  Future<void> updateProfile({
    required String name,
    required String studio,
    required String role,
    required String location,
    required String bio,
    required String specialties,
    required String completeRate,
    required String drawingsRate,
  }) async {
    profileName = name.trim();
    studioName = studio.trim();
    profileRole = role.trim().isEmpty ? 'Designer' : role.trim();
    profileLocation = location.trim();
    profileBio = bio.trim();
    profileSpecialties = specialties.trim();
    completePackageRate = completeRate.trim();
    this.drawingsRate = drawingsRate.trim();
    professionalInfoAdded = true;
    await _persist();
  }

  Future<void> updateIdentity({
    required String name,
    required String location,
  }) async {
    profileName = name.trim();
    profileLocation = location.trim();
    profileRole = profileRole.trim().isEmpty ? 'Designer' : profileRole;
    await _persist();
  }

  Future<void> syncNow() async {
    isSyncing = true;
    notifyListeners();
    try {
      if (pendingChanges) {
        await _persist();
      } else {
        await load();
      }
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _persist() {
    final session = _captureSession();
    final revision = ++_revision;
    final workspace = _workspaceSnapshot();
    final operation = _saveTail.then(
      (_) => _persistSnapshot(session, revision, workspace),
    );
    _saveTail = operation.catchError((Object _) {});
    return operation;
  }

  Future<void> _persistSnapshot(
    (String, int) session,
    int revision,
    Map<String, Object?> workspace,
  ) async {
    _checkSession(session);
    final uid = session.$1;
    _activeUid = uid;
    final preferences = await SharedPreferences.getInstance();
    _checkSession(session);
    await _writeRecoveryCache(preferences, uid, workspace, pending: true);
    pendingChanges = true;
    await preferences.setBool(_key('pendingChanges', uid), true);
    await preferences.setInt(_key('remoteRevision', uid), _remoteRevision);
    const fields = {
      _portfolioKey: 'portfolio',
      _projectsKey: 'projects',
      _additionalServicesKey: 'additionalServices',
      _profileKey: 'profileComplete',
      _professionalInfoKey: 'professionalInfoAdded',
      _serviceRatesKey: 'serviceRatesAdded',
      _profileNameKey: 'profileName',
      _studioNameKey: 'studioName',
      _profileRoleKey: 'profileRole',
      _profileLocationKey: 'profileLocation',
      _profileBioKey: 'profileBio',
      _profileSpecialtiesKey: 'profileSpecialties',
      _completeRateKey: 'completePackageRate',
      _drawingsRateKey: 'drawingsRate',
      _profilePhotoUrlKey: 'profilePhotoUrl',
    };
    for (final entry in fields.entries) {
      final value = workspace[entry.value];
      if (value is bool) {
        await preferences.setBool(_key(entry.key, uid), value);
      } else {
        await preferences.setString(
          _key(entry.key, uid),
          value is String ? value : jsonEncode(value),
        );
      }
    }
    await preferences.setStringList(
      _key(_designsKey, uid),
      List<String>.from(workspace['designs'] as List),
    );
    _checkSession(session);
    try {
      notifyListeners();
      await _persistRemote(
        session,
        workspace,
      ).timeout(const Duration(seconds: 30));
      _checkSession(session);
      await preferences.setInt(_key('remoteRevision', uid), _remoteRevision);
      if (revision == _revision) {
        syncError = null;
        pendingChanges = false;
        await preferences.setBool(_key('pendingChanges', uid), false);
        await _writeRecoveryCache(preferences, uid, workspace, pending: false);
      }
    } catch (_) {
      _checkSession(session);
      syncError =
          'Changes remain on this device. Sync failed or another device edited the workspace; resolve before retrying.';
      notifyListeners();
      rethrow;
    }
    _checkSession(session);
    lastSyncedAt = DateTime.now();
    notifyListeners();
  }

  Future<void> _loadRemote() async {
    final revision = _revision;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    if (_activeUid != user.uid) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 20));
      final userData = snapshot.data() ?? const <String, dynamic>{};
      if (FirebaseAuth.instance.currentUser?.uid != user.uid ||
          _activeUid != user.uid ||
          revision != _revision ||
          pendingChanges) {
        return;
      }
      syncError = null;
      lastSyncedAt = DateTime.now();
      final rawWorkspace = userData['architectWorkspace'];
      final workspace = rawWorkspace is Map
          ? Map<String, dynamic>.from(rawWorkspace)
          : <String, dynamic>{};
      _remoteRevision = (workspace['revision'] as num?)?.toInt() ?? 0;
      _decodeListValue(
        workspace['portfolio'],
        portfolio,
        ArchitectPortfolioItem.fromJson,
      );
      if (workspace['projects'] is List) {
        _decodeListValue(
          workspace['projects'],
          projects,
          ArchitectProjectItem.fromJson,
        );
      }
      designs
        ..clear()
        ..addAll(
          (workspace['designs'] as List?)?.whereType<String>() ?? const [],
        );
      _decodeListValue(
        workspace['additionalServices'],
        additionalServices,
        ArchitectServiceItem.fromJson,
      );
      profileComplete =
          workspace['profileComplete'] as bool? ?? profileComplete;
      professionalInfoAdded =
          workspace['professionalInfoAdded'] as bool? ?? professionalInfoAdded;
      serviceRatesAdded =
          workspace['serviceRatesAdded'] as bool? ?? serviceRatesAdded;
      profileName =
          (userData['fullName'] ?? userData['name'])
                  ?.toString()
                  .trim()
                  .isNotEmpty ==
              true
          ? (userData['fullName'] ?? userData['name']).toString().trim()
          : workspace['profileName'] as String? ?? profileName;
      studioName = workspace['studioName'] as String? ?? studioName;
      profileRole = workspace['profileRole'] as String? ?? profileRole;
      profileLocation = userData['city']?.toString().trim().isNotEmpty == true
          ? userData['city'].toString().trim()
          : workspace['profileLocation'] as String? ?? profileLocation;
      profileBio = workspace['profileBio'] as String? ?? profileBio;
      profileSpecialties =
          workspace['profileSpecialties'] as String? ?? profileSpecialties;
      completePackageRate =
          workspace['completePackageRate'] as String? ?? completePackageRate;
      drawingsRate = workspace['drawingsRate'] as String? ?? drawingsRate;
      profilePhotoUrl =
          (userData['photoUrl'] ??
                  userData['profileImageUrl'] ??
                  workspace['profilePhotoUrl'])
              as String? ??
          '';
      final preferences = await SharedPreferences.getInstance();
      if (FirebaseAuth.instance.currentUser?.uid == user.uid &&
          _revision == revision &&
          !pendingChanges) {
        await _writeRecoveryCache(
          preferences,
          user.uid,
          _workspaceSnapshot(),
          pending: false,
        );
      }
    } catch (_) {
      // Keep local cached data available when Firebase is temporarily offline.
      syncError =
          'Unable to refresh projects. Check your connection and retry.';
    }
  }

  Map<String, Object?> _workspaceSnapshot() => <String, Object?>{
    'profileComplete': profileComplete,
    'professionalInfoAdded': professionalInfoAdded,
    'serviceRatesAdded': serviceRatesAdded,
    'profileName': profileName,
    'studioName': studioName,
    'profileRole': profileRole,
    'profileLocation': profileLocation,
    'profileBio': profileBio,
    'profileSpecialties': profileSpecialties,
    'completePackageRate': completePackageRate,
    'drawingsRate': drawingsRate,
    'profilePhotoUrl': profilePhotoUrl,
    'portfolio': portfolio.map((item) => item.toJson()).toList(),
    'projects': projects.map((item) => item.toJson()).toList(),
    'designs': List<String>.of(designs),
    'additionalServices': additionalServices
        .map((item) => item.toJson())
        .toList(),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  Future<void> _persistRemote(
    (String, int) session,
    Map<String, Object?> workspace,
  ) async {
    _checkSession(session);
    final expected = _remoteRevision;
    final reference = FirebaseFirestore.instance
        .collection('users')
        .doc(session.$1);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final current = await transaction.get(reference);
      _checkSession(session);
      final remote = current.data()?['architectWorkspace'];
      final actual = remote is Map
          ? (remote['revision'] as num?)?.toInt() ?? 0
          : 0;
      if (actual != expected) {
        throw const WorkspaceRevisionConflict();
      }
      transaction.set(reference, {
        'architectWorkspace': {...workspace, 'revision': expected + 1},
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    _checkSession(session);
    _remoteRevision = expected + 1;
  }

  Future<void> _writeRecoveryCache(
    SharedPreferences preferences,
    String uid,
    Map<String, Object?> workspace, {
    required bool pending,
  }) async {
    final data = Map<String, Object?>.from(workspace)..remove('updatedAt');
    final saved = await preferences.setString(
      _key('recoverySnapshot', uid),
      jsonEncode({
        'workspace': data,
        'remoteRevision': _remoteRevision,
        'pending': pending,
      }),
    );
    if (!saved) {
      throw StateError('Could not save recovery data on this device.');
    }
  }

  void _applyRecoveryWorkspace(Map<String, dynamic> workspace) {
    _decodeListValue(
      workspace['projects'],
      projects,
      ArchitectProjectItem.fromJson,
    );
    _decodeListValue(
      workspace['portfolio'],
      portfolio,
      ArchitectPortfolioItem.fromJson,
    );
    _decodeListValue(
      workspace['additionalServices'],
      additionalServices,
      ArchitectServiceItem.fromJson,
    );
    designs
      ..clear()
      ..addAll(
        (workspace['designs'] as List?)?.whereType<String>() ?? const [],
      );
    profileComplete = workspace['profileComplete'] == true;
    professionalInfoAdded = workspace['professionalInfoAdded'] == true;
    serviceRatesAdded = workspace['serviceRatesAdded'] == true;
    profileName = workspace['profileName'] as String? ?? '';
    studioName = workspace['studioName'] as String? ?? '';
    profileRole = workspace['profileRole'] as String? ?? 'Designer';
    profileLocation = workspace['profileLocation'] as String? ?? '';
    profileBio = workspace['profileBio'] as String? ?? '';
    profileSpecialties = workspace['profileSpecialties'] as String? ?? '';
    completePackageRate = workspace['completePackageRate'] as String? ?? '';
    drawingsRate = workspace['drawingsRate'] as String? ?? '';
    profilePhotoUrl = workspace['profilePhotoUrl'] as String? ?? '';
  }

  @override
  Future<WorkspaceConflictSummary> inspectConflict() async {
    await _saveTail;
    final session = _captureSession();
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(session.$1)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 20));
    _checkSession(session);
    final remote = snapshot.data()?['architectWorkspace'];
    return WorkspaceConflictSummary(
      localRevision: _revision,
      cloudRevision: remote is Map
          ? (remote['revision'] as num?)?.toInt() ?? 0
          : 0,
      deviceProjects: projects.length,
      cloudProjects: remote is Map && remote['projects'] is List
          ? (remote['projects'] as List).length
          : 0,
    );
  }

  @override
  Future<void> resolveConflict(
    WorkspaceConflictSummary summary,
    WorkspaceConflictChoice choice,
  ) async {
    await _saveTail;
    final session = _captureSession();
    if (_revision != summary.localRevision) {
      throw const WorkspaceRevisionConflict();
    }
    final local = _workspaceSnapshot();
    final preferences = await SharedPreferences.getInstance();
    _checkSession(session);
    final backup = Map<String, Object?>.from(local)..remove('updatedAt');
    if (!await preferences.setString(
      _key('conflictBackup', session.$1),
      jsonEncode(backup),
    )) {
      throw StateError('Could not preserve the device version.');
    }
    Map<String, dynamic>? chosenCloud;
    final reference = FirebaseFirestore.instance
        .collection('users')
        .doc(session.$1);
    await FirebaseFirestore.instance
        .runTransaction((transaction) async {
          final snapshot = await transaction.get(reference);
          _checkSession(session);
          final raw = snapshot.data()?['architectWorkspace'];
          final cloud = raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{};
          final actual = (cloud['revision'] as num?)?.toInt() ?? 0;
          if (actual != summary.cloudRevision ||
              _revision != summary.localRevision) {
            throw const WorkspaceRevisionConflict();
          }
          if (choice == WorkspaceConflictChoice.keepDevice) {
            transaction.set(reference, {
              'architectWorkspace': {...local, 'revision': actual + 1},
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          } else {
            chosenCloud = cloud;
          }
        })
        .timeout(const Duration(seconds: 30));
    _checkSession(session);
    if (_revision != summary.localRevision) {
      throw const WorkspaceRevisionConflict();
    }
    if (chosenCloud != null) _applyRecoveryWorkspace(chosenCloud!);
    _remoteRevision =
        summary.cloudRevision +
        (choice == WorkspaceConflictChoice.keepDevice ? 1 : 0);
    _revision++;
    await _writeRecoveryCache(
      preferences,
      session.$1,
      _workspaceSnapshot(),
      pending: false,
    );
    pendingChanges = false;
    syncError = null;
    lastSyncedAt = DateTime.now();
    notifyListeners();
  }

  Future<void> clearActiveSession() async {
    _resetActiveState();
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_activeUidKey);
    notifyListeners();
  }

  void _resetActiveState() {
    _sessionGeneration++;
    _remoteRevision = 0;
    pendingChanges = false;
    syncError = null;
    _revision++;
    _activeUid = null;
    portfolio.clear();
    projects.clear();
    designs.clear();
    additionalServices.clear();
    profileComplete = false;
    professionalInfoAdded = false;
    serviceRatesAdded = false;
    profileName = '';
    studioName = '';
    profileRole = 'Designer';
    profileLocation = '';
    profileBio = '';
    profileSpecialties = '';
    completePackageRate = '';
    drawingsRate = '';
    profilePhotoUrl = '';
    isSyncing = false;
    lastSyncedAt = null;
  }

  Future<void> _clearLegacyCache(SharedPreferences preferences) async {
    if (preferences.getBool(_migrationKey) == true) return;
    for (final key in <String>[
      _portfolioKey,
      _projectsKey,
      _designsKey,
      _profileKey,
      _professionalInfoKey,
      _serviceRatesKey,
      _profileNameKey,
      _studioNameKey,
      _profileRoleKey,
      _profileLocationKey,
      _profileBioKey,
      _profileSpecialtiesKey,
      _completeRateKey,
      _drawingsRateKey,
      _profilePhotoUrlKey,
      _additionalServicesKey,
    ]) {
      await preferences.remove(key);
    }
    await preferences.setBool(_migrationKey, true);
  }

  void _decodeListValue<T>(
    Object? raw,
    List<T> destination,
    T Function(Map<String, dynamic>) decode,
  ) {
    destination.clear();
    if (raw is! List) return;
    destination.addAll(
      raw.whereType<Map>().map(
        (item) => decode(Map<String, dynamic>.from(item)),
      ),
    );
  }

  void _decodeList<T>(
    String? raw,
    List<T> destination,
    T Function(Map<String, dynamic>) decode,
  ) {
    destination.clear();
    if (raw == null || raw.isEmpty) return;
    final value = jsonDecode(raw);
    if (value is List) {
      destination.addAll(
        value.whereType<Map>().map(
          (item) => decode(Map<String, dynamic>.from(item)),
        ),
      );
    }
  }
}
