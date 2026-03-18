import 'dart:async';

import 'package:flutter/foundation.dart';

class SavedEstimateEntry {
  const SavedEstimateEntry({
    required this.designId,
    required this.title,
    required this.dateText,
  });

  final String designId;
  final String title;
  final String dateText;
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
