import 'package:app/core/fabricator/fabricator_category_map.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

class FabricatorCategoryRemoteDataSource {
  FabricatorCategoryRemoteDataSource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const _collection = 'app_config';
  static const _document = 'fabricator_categories';

  DocumentReference<Map<String, dynamic>> get _docRef =>
      _firestore.collection(_collection).doc(_document);

  Future<void> ensureSeeded() async {
    try {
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
      final patch = <String, dynamic>{
        if (current['admin_tag_management'] == null)
          'admin_tag_management': defaults['admin_tag_management'],
        if (current['inspiration_gallery_tags'] == null)
          'inspiration_gallery_tags': defaults['inspiration_gallery_tags'],
        if (current['window_estimate'] == null)
          'window_estimate': defaults['window_estimate'],
        if (current['version'] is! int || (current['version'] as int) < 2)
          'version': defaults['version'],
      };

      if (patch.isEmpty) return;
      await _docRef.set({
        ...patch,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error, stackTrace) {
      await ErrorMonitoringService().logError(
        'Fabricator category config seed failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        errorType: 'FabricatorCategoryConfigSeedFailure',
        customData: {
          'collection': _collection,
          'document': _document,
        },
      );
      rethrow;
    }
  }
}
