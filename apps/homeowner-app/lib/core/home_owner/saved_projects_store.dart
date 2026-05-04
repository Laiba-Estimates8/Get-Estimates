import 'dart:async';

import 'package:flutter/foundation.dart';

class SavedProjectEntry {
  const SavedProjectEntry({
    required this.designId,
    required this.title,
    required this.status,
    required this.windowsText,
  });

  final String designId;
  final String title;
  final String status;
  final String windowsText;
}

class SavedProjectsStore {
  SavedProjectsStore._();

  static final SavedProjectsStore instance = SavedProjectsStore._();

  final ValueNotifier<List<SavedProjectEntry>> _savedProjects =
      ValueNotifier<List<SavedProjectEntry>>([]);
  final ValueNotifier<bool> _showProjectsGlow = ValueNotifier<bool>(false);
  Timer? _glowTimer;

  ValueListenable<List<SavedProjectEntry>> get projectsListenable =>
      _savedProjects;
  ValueListenable<bool> get projectsGlowListenable => _showProjectsGlow;

  void saveProject({
    required String designId,
    required String title,
    String status = 'Open',
    String windowsText = '2 windows',
  }) {
    final normalizedTitle = title.trim().isEmpty
        ? 'Window Estimate'
        : title.trim();
    final next = List<SavedProjectEntry>.from(_savedProjects.value);
    final existingIndex = next.indexWhere((item) => item.designId == designId);

    final entry = SavedProjectEntry(
      designId: designId,
      title: normalizedTitle,
      status: status,
      windowsText: windowsText,
    );

    if (existingIndex >= 0) {
      next.removeAt(existingIndex);
    }
    next.insert(0, entry);
    _savedProjects.value = next;
    _showProjectsGlow.value = true;
    _scheduleGlowAutoClear();
  }

  void clearGlow() {
    _glowTimer?.cancel();
    _glowTimer = null;
    if (_showProjectsGlow.value) {
      _showProjectsGlow.value = false;
    }
  }

  void _scheduleGlowAutoClear() {
    _glowTimer?.cancel();
    _glowTimer = Timer(const Duration(milliseconds: 600), clearGlow);
  }
}
