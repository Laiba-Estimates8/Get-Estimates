import 'dart:async';
import 'dart:convert';

import 'package:app/features/estimates/shared/data/models/saved_estimate_model.dart';
import 'package:app/features/estimates/shared/data/models/saved_estimates_state_model.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedEstimatesLocalDataSource {
  SavedEstimatesLocalDataSource({
    String? Function()? currentUserId,
    Stream<String?>? authChanges,
  }) : _currentUserId = currentUserId ?? (() => null) {
    _authSubscription = authChanges?.listen((_) {
      _cache = null;
      _cacheOwner = null;
      _showGlow = false;
      _glowTimer?.cancel();
      _emit();
      unawaited(loadState().then((_) => _emit()).catchError((Object _) {}));
    });
  }

  final String? Function() _currentUserId;
  StreamSubscription<String?>? _authSubscription;
  String? _cacheOwner;
  String get _owner => _currentUserId() ?? 'guest';
  Future<void> _writeTail = Future<void>.value();
  Future<T> _write<T>(Future<T> Function() action) {
    final owner = _owner;
    final result = _writeTail.then((_) {
      _checkOwner(owner);
      return action();
    });
    _writeTail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  void _checkOwner(String owner) {
    if (_owner != owner) throw StateError('Account changed. Please try again.');
  }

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
  }) => _write(() => _saveEstimate(estimate, triggerGlow: triggerGlow));

  Future<void> _saveEstimate(
    SavedEstimateModel estimate, {
    required bool triggerGlow,
  }) async {
    final owner = _owner;
    final next = List<SavedEstimateModel>.from(await _loadCache());
    _checkOwner(owner);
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
      totalPkr: estimate.totalPkr,
      quantity: estimate.quantity,
      windowEstimates: estimate.windowEstimates,
    );
    next.insert(0, entry);
    _cache = next;
    await _persist(next, owner);
    _checkOwner(owner);
    if (triggerGlow) {
      _showGlow = true;
      _scheduleGlowAutoClear();
    }
    _emit();
  }

  Future<bool> deleteEstimateByDesignId(String designId) =>
      _write(() => _deleteEstimate(designId));

  Future<bool> _deleteEstimate(String designId) async {
    final owner = _owner;
    final next = List<SavedEstimateModel>.from(await _loadCache());
    _checkOwner(owner);
    final index = next.indexWhere((item) => item.designId == designId);
    if (index < 0) {
      return false;
    }
    next.removeAt(index);
    _cache = next;
    await _persist(next, owner);
    _checkOwner(owner);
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
    _authSubscription?.cancel();
    _glowTimer?.cancel();
    _controller.close();
  }

  Future<List<SavedEstimateModel>> _loadCache() async {
    final owner = _owner;
    if (_cache != null && _cacheOwner == owner) return _cache!;
    final preferences = await SharedPreferences.getInstance();
    _checkOwner(owner);
    final rawList =
        preferences.getStringList(
          '${_savedEstimatesKey}_${Uri.encodeComponent(owner)}',
        ) ??
        const <String>[];
    _cacheOwner = owner;
    _cache = rawList
        .map(
          (item) => SavedEstimateModel.fromJson(
            Map<String, dynamic>.from(jsonDecode(item) as Map),
          ),
        )
        .toList(growable: true);
    return _cache!;
  }

  Future<void> _persist(List<SavedEstimateModel> entries, String owner) async {
    final preferences = await SharedPreferences.getInstance();
    _checkOwner(owner);
    final payload = entries
        .map((item) => jsonEncode(item.toJson()))
        .toList(growable: false);
    await preferences.setStringList(
      '${_savedEstimatesKey}_${Uri.encodeComponent(owner)}',
      payload,
    );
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
