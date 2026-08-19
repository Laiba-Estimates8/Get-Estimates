import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ArchitectPortfolioItem {
  const ArchitectPortfolioItem({
    required this.title,
    required this.detail,
    this.imagePath,
  });

  final String title;
  final String detail;
  final String? imagePath;

  Map<String, Object?> toJson() => {
    'title': title,
    'detail': detail,
    'imagePath': imagePath,
  };

  factory ArchitectPortfolioItem.fromJson(Map<String, dynamic> json) =>
      ArchitectPortfolioItem(
        title: json['title'] as String? ?? 'Untitled project',
        detail: json['detail'] as String? ?? '',
        imagePath: json['imagePath'] as String?,
      );
}

class ArchitectProjectItem {
  const ArchitectProjectItem({
    required this.title,
    required this.client,
    required this.status,
  });

  final String title;
  final String client;
  final String status;

  Map<String, Object?> toJson() => {
    'title': title,
    'client': client,
    'status': status,
  };

  factory ArchitectProjectItem.fromJson(Map<String, dynamic> json) =>
      ArchitectProjectItem(
        title: json['title'] as String? ?? 'Untitled project',
        client: json['client'] as String? ?? '',
        status: json['status'] as String? ?? 'Planning',
      );
}

class ArchitectWorkspaceStore extends ChangeNotifier {
  ArchitectWorkspaceStore._();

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

  final List<ArchitectPortfolioItem> portfolio = [];
  final List<ArchitectProjectItem> projects = [];
  final List<String> designs = [];
  bool profileComplete = false;
  bool professionalInfoAdded = false;
  bool serviceRatesAdded = false;
  String profileName = 'Your Name';
  String studioName = 'Your Firm';
  String profileRole = 'Architect & Interior Designer';
  String profileLocation = 'Add your location';
  String profileBio =
      'Create a thoughtful profile to introduce your work to homeowners.';
  String profileSpecialties = 'Modern homes, Interior design, 3D visualization';
  String completePackageRate = 'Rs. 100';
  String drawingsRate = 'Rs. 45';
  bool isSyncing = false;
  DateTime? lastSyncedAt;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    _decodeList(
      preferences.getString(_portfolioKey),
      portfolio,
      ArchitectPortfolioItem.fromJson,
    );
    _decodeList(
      preferences.getString(_projectsKey),
      projects,
      ArchitectProjectItem.fromJson,
    );
    designs
      ..clear()
      ..addAll(preferences.getStringList(_designsKey) ?? const []);
    profileComplete = preferences.getBool(_profileKey) ?? false;
    professionalInfoAdded = preferences.getBool(_professionalInfoKey) ?? false;
    serviceRatesAdded = preferences.getBool(_serviceRatesKey) ?? false;
    profileName = preferences.getString(_profileNameKey) ?? profileName;
    studioName = preferences.getString(_studioNameKey) ?? studioName;
    profileRole = preferences.getString(_profileRoleKey) ?? profileRole;
    profileLocation =
        preferences.getString(_profileLocationKey) ?? profileLocation;
    profileBio = preferences.getString(_profileBioKey) ?? profileBio;
    profileSpecialties =
        preferences.getString(_profileSpecialtiesKey) ?? profileSpecialties;
    completePackageRate =
        preferences.getString(_completeRateKey) ?? completePackageRate;
    drawingsRate = preferences.getString(_drawingsRateKey) ?? drawingsRate;
    await _loadRemote();
    lastSyncedAt = DateTime.now();
    notifyListeners();
  }

  Future<void> savePortfolio(ArchitectPortfolioItem item) async {
    portfolio.add(item);
    await _persist();
  }

  Future<void> saveProject(ArchitectProjectItem item) async {
    projects.add(item);
    await _persist();
  }

  Future<void> saveDesign(XFile file) async {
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
    await _persistDesignDraft(pathOrName, assetUrl: assetUrl);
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
    profileName = name.trim().isEmpty ? 'Your Name' : name.trim();
    studioName = studio.trim().isEmpty ? 'Your Firm' : studio.trim();
    profileRole = role.trim().isEmpty
        ? 'Architect & Interior Designer'
        : role.trim();
    profileLocation = location.trim().isEmpty
        ? 'Add your location'
        : location.trim();
    profileBio = bio.trim().isEmpty
        ? 'Create a thoughtful profile to introduce your work to homeowners.'
        : bio.trim();
    profileSpecialties = specialties.trim().isEmpty
        ? 'Modern homes, Interior design, 3D visualization'
        : specialties.trim();
    completePackageRate = completeRate.trim().isEmpty
        ? 'Rs. 100'
        : completeRate.trim();
    this.drawingsRate = drawingsRate.trim().isEmpty
        ? 'Rs. 45'
        : drawingsRate.trim();
    professionalInfoAdded = true;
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
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _portfolioKey,
      jsonEncode(portfolio.map((item) => item.toJson()).toList()),
    );
    await preferences.setString(
      _projectsKey,
      jsonEncode(projects.map((item) => item.toJson()).toList()),
    );
    await preferences.setStringList(_designsKey, designs);
    await preferences.setBool(_profileKey, profileComplete);
    await preferences.setBool(_professionalInfoKey, professionalInfoAdded);
    await preferences.setBool(_serviceRatesKey, serviceRatesAdded);
    await preferences.setString(_profileNameKey, profileName);
    await preferences.setString(_studioNameKey, studioName);
    await preferences.setString(_profileRoleKey, profileRole);
    await preferences.setString(_profileLocationKey, profileLocation);
    await preferences.setString(_profileBioKey, profileBio);
    await preferences.setString(_profileSpecialtiesKey, profileSpecialties);
    await preferences.setString(_completeRateKey, completePackageRate);
    await preferences.setString(_drawingsRateKey, drawingsRate);
    await _persistRemote();
    lastSyncedAt = DateTime.now();
    notifyListeners();
  }

  Future<void> _loadRemote() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final rawWorkspace = snapshot.data()?['architectWorkspace'];
      if (rawWorkspace is! Map) return;
      final workspace = Map<String, dynamic>.from(rawWorkspace);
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
      profileComplete =
          workspace['profileComplete'] as bool? ?? profileComplete;
      professionalInfoAdded =
          workspace['professionalInfoAdded'] as bool? ?? professionalInfoAdded;
      serviceRatesAdded =
          workspace['serviceRatesAdded'] as bool? ?? serviceRatesAdded;
      profileName = workspace['profileName'] as String? ?? profileName;
      studioName = workspace['studioName'] as String? ?? studioName;
      profileRole = workspace['profileRole'] as String? ?? profileRole;
      profileLocation =
          workspace['profileLocation'] as String? ?? profileLocation;
      profileBio = workspace['profileBio'] as String? ?? profileBio;
      profileSpecialties =
          workspace['profileSpecialties'] as String? ?? profileSpecialties;
      completePackageRate =
          workspace['completePackageRate'] as String? ?? completePackageRate;
      drawingsRate = workspace['drawingsRate'] as String? ?? drawingsRate;
    } catch (_) {
      // Keep local cached data available when Firebase is temporarily offline.
    }
  }

  Future<void> _persistRemote() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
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
        'portfolio': portfolio.map((item) => item.toJson()).toList(),
        'projects': projects.map((item) => item.toJson()).toList(),
        'designs': designs,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'role': 'architect',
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
            'portfolio': portfolio.map((item) => item.toJson()).toList(),
            'projects': projects.map((item) => item.toJson()).toList(),
            'designs': designs,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      // Local state remains the offline fallback and can be synced later.
    }
  }

  Future<void> _persistDesignDraft(
    String pathOrName, {
    String? assetUrl,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || pathOrName.trim().isEmpty) return;

    try {
      final draft = FirebaseFirestore.instance.collection('drafts').doc();
      final fileName = pathOrName.split(RegExp(r'[\\/]')).last;
      final data = <String, Object?>{
        'type': 'architect_design',
        'role': 'architect',
        'ownerRole': 'architect',
        'uid': user.uid,
        'createdBy': user.uid,
        'assetPath': pathOrName,
        'fileName': fileName,
        'status': 'draft',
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
