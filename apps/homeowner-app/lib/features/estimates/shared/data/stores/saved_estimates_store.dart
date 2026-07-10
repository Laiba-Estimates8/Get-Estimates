import 'dart:async';

import 'package:flutter/foundation.dart';

class SavedEstimateEntry {
  const SavedEstimateEntry({
    required this.designId,
    required this.title,
    required this.dateText,
    this.folderIconId,
    this.flowLabel,
    this.lengthText,
    this.heightText,
    this.pillarOption,
    this.previewImageAsset,
    this.productId,
    this.inspirationDesignId,
    this.productDescription,
    this.materialPricePerSqft,
  });

  final String designId;
  final String title;
  final String dateText;

  /// Stable id from [EstimateFolderIcons] (dimensions / visualize picker).
  final String? folderIconId;

  /// Shown as `type` when syncing / reopening (e.g. "Main Gate").
  final String? flowLabel;
  final String? lengthText;
  final String? heightText;
  final String? pillarOption;

  /// Gallery / product preview path or URL.
  final String? previewImageAsset;

  /// Firestore `products` doc id when estimate came from inspiration gallery.
  final String? productId;
  final String? inspirationDesignId;
  final String? productDescription;

  /// Resolved PKR/sq ft used for the estimate total when saved.
  final double? materialPricePerSqft;
}

class SavedEstimatesStore {
  SavedEstimatesStore._();

  static final SavedEstimatesStore instance = SavedEstimatesStore._();

  final ValueNotifier<List<SavedEstimateEntry>> _savedEstimates =
      ValueNotifier<List<SavedEstimateEntry>>([]);
  final ValueNotifier<bool> _showEstimatesGlow = ValueNotifier<bool>(false);
  Timer? _glowTimer;

  ValueListenable<List<SavedEstimateEntry>> get estimatesListenable =>
      _savedEstimates;
  ValueListenable<bool> get estimatesGlowListenable => _showEstimatesGlow;

  void saveEstimate({
    required String designId,
    required String title,
    String? folderIconId,
    String? flowLabel,
    String? lengthText,
    String? heightText,
    String? pillarOption,
    String? previewImageAsset,
    String? productId,
    String? inspirationDesignId,
    String? productDescription,
    double? materialPricePerSqft,
    bool triggerGlow = true,
  }) {
    final normalizedTitle = title.trim().isEmpty
        ? 'Window Estimate'
        : title.trim();
    final next = List<SavedEstimateEntry>.from(_savedEstimates.value);
    final now = DateTime.now();
    final formattedDate =
        '${_monthShort(now.month)} ${now.day.toString().padLeft(2, '0')}, ${now.year}';

    final existingIndex = next.indexWhere((item) => item.designId == designId);
    final entry = SavedEstimateEntry(
      designId: designId,
      title: normalizedTitle,
      dateText: formattedDate,
      folderIconId: folderIconId,
      flowLabel: flowLabel,
      lengthText: lengthText,
      heightText: heightText,
      pillarOption: pillarOption,
      previewImageAsset: previewImageAsset,
      productId: productId,
      inspirationDesignId: inspirationDesignId,
      productDescription: productDescription,
      materialPricePerSqft: materialPricePerSqft,
    );

    if (existingIndex >= 0) {
      next.removeAt(existingIndex);
    }
    next.insert(0, entry);
    _savedEstimates.value = next;
    if (triggerGlow) {
      _showEstimatesGlow.value = true;
      _scheduleGlowAutoClear();
    }
  }

  void clearGlow() {
    _glowTimer?.cancel();
    _glowTimer = null;
    if (_showEstimatesGlow.value) {
      _showEstimatesGlow.value = false;
    }
  }

  bool containsDesignId(String designId) {
    return _savedEstimates.value.any((item) => item.designId == designId);
  }

  bool deleteEstimateByDesignId(String designId) {
    final next = List<SavedEstimateEntry>.from(_savedEstimates.value);
    final index = next.indexWhere((item) => item.designId == designId);
    if (index < 0) return false;
    next.removeAt(index);
    _savedEstimates.value = next;
    return true;
  }

  void _scheduleGlowAutoClear() {
    _glowTimer?.cancel();
    _glowTimer = Timer(const Duration(milliseconds: 600), clearGlow);
  }

  String _monthShort(int month) {
    const names = <String>[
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
    return names[(month.clamp(1, 12)) - 1];
  }
}
