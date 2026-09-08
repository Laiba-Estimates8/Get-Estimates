import 'dart:async';
import 'package:app/shared/models/designer_profession_label.dart';

import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeownerSavedEstimateRecord {
  const HomeownerSavedEstimateRecord({
    required this.firestoreDocId,
    required this.data,
    required this.updatedAtMillis,
  });

  final String firestoreDocId;
  final Map<String, dynamic> data;
  final int? updatedAtMillis;
}

class HomeownerDashboardHeaderProfile {
  const HomeownerDashboardHeaderProfile({
    required this.displayName,
    required this.photoUrl,
  });

  final String displayName;
  final String photoUrl;
}

class HomeownerVerifiedFabricatorRecord {
  const HomeownerVerifiedFabricatorRecord({
    required this.vendorId,
    required this.name,
    required this.companyName,
    required this.avatarUrl,
    required this.hasActiveStory,
    required this.workCategoryCode,
    required this.workCategoryLabel,
  });

  final String vendorId;
  final String name;
  final String companyName;
  final String avatarUrl;
  final bool hasActiveStory;
  final String workCategoryCode;
  final String workCategoryLabel;
}

class HomeownerVerifiedArchitectRecord {
  const HomeownerVerifiedArchitectRecord({
    required this.architectUid,
    required this.name,
    required this.role,
    required this.bio,
    required this.avatarUrl,
  });

  final String architectUid;
  final String name;
  final String role;
  final String bio;
  final String avatarUrl;
}

class HomeownerDashboardSupport {
  HomeownerDashboardSupport({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<HomeownerDashboardHeaderProfile?> watchUserHeaderProfile(String _) {
    final userId = _authenticatedUid();
    return _firestore.collection('users').doc(userId).snapshots().map((snap) {
      final userData = snap.data();
      final authUser = HomeownerAuthSessionUseCase.instance.authenticatedUser;
      final docName =
          (userData?['fullName'] ?? userData?['name'] ?? userData?['firstName'])
              ?.toString()
              .trim() ??
          '';
      final docPhoto =
          (userData?['photoUrl'] ??
                  userData?['profileImageUrl'] ??
                  userData?['photoURL'] ??
                  userData?['profileImage'] ??
                  userData?['avatarUrl'])
              ?.toString()
              .trim() ??
          '';

      final displayName = docName.isNotEmpty
          ? docName
          : (authUser?.displayName?.trim().isNotEmpty == true
                ? authUser!.displayName!.trim()
                : '');
      final photoUrl = docPhoto.isNotEmpty
          ? docPhoto
          : (authUser?.photoURL?.trim().isNotEmpty == true
                ? authUser!.photoURL!.trim()
                : '');

      return HomeownerDashboardHeaderProfile(
        displayName: displayName.isEmpty ? 'User' : displayName,
        photoUrl: photoUrl,
      );
    });
  }

  Stream<bool> watchHasUnreadNotifications(String _) {
    final userId = _authenticatedUid();
    return _firestore
        .collection('notifications')
        .where('targetUserId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
          final docs = snap.docs.toList(growable: false)
            ..sort(
              (a, b) => _notificationDate(b).compareTo(_notificationDate(a)),
            );
          final seenEstimateEvents = <String>{};
          final unreadCount = docs.where((doc) {
            final data = doc.data();
            final eventKey = _estimateNotificationKey(data);
            if (eventKey != null && !seenEstimateEvents.add(eventKey)) {
              return false;
            }
            return data['isRead'] != true;
          }).length;
          return unreadCount > 0;
        });
  }

  DateTime _notificationDate(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final value = document.data()['createdAt'];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  String? _estimateNotificationKey(Map<String, dynamic> data) {
    final action = (data['action'] ?? '').toString().trim().toLowerCase();
    final title = (data['title'] ?? '').toString().trim().toLowerCase();
    final isEstimateSaved =
        action == 'estimate_saved' || title == 'estimate saved';
    if (!isEstimateSaved) return null;

    final savedEstimateId = (data['savedEstimateDocId'] ?? '')
        .toString()
        .trim();
    if (savedEstimateId.isNotEmpty) return savedEstimateId;
    final designId = (data['designId'] ?? '').toString().trim();
    return designId.isEmpty ? null : designId;
  }

  Stream<List<HomeownerVerifiedFabricatorRecord>> watchVerifiedFabricators({
    int? maximumResults = 12,
  }) {
    late StreamSubscription<QuerySnapshot<Map<String, dynamic>>> fabricatorsSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? storiesSub;
    StreamSubscription<User?>? authSub;

    return Stream<List<HomeownerVerifiedFabricatorRecord>>.multi((controller) {
      var fabricatorDocs =
          const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      var activeStoryOwnerIds = const <String>{};
      var fabricatorsReady = false;

      void emit() {
        if (!fabricatorsReady || controller.isClosed) return;
        final mappedRecords = fabricatorDocs
            .map((doc) => _mapVerifiedFabricator(doc, activeStoryOwnerIds))
            .whereType<HomeownerVerifiedFabricatorRecord>();
        final records =
            (maximumResults == null
                    ? mappedRecords
                    : mappedRecords.take(maximumResults))
                .toList(growable: false);
        controller.add(records);
      }

      fabricatorsSub = _firestore
          .collection('fabricators')
          .where('publicProfileEnabled', isEqualTo: true)
          .limit(maximumResults == null ? 100 : 30)
          .snapshots()
          .listen(
            (snapshot) {
              fabricatorsReady = true;
              fabricatorDocs = snapshot.docs;
              emit();
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!controller.isClosed) {
                controller.addError(error, stackTrace);
              }
            },
          );

      Future<void> stopStories() async {
        final subscription = storiesSub;
        storiesSub = null;
        await subscription?.cancel();
      }

      void startStories() {
        if (storiesSub != null || controller.isClosed) return;
        storiesSub = _firestore
            .collection('stories')
            .where('ownerType', isEqualTo: 'fabricator')
            .limit(100)
            .snapshots()
            .listen(
              (snapshot) {
                final now = DateTime.now();
                activeStoryOwnerIds = snapshot.docs
                    .where((doc) {
                      final expiresAt = _dateTimeFromAny(
                        doc.data()['expiresAt'],
                      );
                      if (expiresAt == null) return true;
                      return expiresAt.isAfter(now);
                    })
                    .map(
                      (doc) => (doc.data()['ownerId'] ?? '').toString().trim(),
                    )
                    .where((ownerId) => ownerId.isNotEmpty)
                    .toSet();
                emit();
              },
              onError: (_) {
                activeStoryOwnerIds = const <String>{};
                emit();
              },
            );
      }

      // Story reads are authenticated by the shared Firestore rules. Guests
      // can still browse the public fabricator directory, but starting this
      // listener for a guest only produces repeated PERMISSION_DENIED logs.
      // Follow auth transitions so a guest-to-signed-in flow starts the
      // protected listener only after Firebase has established credentials.
      authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user == null) {
          unawaited(
            stopStories().then((_) {
              activeStoryOwnerIds = const <String>{};
              emit();
            }),
          );
          return;
        }
        startStories();
      });

      controller.onCancel = () async {
        await fabricatorsSub.cancel();
        await authSub?.cancel();
        await storiesSub?.cancel();
      };
    });
  }

  Stream<List<HomeownerVerifiedArchitectRecord>> watchVerifiedArchitects({
    int? maximumResults = 12,
  }) {
    return _firestore
        .collection('architect_public_profiles')
        .where('verificationStatus', isEqualTo: 'approved')
        .where('accountStatus', isEqualTo: 'approved')
        .where('profileComplete', isEqualTo: true)
        .limit(maximumResults ?? 100)
        .snapshots()
        .map((snapshot) {
          final records = snapshot.docs
              .map(_mapVerifiedArchitect)
              .whereType<HomeownerVerifiedArchitectRecord>();
          return (maximumResults == null
                  ? records
                  : records.take(maximumResults))
              .toList(growable: false);
        });
  }

  HomeownerVerifiedArchitectRecord? _mapVerifiedArchitect(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final map = doc.data();
    if ([
      'suspended',
      'disabled',
      'rejected',
      'pending_deletion',
    ].contains(map['accountStatus'])) {
      return null;
    }
    final name = _firstNonEmpty([
      map['profileName'],
      map['fullName'],
      map['name'],
    ], fallback: 'Designer');
    return HomeownerVerifiedArchitectRecord(
      architectUid: (map['uid'] ?? doc.id).toString().trim(),
      name: name,
      role: designerProfessionLabel(map['profileRole']),
      bio: _firstNonEmpty([
        map['profileBio'],
      ], fallback: 'Design thoughtful spaces for your next project.'),
      avatarUrl: _firstNonEmpty([
        map['profilePhotoUrl'],
        map['avatarUrl'],
        map['photoUrl'],
        map['profileImageUrl'],
        map['photoURL'],
      ]),
    );
  }

  Stream<List<HomeownerSavedEstimateRecord>> watchSavedEstimates(
    String userId,
  ) {
    return HomeownerEstimateFeatureAccess.watchSavedEstimatesForUser(
      userId,
    ).map(_mapLocalSavedEstimates);
  }

  Future<List<HomeownerSavedEstimateRecord>> fetchSavedEstimates(
    String userId,
  ) async {
    await HomeownerEstimateFeatureAccess.refreshSavedEstimatesForUser(userId);
    final rows =
        await HomeownerEstimateFeatureAccess.watchSavedEstimatesForUser(
          userId,
        ).first;
    return _mapLocalSavedEstimates(rows);
  }

  String? get authenticatedUserId =>
      HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;

  String _authenticatedUid() {
    final uid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) throw StateError('Sign in to access homeowner data.');
    return uid;
  }

  HomeownerVerifiedFabricatorRecord? _mapVerifiedFabricator(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    Set<String> activeStoryOwnerIds,
  ) {
    final map = doc.data();
    if (!isVerifiedFabricatorProfile(map)) return null;
    final name = _firstNonEmpty([
      map['fullName'],
      map['name'],
      map['displayName'],
      map['ownerName'],
      map['companyPersonName'],
      map['contactPersonName'],
      map['businessName'],
      map['companyName'],
    ], fallback: 'Fabricator');
    return HomeownerVerifiedFabricatorRecord(
      vendorId: doc.id,
      name: name,
      companyName: _firstNonEmpty([
        map['businessName'],
        map['companyName'],
        map['vendorCompany'],
      ]),
      avatarUrl: _firstNonEmpty([
        map['photoUrl'],
        map['photoURL'],
        map['profileImageUrl'],
        map['profileImage'],
        map['avatarUrl'],
      ]),
      hasActiveStory:
          activeStoryOwnerIds.contains(doc.id) ||
          _boolFromAny(map['hasActiveStory']) ||
          _boolFromAny(map['activeStory']),
      workCategoryCode: _firstNonEmpty([
        map['workCategoryCode'],
        map['workCategory'],
        map['tradeType'],
      ]).toUpperCase(),
      workCategoryLabel: _resolvedWorkCategoryLabel(map),
    );
  }

  static String _resolvedWorkCategoryLabel(Map<String, dynamic> map) {
    final explicit = _firstNonEmpty([
      map['workCategoryLabel'],
      map['workCategoryName'],
      map['tradeLabel'],
    ]);
    if (explicit.isNotEmpty) return explicit;
    final code = _firstNonEmpty([
      map['workCategoryCode'],
      map['workCategory'],
      map['tradeType'],
    ]).toUpperCase();
    return switch (code) {
      'FWC-1' || 'ALUMINUM_UPVC' => 'Aluminum, uPVC & Glass',
      'FWC-2' || 'IRON_STEEL' => 'Steel & Iron',
      'FWC-3' || 'WOOD' => 'Wood',
      'FWC-4' || 'CEILINGS' => 'Ceilings',
      _ => '',
    };
  }

  static bool isVerifiedFabricatorProfile(Map<String, dynamic> map) {
    if (map.containsKey('publicProfileEnabled')) {
      return _boolFromAny(map['publicProfileEnabled']);
    }
    final status = _firstNonEmpty([
      map['kycStatus'],
      map['verificationStatus'],
      map['status'],
    ]).toLowerCase();
    return _boolFromAny(map['verifiedFabricator']) ||
        _boolFromAny(map['isVerified']) ||
        _boolFromAny(map['verified']) ||
        status == 'verified' ||
        status == 'approved';
  }

  List<HomeownerSavedEstimateRecord> _mapLocalSavedEstimates(
    List<SavedEstimate> estimates,
  ) {
    return estimates
        .where((estimate) => !estimate.isBuildBoardOnly)
        .map(
          (estimate) => HomeownerSavedEstimateRecord(
            firestoreDocId:
                estimate.remoteId ??
                '${authenticatedUserId}_${estimate.designId}',
            data: Map<String, dynamic>.from(estimate.detailPayload),
            updatedAtMillis: estimate.updatedAt.millisecondsSinceEpoch,
          ),
        )
        .toList(growable: false);
  }

  static bool _boolFromAny(Object? value) {
    if (value is bool) return value;
    final text = value?.toString().trim().toLowerCase() ?? '';
    return text == 'true' || text == 'yes' || text == 'verified';
  }

  static String _firstNonEmpty(List<Object?> values, {String fallback = ''}) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return fallback;
  }

  static DateTime? _dateTimeFromAny(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.tryParse(value?.toString() ?? '');
  }
}
