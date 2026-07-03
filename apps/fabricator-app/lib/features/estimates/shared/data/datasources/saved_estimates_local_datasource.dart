import 'dart:async';
import 'dart:convert';

import 'package:app/features/estimates/shared/data/models/saved_estimate_model.dart';
import 'package:app/features/estimates/shared/data/models/saved_estimates_state_model.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedEstimatesLocalDataSource {
  static const String _savedEstimatesKey = 'fabricator_saved_estimates_v1';

  final StreamController<SavedEstimatesStateModel> _controller =
      StreamController<SavedEstimatesStateModel>.broadcast();

  List<SavedEstimateModel>? _cache;
  bool _showGlow = false;
  Timer? _glowTimer;

  Stream<SavedEstimatesStateModel> watchState() async* {
    yield await loadState();
    yield* _controller.stream;
  }

  Future<SavedEstimatesStateModel> loadState() async {
    final estimates = await _loadCache();
    return SavedEstimatesStateModel(
      estimates: List<SavedEstimateModel>.unmodifiable(estimates),
      showGlow: _showGlow,
    );
  }

  Future<void> saveEstimate(
    SavedEstimateModel estimate, {
    bool triggerGlow = true,
  }) async {
    final next = List<SavedEstimateModel>.from(await _loadCache());
    final existingIndex = next.indexWhere(
      (item) => item.designId == estimate.designId,
    );
    if (existingIndex >= 0) {
      next.removeAt(existingIndex);
    }
    final normalizedTitle = estimate.title.trim().isEmpty
        ? 'Window Estimate'
        : estimate.title.trim();
    final entry = SavedEstimateModel(
      designId: estimate.designId,
      title: normalizedTitle,
      dateText: DateFormat('MMM dd, yyyy').format(DateTime.now()),
      folderIconId: estimate.folderIconId,
      flowLabel: estimate.flowLabel,
      lengthText: estimate.lengthText,
      heightText: estimate.heightText,
      pillarOption: estimate.pillarOption,
      previewImageAsset: estimate.previewImageAsset,
      productId: estimate.productId,
      materialPricePerSqft: estimate.materialPricePerSqft,
      windowEstimates: estimate.windowEstimates,
    );
    next.insert(0, entry);
    _cache = next;
    await _persist(next);
    if (triggerGlow) {
      _showGlow = true;
      _scheduleGlowAutoClear();
    }
    _emit();
  }

  Future<bool> deleteEstimateByDesignId(String designId) async {
    final next = List<SavedEstimateModel>.from(await _loadCache());
    final index = next.indexWhere((item) => item.designId == designId);
    if (index < 0) {
      return false;
    }
    next.removeAt(index);
    _cache = next;
    await _persist(next);
    _emit();
    return true;
  }

  Future<void> clearGlow() async {
    _glowTimer?.cancel();
    _glowTimer = null;
    if (!_showGlow) {
      return;
    }
    _showGlow = false;
    _emit();
  }

  void dispose() {
    _glowTimer?.cancel();
    _controller.close();
  }

  Future<List<SavedEstimateModel>> _loadCache() async {
    if (_cache != null) return _cache!;
    final preferences = await SharedPreferences.getInstance();
    final rawList =
        preferences.getStringList(_savedEstimatesKey) ?? const <String>[];
    _cache = rawList
        .map(
          (item) => SavedEstimateModel.fromJson(
            Map<String, dynamic>.from(jsonDecode(item) as Map),
          ),
        )
        .toList(growable: true);
    return _cache!;
  }

  Future<void> _persist(List<SavedEstimateModel> entries) async {
    final preferences = await SharedPreferences.getInstance();
    final payload = entries
        .map((item) => jsonEncode(item.toJson()))
        .toList(growable: false);
    await preferences.setStringList(_savedEstimatesKey, payload);
  }

  void _scheduleGlowAutoClear() {
    _glowTimer?.cancel();
    _glowTimer = Timer(const Duration(milliseconds: 600), () {
      _showGlow = false;
      _emit();
    });
  }

  void _emit() {
    if (_controller.isClosed) return;
    _controller.add(
      SavedEstimatesStateModel(
        estimates: List<SavedEstimateModel>.unmodifiable(
          _cache ?? const <SavedEstimateModel>[],
        ),
        showGlow: _showGlow,
      ),
    );
  }
}
