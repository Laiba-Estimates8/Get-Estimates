import 'package:app/core/fabricator/fabricator_category_map.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

/// Firebase-backed storage for the centralized home owner category map.
class FabricatorCategoryBackendService {
  FabricatorCategoryBackendService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const _collection = 'app_config';
  static const _document = 'fabricator_categories';

  DocumentReference<Map<String, dynamic>> get _docRef =>
      _firestore.collection(_collection).doc(_document);

  Future<Map<String, dynamic>> fetchCategoryConfig() async {
    try {
      final snapshot = await _docRef.get();
      if (!snapshot.exists || snapshot.data() == null) {
        return FabricatorCategoryMap.toBackendDocument();
      }
      return snapshot.data()!;
    } catch (error, stackTrace) {
      await ErrorMonitoringService().logError(
        'Fabricator category config fetch failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        errorType: 'FabricatorCategoryConfigFailure',
        customData: {
          'collection': _collection,
          'document': _document,
        },
      );
      rethrow;
    }
  }

  Future<void> seedDefaultsIfMissing() async {
    final snapshot = await _docRef.get();
    if (snapshot.exists) return;
    await _docRef.set({
      ...FabricatorCategoryMap.toBackendDocument(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Ensures backend-ready tag management blocks exist without replacing
  /// existing custom tags or admin-written values.
  Future<void> ensureAdminTagManagementBlock() async {
    final snapshot = await _docRef.get();
    final defaults = FabricatorCategoryMap.toBackendDocument();

    if (!snapshot.exists || snapshot.data() == null) {
      await _docRef.set({
        ...defaults,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    final current = snapshot.data()!;
    final needsAdminTagManagement = current['admin_tag_management'] == null;
    final needsInspirationTags = current['inspiration_gallery_tags'] == null;
    final needsWindowEstimate = current['window_estimate'] == null;
    final needsVersion =
        (current['version'] is! int) || ((current['version'] as int) < 2);

    if (!needsAdminTagManagement &&
        !needsInspirationTags &&
        !needsWindowEstimate &&
        !needsVersion) {
      return;
    }

    final patch = <String, dynamic>{
      if (needsAdminTagManagement)
        'admin_tag_management': defaults['admin_tag_management'],
      if (needsInspirationTags)
        'inspiration_gallery_tags': defaults['inspiration_gallery_tags'],
      if (needsWindowEstimate) 'window_estimate': defaults['window_estimate'],
      if (needsVersion) 'version': defaults['version'],
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _docRef.set(patch, SetOptions(merge: true));
  }

  Future<void> upsertDefaults() async {
    await _docRef.set({
      ...FabricatorCategoryMap.toBackendDocument(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Adds a custom tag to a category scope used by the admin panel.
  /// Example scopes:
  /// - ['windowEstimate', 'upvc']
  /// - ['safetyGrills', 'style']
  /// - ['wardrobePanels', 'subCategories']
  Future<void> addCustomTag({
    required List<String> scopePath,
    required String tag,
  }) async {
    final normalized = tag.trim();
    if (normalized.isEmpty || scopePath.length < 2) return;
    final fieldPath = FieldPath([
      'admin_tag_management',
      'customTags',
      ...scopePath,
    ]);
    try {
      await _docRef.update({
        fieldPath: FieldValue.arrayUnion([normalized]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      if (error.code != 'not-found') rethrow;
      await upsertDefaults();
      await _docRef.update({
        fieldPath: FieldValue.arrayUnion([normalized]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> removeCustomTag({
    required List<String> scopePath,
    required String tag,
  }) async {
    final normalized = tag.trim();
    if (normalized.isEmpty || scopePath.length < 2) return;
    final fieldPath = FieldPath([
      'admin_tag_management',
      'customTags',
      ...scopePath,
    ]);
    try {
      await _docRef.update({
        fieldPath: FieldValue.arrayRemove([normalized]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      if (error.code != 'not-found') rethrow;
      await upsertDefaults();
      await _docRef.update({
        fieldPath: FieldValue.arrayRemove([normalized]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
