import 'package:app/app/router/app_router.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';

/// Route name for opening a saved estimate detail screen (matches Estimates tab).
String savedEstimateDetailRoute(Map<String, dynamic> doc) {
  if (doc['source'] == 'admin_instant_estimate') {
    return AppRouter.homeOwnerAdminEstimate;
  }
  final type = (doc['type'] ?? '').toString().toLowerCase();
  if (type.contains('main gate') || type.contains('main-gate')) {
    return AppRouter.homeOwnerMainGateEstimate;
  }
  if (type.contains('ceiling')) {
    return AppRouter.homeOwnerCeilingsEstimate;
  }
  if (type.contains('entrance door') || type.contains('room door')) {
    return AppRouter.homeOwnerSafetyGrillsEstimate;
  }
  if (type.contains('safety') ||
      type.contains('grill') ||
      type.contains('railing')) {
    return AppRouter.homeOwnerSafetyGrillsEstimate;
  }
  if (type.contains('aluminum') ||
      type.contains('aluminium') ||
      type.contains('panel')) {
    return AppRouter.homeOwnerAluminumPanelsSummary;
  }
  return AppRouter.homeOwnerWindowEstimateSummary;
}

/// Opens the same saved-estimate detail screen as Saved -> My Estimates.
Map<String, dynamic> savedEstimateOpenArguments(
  Map<String, dynamic> doc, {
  String? firestoreDocId,
}) {
  return {
    ...savedEstimateDetailArguments(doc),
    'viewingSavedEstimate': true,
    if (doc['boardEstimateMode'] == true) 'boardEstimateMode': true,
    if (firestoreDocId != null && firestoreDocId.trim().isNotEmpty)
      'savedEstimateFirestoreDocId': firestoreDocId.trim(),
  };
}

/// `Navigator.pushNamed` arguments for [savedEstimateDetailRoute].
Map<String, dynamic> savedEstimateDetailArguments(Map<String, dynamic> doc) {
  if (doc['source'] == 'admin_instant_estimate') {
    return Map<String, dynamic>.from(doc);
  }
  final type = (doc['type'] ?? '').toString().toLowerCase();
  final productDescription = (doc['productDescription'] ?? '')
      .toString()
      .trim();
  final inspirationDesignId = (doc['inspirationDesignId'] ?? '')
      .toString()
      .trim();
  if (type.contains('main gate') || type.contains('main-gate')) {
    final preview = (doc['previewImageAsset'] ?? '').toString().trim();
    final pid = (doc['productId'] ?? '').toString().trim();
    return {
      'estimateName': doc['title'] ?? 'Main Gate',
      'length': doc['lengthText'] ?? '0',
      'height': doc['heightText'] ?? '0',
      'flowLabel': doc['type'],
      'pillarOption': doc['pillarOption'] ?? 'Without MS Pillar',
      'automaticGate': doc['automaticGate'] == true,
      if (doc['designId'] != null) 'estimateDesignId': doc['designId'],
      'folderIconId': EstimateFolderIcons.resolvedIdFromFirestoreMap(
        Map<String, dynamic>.from(doc),
      ),
      if (preview.isNotEmpty) 'previewImageAsset': preview,
      if (doc['previewImageAssets'] is List)
        'previewImageAssets': doc['previewImageAssets'],
      if (pid.isNotEmpty) 'productId': pid,
      if (inspirationDesignId.isNotEmpty)
        'inspirationDesignId': inspirationDesignId,
      if (productDescription.isNotEmpty)
        'productDescription': productDescription,
      if (doc['materialPricePerSqft'] != null)
        'materialPricePerSqft': doc['materialPricePerSqft'],
    };
  }
  if (type.contains('ceiling')) {
    final preview = (doc['previewImageAsset'] ?? '').toString().trim();
    final pid = (doc['productId'] ?? '').toString().trim();
    return {
      'estimateName': doc['title'] ?? 'Ceilings',
      'length': doc['lengthText'] ?? '0',
      'height': doc['heightText'] ?? '0',
      'flowLabel': doc['type'],
      if (doc['designId'] != null) 'estimateDesignId': doc['designId'],
      'folderIconId': EstimateFolderIcons.resolvedIdFromFirestoreMap(
        Map<String, dynamic>.from(doc),
      ),
      if (preview.isNotEmpty) 'previewImageAsset': preview,
      if (doc['previewImageAssets'] is List)
        'previewImageAssets': doc['previewImageAssets'],
      if (pid.isNotEmpty) 'productId': pid,
      if (inspirationDesignId.isNotEmpty)
        'inspirationDesignId': inspirationDesignId,
      if (productDescription.isNotEmpty)
        'productDescription': productDescription,
      if (doc['materialPricePerSqft'] != null)
        'materialPricePerSqft': doc['materialPricePerSqft'],
      if ((doc['ceilingRoomId'] ?? '').toString().trim().isNotEmpty)
        'ceilingRoomId': doc['ceilingRoomId'].toString().trim(),
    };
  }
  if (type.contains('entrance door') || type.contains('room door')) {
    final preview = (doc['previewImageAsset'] ?? '').toString().trim();
    final pid = (doc['productId'] ?? '').toString().trim();
    return {
      'estimateName': doc['title'] ?? 'Door Estimate',
      'length': doc['lengthText'] ?? '0',
      'height': doc['heightText'] ?? '0',
      'flowLabel': doc['type'],
      if (type.contains('entrance door')) 'flowKind': 'entranceDoor',
      if (type.contains('room door')) 'flowKind': 'roomDoor',
      if (doc['designId'] != null) 'estimateDesignId': doc['designId'],
      'folderIconId': EstimateFolderIcons.resolvedIdFromFirestoreMap(
        Map<String, dynamic>.from(doc),
      ),
      if (preview.isNotEmpty) 'previewImageAsset': preview,
      if (doc['previewImageAssets'] is List)
        'previewImageAssets': doc['previewImageAssets'],
      if (pid.isNotEmpty) 'productId': pid,
      if (inspirationDesignId.isNotEmpty)
        'inspirationDesignId': inspirationDesignId,
      if (productDescription.isNotEmpty)
        'productDescription': productDescription,
      if (doc['materialPricePerSqft'] != null)
        'materialPricePerSqft': doc['materialPricePerSqft'],
    };
  }
  if (type.contains('safety') ||
      type.contains('grill') ||
      type.contains('railing')) {
    final preview = (doc['previewImageAsset'] ?? '').toString().trim();
    final pid = (doc['productId'] ?? '').toString().trim();
    return {
      'estimateName': doc['title'] ?? 'Railings & Grills',
      'length': doc['lengthText'] ?? '0',
      'height': doc['heightText'] ?? '0',
      'flowLabel': doc['type'],
      if (doc['designId'] != null) 'estimateDesignId': doc['designId'],
      'folderIconId': EstimateFolderIcons.resolvedIdFromFirestoreMap(
        Map<String, dynamic>.from(doc),
      ),
      if (preview.isNotEmpty) 'previewImageAsset': preview,
      if (doc['previewImageAssets'] is List)
        'previewImageAssets': doc['previewImageAssets'],
      if (pid.isNotEmpty) 'productId': pid,
      if (inspirationDesignId.isNotEmpty)
        'inspirationDesignId': inspirationDesignId,
      if (productDescription.isNotEmpty)
        'productDescription': productDescription,
      if (doc['materialPricePerSqft'] != null)
        'materialPricePerSqft': doc['materialPricePerSqft'],
    };
  }
  if (type.contains('aluminum') ||
      type.contains('aluminium') ||
      type.contains('panel')) {
    return {
      'designId': doc['designId'] ?? 'aluminum-panel-design',
      'title': doc['title'] ?? 'Wardrobe Panel Design',
      'flowLabel': doc['type'] ?? 'Wardrobe Panels',
      'length': doc['lengthText'] ?? '0',
      'height': doc['heightText'] ?? '0',
      'panelCount': doc['panelCount'] ?? 1,
      'panelDrafts': doc['panelDrafts'] ?? [],
      if ((doc['productId'] ?? '').toString().trim().isNotEmpty)
        'productId': doc['productId'].toString().trim(),
      if (doc['materialPricePerSqft'] != null)
        'materialPricePerSqft': doc['materialPricePerSqft'],
      'folderIconId': EstimateFolderIcons.resolvedIdFromFirestoreMap(
        Map<String, dynamic>.from(doc),
      ),
      if ((doc['previewImageUrl'] ?? '').toString().trim().isNotEmpty)
        'previewImageUrl': doc['previewImageUrl'].toString().trim(),
      if ((doc['previewImageAsset'] ?? '').toString().trim().isNotEmpty)
        'previewImageAsset': doc['previewImageAsset'].toString().trim(),
      if (doc['previewImageAssets'] is List)
        'previewImageAssets': doc['previewImageAssets'],
    };
  }
  return {
    'designId': doc['designId'] ?? 'window-design',
    'title': doc['title'] ?? 'Window Estimate',
    'materialType': doc['materialType'] ?? 'Aluminum',
    'windowEstimates': doc['windowEstimates'] ?? [],
    'folderIconId': EstimateFolderIcons.resolvedIdFromFirestoreMap(
      Map<String, dynamic>.from(doc),
    ),
  };
}

/// Formats Firestore [updatedAt] for estimate list rows.
String formatSavedEstimateListDate(Object? updatedAt) {
  if (updatedAt == null) return '';
  final dynamic timestamp = updatedAt;
  final DateTime date;
  try {
    date = timestamp.toDate() as DateTime;
  } catch (_) {
    return '';
  }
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
