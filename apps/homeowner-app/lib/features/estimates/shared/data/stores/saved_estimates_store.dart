import 'dart:async';

import 'package:flutter/foundation.dart';

class SavedEstimatesStore {
  SavedEstimatesStore._();

  static final SavedEstimatesStore instance = SavedEstimatesStore._();

  final ValueNotifier<bool> _showEstimatesGlow = ValueNotifier<bool>(false);
  Timer? _glowTimer;

  ValueListenable<bool> get estimatesGlowListenable => _showEstimatesGlow;

  void triggerGlow() {
    _showEstimatesGlow.value = true;
    _scheduleGlowAutoClear();
  }

  void clearGlow() {
    _glowTimer?.cancel();
    _glowTimer = null;
    if (_showEstimatesGlow.value) {
      _showEstimatesGlow.value = false;
    }
  }

  void _scheduleGlowAutoClear() {
    _glowTimer?.cancel();
    _glowTimer = Timer(const Duration(milliseconds: 600), clearGlow);
  }
}
