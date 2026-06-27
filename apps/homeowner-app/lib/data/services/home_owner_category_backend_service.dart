import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

/// Firebase-backed storage for the centralized home owner category map.
class HomeOwnerCategoryBackendService {
  HomeOwnerCategoryBackendService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const _collection = 'app_config';
  static const _document = 'home_owner_categories';

  DocumentReference<Map<String, dynamic>> get _docRef =>
      _firestore.collection(_collection).doc(_document);

  Future<Map<String, dynamic>> fetchCategoryConfig() async {
    try {
      final snapshot = await _docRef.get();
      if (!snapshot.exists || snapshot.data() == null) {
        return HomeOwnerCategoryMap.toBackendDocument();
      }
      return snapshot.data()!;
    } on FirebaseException catch (error) {
      // Homeowner clients should keep working even if app_config is locked
      // down to admin-only access in Firestore rules.
      if (error.code == 'permission-denied') {
        return HomeOwnerCategoryMap.toBackendDocument();
      }
      await reportAppError(
        screenName: 'HomeOwnerCategoryBackendService',
        operation: 'fetchCategoryConfig',
        errorCategory: 'CategoryConfigReadError',
        message: 'Home owner category config fetch failed',
        error: error,
        stackTrace: StackTrace.current,
        severity: ErrorSeverity.high,
      );
      rethrow;
    }
  }

  Future<void> seedDefaultsIfMissing() async {
    final snapshot = await _docRef.get();
    if (snapshot.exists) return;
    await _docRef.set({
      ...HomeOwnerCategoryMap.toBackendDocument(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Ensures backend-ready tag management blocks exist without replacing
  /// existing custom tags or admin-written values.
  Future<void> ensureAdminTagManagementBlock() async {
    final snapshot = await _docRef.get();
    final defaults = HomeOwnerCategoryMap.toBackendDocument();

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
      ...HomeOwnerCategoryMap.toBackendDocument(),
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
      await reportAppError(
        screenName: 'HomeOwnerCategoryBackendService',
        operation: 'addCustomTag',
        errorCategory: 'CategoryConfigWriteError',
        message: 'Home owner category custom tag write failed',
        error: error,
        stackTrace: StackTrace.current,
        severity: ErrorSeverity.high,
      );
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
      await reportAppError(
        screenName: 'HomeOwnerCategoryBackendService',
        operation: 'removeCustomTag',
        errorCategory: 'CategoryConfigWriteError',
        message: 'Home owner category custom tag delete failed',
        error: error,
        stackTrace: StackTrace.current,
        severity: ErrorSeverity.high,
      );
      if (error.code != 'not-found') rethrow;
      await upsertDefaults();
      await _docRef.update({
        fieldPath: FieldValue.arrayRemove([normalized]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
