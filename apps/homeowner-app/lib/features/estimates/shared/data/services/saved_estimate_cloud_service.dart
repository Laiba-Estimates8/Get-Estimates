// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/features/estimates/shared/data/services/window_estimate_material_pricing.dart';
import 'package:app/features/notifications/domain/entities/homeowner_notification_payload.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum SavedEstimateCloudStatus { notSignedIn, success, failure }

class SavedEstimateCloudResult {
  const SavedEstimateCloudResult(this.status, {this.error});

  final SavedEstimateCloudStatus status;
  final Object? error;

  bool get synced => status == SavedEstimateCloudStatus.success;
}

class CloudSavedEstimate {
  const CloudSavedEstimate({
    required this.id,
    required this.data,
    required this.dateText,
  });

  final String id;
  final Map<String, dynamic> data;
  final String dateText;

  String get designId => (data['designId'] ?? id).toString();
  String get title => (data['title'] ?? 'Estimate').toString();
}

class SavedEstimateCloudService {
  // Keep public constructor parameter names friendly for tests/fakes.
  const SavedEstimateCloudService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth,
       _firestore = firestore;

  FirebaseAuth get auth => _auth ?? FirebaseAuth.instance;
  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  bool get isSignedIn => auth.currentUser != null;

  Stream<List<CloudSavedEstimate>> watchSavedEstimates(String userId) {
    return firestore
        .collection('saved_estimates')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => _sorted(snapshot.docs));
  }

  Future<List<CloudSavedEstimate>> fetchSavedEstimates(String userId) async {
    final snapshot = await firestore
        .collection('saved_estimates')
        .where('userId', isEqualTo: userId)
        .get();
    return _sorted(snapshot.docs);
  }

  Future<void> deleteEstimate({
    required String designId,
    String? savedEstimateFirestoreDocId,
    String screenName = 'SavedEstimate',
  }) async {
    final user = auth.currentUser;
    final docId = savedEstimateFirestoreDocId?.trim();
    final resolvedDocId = docId != null && docId.isNotEmpty
        ? docId
        : user == null
        ? null
        : '${user.uid}_$designId';
    if (resolvedDocId == null || resolvedDocId.isEmpty) return;
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryWriteStart(
      feature: 'estimates',
      route: screenName,
      operation: 'deleteEstimate',
      uid: user?.uid,
      fields: <String, Object?>{
        'collection': 'saved_estimates',
        'documentPath': 'saved_estimates/$resolvedDocId',
        'designId': designId,
      },
    );
    try {
      await firestore.collection('saved_estimates').doc(resolvedDocId).delete();
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'estimates',
        route: screenName,
        operation: 'deleteEstimate',
        uid: user?.uid,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        fields: <String, Object?>{
          'collection': 'saved_estimates',
          'documentPath': 'saved_estimates/$resolvedDocId',
          'designId': designId,
        },
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'estimates',
        route: screenName,
        operation: 'deleteEstimate',
        uid: user?.uid,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'saved_estimates',
          'documentPath': 'saved_estimates/$resolvedDocId',
          'designId': designId,
        },
      );
      await _report(
        screenName: screenName,
        operation: 'deleteSavedEstimateFromFirestore',
        category: 'SavedEstimateDeleteError',
        message: 'Saved estimate cloud delete failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<SavedEstimateCloudResult> saveEstimate({
    required String designId,
    required String title,
    required Map<String, dynamic> payload,
    String? folderIconId,
    String screenName = 'SavedEstimate',
    Map<String, dynamic>? errorContext,
  }) async {
    final user = auth.currentUser;
    if (user == null) {
      return const SavedEstimateCloudResult(
        SavedEstimateCloudStatus.notSignedIn,
      );
    }
    final startedAt = DateTime.now();
    final docId = '${user.uid}_$designId';
    HomeownerLogger.repositoryWriteStart(
      feature: 'estimates',
      route: screenName,
      operation: 'saveEstimate',
      uid: user.uid,
      fields: <String, Object?>{
        'collection': 'saved_estimates',
        'documentPath': 'saved_estimates/$docId',
        'designId': designId,
        'title': title,
      },
    );
    try {
      final cloudPayload = <String, dynamic>{
        ...payload,
        'userId': user.uid,
        'designId': designId,
        'title': title,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      };
      if (folderIconId != null && folderIconId.trim().isNotEmpty) {
        EstimateFolderIcons.putFolderIconId(cloudPayload, folderIconId.trim());
      }
      final tokenResult = await user.getIdTokenResult(true);
      HomeownerLogger.info('saved_estimate_auth_context', <String, Object?>{
        'feature': 'estimates',
        'route': screenName,
        'uid': user.uid,
        'isAnonymous': user.isAnonymous,
        'providerIds': user.providerData.map((p) => p.providerId).toList(),
        'signInProvider': tokenResult.signInProvider,
        'claims': tokenResult.claims?.toString(),
        'tokenLength': tokenResult.token?.length,
        'documentPath': 'saved_estimates/$docId',
        'designId': designId,
        'title': title,
      });
      HomeownerLogger.info('saved_estimate_cloud_payload', <String, Object?>{
        'feature': 'estimates',
        'route': screenName,
        'uid': user.uid,
        'documentPath': 'saved_estimates/$docId',
        'designId': designId,
        'title': title,
        'payload': cloudPayload.toString(),
      });
      await firestore
          .collection('saved_estimates')
          .doc(docId)
          .set(cloudPayload, SetOptions(merge: true));
      await notifyEstimateSaved(
        userId: user.uid,
        designId: designId,
        title: title,
        savedEstimateDocId: docId,
      );
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'estimates',
        route: screenName,
        operation: 'saveEstimate',
        uid: user.uid,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        fields: <String, Object?>{
          'collection': 'saved_estimates',
          'documentPath': 'saved_estimates/$docId',
          'designId': designId,
          'title': title,
        },
      );
      return const SavedEstimateCloudResult(SavedEstimateCloudStatus.success);
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'estimates',
        route: screenName,
        operation: 'saveEstimate',
        uid: user.uid,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'saved_estimates',
          'documentPath': 'saved_estimates/$docId',
          'designId': designId,
          'title': title,
        },
      );
      await _report(
        screenName: screenName,
        operation: 'saveEstimateToFirestore',
        category: 'SavedEstimateWriteError',
        message: 'Saved estimate cloud write failed',
        error: error,
        stackTrace: stackTrace,
        context: errorContext,
      );
      return SavedEstimateCloudResult(
        SavedEstimateCloudStatus.failure,
        error: error,
      );
    }
  }

  Future<void> notifyEstimateSaved({
    required String userId,
    required String designId,
    required String title,
    required String savedEstimateDocId,
  }) {
    return firestore.collection('notifications').add({
      'targetUserId': userId,
      'title': 'Estimate Saved',
      'message': 'Your estimate "$title" has been saved to My Estimates.',
      'createdAt': FieldValue.serverTimestamp(),
      'isRead': false,
      'type': 'success',
      kHomeownerNotificationActionKey: homeownerNotificationActionValue(
        HomeownerNotificationAction.estimateSaved,
      ),
      'savedEstimateDocId': savedEstimateDocId,
      'designId': designId,
    });
  }

  Future<void> notifyProjectPosted({
    required String designId,
    required String title,
    String screenName = 'SavedEstimate',
  }) async {
    final user = auth.currentUser;
    if (user == null) return;
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryWriteStart(
      feature: 'estimates',
      route: screenName,
      operation: 'notifyProjectPosted',
      uid: user.uid,
      fields: <String, Object?>{
        'collection': 'notifications',
        'designId': designId,
        'title': title,
      },
    );
    try {
      await firestore.collection('notifications').add({
        'targetUserId': user.uid,
        'title': 'Project Posted',
        'message':
            'Your project "$title" is now live in the Marketplace. Fabricators can bid for 7 days.',
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
        'type': 'info',
        kHomeownerNotificationActionKey: homeownerNotificationActionValue(
          HomeownerNotificationAction.projectPosted,
        ),
        'savedEstimateDocId': '${user.uid}_$designId',
        'designId': designId,
      });
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'estimates',
        route: screenName,
        operation: 'notifyProjectPosted',
        uid: user.uid,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        fields: <String, Object?>{
          'collection': 'notifications',
          'designId': designId,
          'title': title,
        },
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'estimates',
        route: screenName,
        operation: 'notifyProjectPosted',
        uid: user.uid,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'notifications',
          'designId': designId,
          'title': title,
        },
      );
      await _report(
        screenName: screenName,
        operation: 'postMarketplaceNotification',
        category: 'MarketplaceNotificationWriteError',
        message: 'Marketplace post notification write failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.medium,
      );
    }
  }

  Future<int> windowsMarketplaceBudgetPkr({
    required String materialType,
    required List<Map<String, dynamic>> windowEstimates,
  }) async {
    final doc = await _loadMaterialPricingDoc();
    final brandKey = WindowEstimateMaterialPricing.selectedBrandKeyForWindows(
      materialType,
      windowEstimates,
    );
    if (brandKey != null && windowEstimates.isNotEmpty) {
      final total =
          WindowEstimateMaterialPricing.totalPkrAcrossWindowsForBrandKey(
            doc: doc,
            materialType: materialType,
            windowEstimates: windowEstimates,
            brandKey: brandKey,
          );
      if (total > 0) return total.round();
    }
    var sum = 0.0;
    for (final estimate in windowEstimates) {
      final total = estimate['total'];
      if (total is num) sum += total.toDouble();
    }
    return sum.round();
  }

  Future<int> aluminumPanelsMarketplaceBudgetPkr({
    required String lengthText,
    required String heightText,
    required int panelCount,
    required Map<String, dynamic> activeDraft,
  }) async {
    final doc = await _loadMaterialPricingDoc();
    final lengthFt = _parseDimension(lengthText);
    final heightFt = _parseDimension(heightText);
    final perPanelAreaSqFt = MaterialPricingDoc.rectAreaSqFtFromFeet(
      lengthFt,
      heightFt,
    );
    final totalAreaSqFt = perPanelAreaSqFt * panelCount;
    final handleIdx = _readIntField(activeDraft, 'handleProfileIndex');
    final glassType = (activeDraft['glassType'] ?? '').toString().trim();
    final glassColor = (activeDraft['glassColor'] ?? '').toString().trim();
    final panelColor = (activeDraft['panelColor'] ?? '').toString().trim();
    final glassPricingInput = <String, dynamic>{
      'glass_type': glassType.isEmpty ? 'Non Tempered' : glassType,
      'glass_color': glassColor.isEmpty ? 'Clear' : glassColor,
    };
    final panelRate = doc.rateFor('wardrobe_panels.aluminum');
    final clearGlass = doc.clearGlassPkrSqft('aluminum', glassPricingInput);
    final tint = doc.glassColorAddonPkrSqft(glassPricingInput);
    final handleRate = doc.aluminumPanelHandleProfilePkrSqft(handleIdx);
    final importedFinish = doc.aluminumWardrobeImportedPanelFinishAddonPkrSqft(
      handleIdx,
      panelColor,
    );
    final ratePerSqFt =
        panelRate + handleRate + clearGlass + tint + importedFinish;
    return (totalAreaSqFt * ratePerSqFt).round();
  }

  Future<MaterialPricingDoc> _loadMaterialPricingDoc() async {
    final snap = await firestore
        .collection('app_config')
        .doc('material_pricing')
        .get();
    return MaterialPricingDoc.fromFirestore(snap.data());
  }

  List<CloudSavedEstimate> _sorted(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final out = docs
        .map(
          (doc) => CloudSavedEstimate(
            id: doc.id,
            data: doc.data(),
            dateText: _formatDate(doc.data()['updatedAt']),
          ),
        )
        .toList();
    out.sort((a, b) {
      final aTs = _millis(a.data['updatedAt']);
      final bTs = _millis(b.data['updatedAt']);
      return bTs.compareTo(aTs);
    });
    return out;
  }

  static double _parseDimension(String raw) {
    final normalized = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(normalized) ?? 0;
  }

  static int _readIntField(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse('${value ?? ''}') ?? 0;
  }

  static int _millis(dynamic raw) {
    if (raw is Timestamp) return raw.millisecondsSinceEpoch;
    return 0;
  }

  static String _formatDate(dynamic updatedAt) {
    if (updatedAt is! Timestamp) return '';
    final date = updatedAt.toDate();
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day.toString().padLeft(2, '0')}, ${date.year}';
  }

  Future<void> _report({
    required String screenName,
    required String operation,
    required String category,
    required String message,
    required Object error,
    required StackTrace stackTrace,
    ErrorSeverity severity = ErrorSeverity.high,
    Map<String, dynamic>? context,
  }) {
    return reportAppError(
      screenName: screenName,
      operation: operation,
      errorCategory: category,
      message: message,
      error: error,
      stackTrace: stackTrace,
      severity: severity,
      context: context,
    );
  }
}
