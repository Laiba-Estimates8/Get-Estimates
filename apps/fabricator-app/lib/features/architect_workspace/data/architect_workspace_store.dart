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
    this.assetUrls = const [],
  });

  final String title;
  final String client;
  final String status;
  final String description;
  final List<String> assetUrls;

  Map<String, Object?> toJson() => {
    'title': title,
    'client': client,
    'status': status,
    'description': description,
    'assetUrls': assetUrls,
  };

  factory ArchitectProjectItem.fromJson(Map<String, dynamic> json) =>
      ArchitectProjectItem(
        title: json['title'] as String? ?? 'Untitled project',
        client: json['client'] as String? ?? '',
        status: json['status'] as String? ?? 'Planning',
        description: json['description'] as String? ?? '',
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

class ArchitectWorkspaceStore extends ChangeNotifier {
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
  DateTime? lastSyncedAt;
  String? _activeUid;

  String _key(String base, String uid) => '$_cachePrefix.$uid.$base';

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    await _clearLegacyCache(preferences);
    final uid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) {
      _resetActiveState();
      await preferences.remove(_activeUidKey);
      notifyListeners();
      return;
    }
    if (_activeUid != uid) _resetActiveState();
    _activeUid = uid;
    await preferences.setString(_activeUidKey, uid);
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
    await _loadRemote();
    lastSyncedAt = DateTime.now();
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
    await savePortfolio(
      ArchitectPortfolioItem(
        title: title.trim().isEmpty ? safeName : title.trim(),
        detail: detail.trim(),
        documentUrl: await upload.ref.getDownloadURL(),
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
    projects.add(item);
    await _persist();
  }

  Future<void> updateProject(int index, ArchitectProjectItem item) async {
    if (index < 0 || index >= projects.length) return;
    projects[index] = item;
    await _persist();
  }

  Future<void> deleteProject(int index) async {
    if (index < 0 || index >= projects.length) return;
    projects.removeAt(index);
    await _persist();
  }

  Future<void> saveProjectWithAssets({
    required String title,
    required String client,
    required String description,
    required List<XFile> assets,
  }) async {
    final assetUrls = await uploadProjectAssets(assets);
    await saveProject(
      ArchitectProjectItem(
        title: title.trim(),
        client: client.trim(),
        description: description.trim(),
        assetUrls: assetUrls,
        status: 'Planning',
      ),
    );
  }

  Future<void> updateProjectWithAssets({
    required int index,
    required String title,
    required String client,
    required String description,
    required List<XFile> newAssets,
  }) async {
    if (index < 0 || index >= projects.length) return;
    final current = projects[index];
    final uploadedUrls = await uploadProjectAssets(newAssets);
    await updateProject(
      index,
      ArchitectProjectItem(
        title: title.trim(),
        client: client.trim(),
        description: description.trim(),
        assetUrls: [...current.assetUrls, ...uploadedUrls],
        status: current.status,
      ),
    );
  }

  Future<List<String>> uploadProjectAssets(List<XFile> assets) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Please sign in before saving project assets.');
    }
    final assetUrls = <String>[];
    for (final asset in assets) {
      final fileName = asset.name.trim().isEmpty
          ? 'project-asset.jpg'
          : asset.name.trim();
      final ref = FirebaseStorage.instance.ref(
        'architect_projects/${user.uid}/${DateTime.now().microsecondsSinceEpoch}_$fileName',
      );
      final bytes = await asset.readAsBytes();
      if (bytes.isEmpty) continue;
      final upload = await ref.putData(
        bytes,
        SettableMetadata(
          contentType: _imageContentType(fileName),
          customMetadata: {'ownerUid': user.uid, 'role': 'architect'},
        ),
      );
      assetUrls.add(await upload.ref.getDownloadURL());
    }
    return assetUrls;
  }

  String _imageContentType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> saveDesign(XFile file, {required String description}) async {
    final pathOrName = file.path;
    String? assetUrl;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final fileName = pathOrName.split(RegExp(r'[\\/]')).last;
        final storageRef = FirebaseStorage.instance.ref(
          'architect_designs/${user.uid}/${DateTime.now().microsecondsSinceEpoch}_$fileName',
        );
        final snapshot = await storageRef.putData(
          await file.readAsBytes(),
          SettableMetadata(
            contentType: 'image/jpeg',
            customMetadata: <String, String>{
              'ownerUid': user.uid,
              'role': 'architect',
            },
          ),
        );
        assetUrl = await snapshot.ref.getDownloadURL();
      } catch (_) {
        // The draft still records the local path for offline recovery. A later
        // sync can upload the asset again when Firebase Storage is reachable.
      }
    }
    designs.add(pathOrName);
    await _persist();
    await _persistDesignDraft(
      pathOrName,
      description: description,
      assetUrl: assetUrl,
    );
  }

  Future<void> saveDesignSet({
    required List<XFile> files,
    required String title,
    required String categoryId,
    String? subcategoryId,
    required String description,
    required List<String> tags,
    required List<String> features,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to upload architect designs.');
    if (files.isEmpty) throw ArgumentError('Select at least one image.');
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
    if (category.hasSubcategories && subcategory == null) {
      throw ArgumentError('Choose a valid design subcategory.');
    }

    final assetUrls = <String>[];
    final assetPaths = <String>[];
    final fileNames = <String>[];
    for (final file in files) {
      final fileName = file.name.trim().isEmpty ? 'design.jpg' : file.name;
      final storagePath =
          'architect_designs/${user.uid}/${DateTime.now().microsecondsSinceEpoch}_$fileName';
      final storageRef = FirebaseStorage.instance.ref(storagePath);
      final bytes = await file.readAsBytes();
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
    final draft = FirebaseFirestore.instance.collection('product_drafts').doc();
    await draft.set({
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
      'category': category.label,
      'categoryId': category.id,
      'categoryLabel': category.label,
      'subCategoryId': subcategory?.id ?? '',
      'subCategory': subcategory?.label ?? '',
      'subCategoryLabel': subcategory?.label ?? '',
      'tags': cleanTags,
      'features': cleanFeatures,
      'description': description.trim(),
      'descriptionText': description.trim(),
      'status': 'pending',
      'source': 'architect_design_upload_workspace',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    designs.add(files.first.path);
    await _persist();
  }

  Future<void> updateDesignDescription(
    String pathOrName,
    String description,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || description.trim().isEmpty) return;
    final matches = await FirebaseFirestore.instance
        .collection('product_drafts')
        .where('uid', isEqualTo: user.uid)
        .get();
    for (final doc in matches.docs) {
      if (doc.data()['role'] != 'architect' ||
          doc.data()['assetPath'] != pathOrName) {
        continue;
      }
      await doc.reference.update({
        'description': description.trim(),
        'descriptionText': description.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> deleteDesign(String pathOrName) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final matches = await FirebaseFirestore.instance
          .collection('product_drafts')
          .where('uid', isEqualTo: user.uid)
          .get();
      for (final doc in matches.docs) {
        if (doc.data()['role'] != 'architect' ||
            doc.data()['assetPath'] != pathOrName) {
          continue;
        }
        final assetUrl = doc.data()['assetUrl'];
        if (assetUrl is String && assetUrl.isNotEmpty) {
          try {
            await FirebaseStorage.instance.refFromURL(assetUrl).delete();
          } catch (_) {}
        }
        await doc.reference.delete();
      }
    }
    designs.remove(pathOrName);
    await _persist();
  }

  Future<void> saveProfilePhoto(XFile file) async {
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
    profilePhotoUrl = await upload.ref.getDownloadURL();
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
    await _persist();
    isSyncing = false;
    lastSyncedAt = DateTime.now();
    notifyListeners();
  }

  Future<void> _persist() async {
    final uid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty || (_activeUid != null && _activeUid != uid)) return;
    _activeUid = uid;
    final preferences = await SharedPreferences.getInstance();
    await _clearLegacyCache(preferences);
    await preferences.setString(_activeUidKey, uid);
    await preferences.setString(
      _key(_portfolioKey, uid),
      jsonEncode(portfolio.map((item) => item.toJson()).toList()),
    );
    await preferences.setString(
      _key(_projectsKey, uid),
      jsonEncode(projects.map((item) => item.toJson()).toList()),
    );
    await preferences.setStringList(_key(_designsKey, uid), designs);
    await preferences.setString(
      _key(_additionalServicesKey, uid),
      jsonEncode(additionalServices.map((item) => item.toJson()).toList()),
    );
    await preferences.setBool(_key(_profileKey, uid), profileComplete);
    await preferences.setBool(
      _key(_professionalInfoKey, uid),
      professionalInfoAdded,
    );
    await preferences.setBool(_key(_serviceRatesKey, uid), serviceRatesAdded);
    await preferences.setString(_key(_profileNameKey, uid), profileName);
    await preferences.setString(_key(_studioNameKey, uid), studioName);
    await preferences.setString(_key(_profileRoleKey, uid), profileRole);
    await preferences.setString(
      _key(_profileLocationKey, uid),
      profileLocation,
    );
    await preferences.setString(_key(_profileBioKey, uid), profileBio);
    await preferences.setString(
      _key(_profileSpecialtiesKey, uid),
      profileSpecialties,
    );
    await preferences.setString(
      _key(_completeRateKey, uid),
      completePackageRate,
    );
    await preferences.setString(_key(_drawingsRateKey, uid), drawingsRate);
    await preferences.setString(
      _key(_profilePhotoUrlKey, uid),
      profilePhotoUrl,
    );
    await _persistRemote();
    lastSyncedAt = DateTime.now();
    notifyListeners();
  }

  Future<void> _loadRemote() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    if (_activeUid != user.uid) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final userData = snapshot.data() ?? const <String, dynamic>{};
      final rawWorkspace = userData['architectWorkspace'];
      final workspace = rawWorkspace is Map
          ? Map<String, dynamic>.from(rawWorkspace)
          : <String, dynamic>{};
      _decodeListValue(
        workspace['portfolio'],
        portfolio,
        ArchitectPortfolioItem.fromJson,
      );
      _decodeListValue(
        workspace['projects'],
        projects,
        ArchitectProjectItem.fromJson,
      );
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
          workspace['profilePhotoUrl'] as String? ?? profilePhotoUrl;
    } catch (_) {
      // Keep local cached data available when Firebase is temporarily offline.
    }
  }

  Future<void> _persistRemote() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    if (_activeUid != user.uid) return;
    try {
      final workspace = <String, Object?>{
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
        'designs': designs,
        'additionalServices': additionalServices
            .map((item) => item.toJson())
            .toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'roles': FieldValue.arrayUnion(const ['architect']),
        'architectWorkspace': workspace,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await FirebaseFirestore.instance
          .collection('architect_public_profiles')
          .doc(user.uid)
          .set({
            'uid': user.uid,
            'role': 'architect',
            'profileComplete': profileComplete,
            'profileName': profileName,
            'profileRole': profileRole,
            'profileLocation': profileLocation,
            'profileBio': profileBio,
            'profileSpecialties': profileSpecialties,
            'completePackageRate': completePackageRate,
            'drawingsRate': drawingsRate,
            'profilePhotoUrl': profilePhotoUrl,
            'portfolio': portfolio.map((item) => item.toJson()).toList(),
            'projects': projects.map((item) => item.toJson()).toList(),
            'designs': designs,
            'additionalServices': additionalServices
                .map((item) => item.toJson())
                .toList(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      // Local state remains the offline fallback and can be synced later.
    }
  }

  Future<void> clearActiveSession() async {
    _resetActiveState();
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_activeUidKey);
    notifyListeners();
  }

  void _resetActiveState() {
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

  Future<void> _persistDesignDraft(
    String pathOrName, {
    required String description,
    String? assetUrl,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || pathOrName.trim().isEmpty) return;

    try {
      final draft = FirebaseFirestore.instance
          .collection('product_drafts')
          .doc();
      final fileName = pathOrName.split(RegExp(r'[\\/]')).last;
      final data = <String, Object?>{
        'type': 'architect_design',
        'role': 'architect',
        'ownerRole': 'architect',
        'uid': user.uid,
        'createdBy': user.uid,
        'assetPath': pathOrName,
        'fileName': fileName,
        'title': fileName,
        'description': description.trim(),
        'descriptionText': description.trim(),
        'status': 'pending',
        'source': 'architect_profile_design_upload',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (assetUrl case final url?) data['assetUrl'] = url;
      await draft.set(data);
    } catch (_) {
      // The workspace remains available locally; the next explicit sync can
      // still persist the profile state when Firebase is temporarily offline.
    }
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
