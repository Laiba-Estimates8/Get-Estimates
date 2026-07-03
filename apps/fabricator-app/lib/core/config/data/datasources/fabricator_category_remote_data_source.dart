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
      if (!snapshot.exists || snapshot.data() == null) {
        return;
      }
    } catch (error, stackTrace) {
      await ErrorMonitoringService().logError(
        'Fabricator category config seed failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        errorType: 'FabricatorCategoryConfigSeedFailure',
        customData: {'collection': _collection, 'document': _document},
      );
      rethrow;
    }
  }
}
