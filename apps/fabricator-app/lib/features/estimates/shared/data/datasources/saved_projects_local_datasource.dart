import 'dart:async';
import 'dart:convert';

import 'package:app/features/estimates/shared/data/models/saved_project_model.dart';
import 'package:app/features/estimates/shared/data/models/saved_projects_state_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedProjectsLocalDataSource {
  static const String _savedProjectsKey = 'fabricator_saved_projects_v1';

  final StreamController<SavedProjectsStateModel> _controller =
      StreamController<SavedProjectsStateModel>.broadcast();

  List<SavedProjectModel>? _cache;
  bool _showGlow = false;
  Timer? _glowTimer;

  Stream<SavedProjectsStateModel> watchState() async* {
    yield await loadState();
    yield* _controller.stream;
  }

  Future<SavedProjectsStateModel> loadState() async {
    final projects = await _loadCache();
    return SavedProjectsStateModel(
      projects: List<SavedProjectModel>.unmodifiable(projects),
      showGlow: _showGlow,
    );
  }

  Future<void> saveProject(
    SavedProjectModel project, {
    bool triggerGlow = true,
  }) async {
    final next = List<SavedProjectModel>.from(await _loadCache());
    final existingIndex = next.indexWhere(
      (item) => item.designId == project.designId,
    );
    if (existingIndex >= 0) {
      next.removeAt(existingIndex);
    }
    final normalizedTitle = project.title.trim().isEmpty
        ? 'Window Estimate'
        : project.title.trim();
    next.insert(
      0,
      SavedProjectModel(
        designId: project.designId,
        title: normalizedTitle,
        status: project.status,
        windowsText: project.windowsText,
      ),
    );
    _cache = next;
    await _persist(next);
    if (triggerGlow) {
      _showGlow = true;
      _scheduleGlowAutoClear();
    }
    _emit();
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

  Future<List<SavedProjectModel>> _loadCache() async {
    if (_cache != null) return _cache!;
    final preferences = await SharedPreferences.getInstance();
    final rawList =
        preferences.getStringList(_savedProjectsKey) ?? const <String>[];
    _cache = rawList
        .map(
          (item) => SavedProjectModel.fromJson(
            Map<String, dynamic>.from(jsonDecode(item) as Map),
          ),
        )
        .toList(growable: true);
    return _cache!;
  }

  Future<void> _persist(List<SavedProjectModel> entries) async {
    final preferences = await SharedPreferences.getInstance();
    final payload = entries
        .map((item) => jsonEncode(item.toJson()))
        .toList(growable: false);
    await preferences.setStringList(_savedProjectsKey, payload);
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
      SavedProjectsStateModel(
        projects: List<SavedProjectModel>.unmodifiable(
          _cache ?? const <SavedProjectModel>[],
        ),
        showGlow: _showGlow,
      ),
    );
  }
}
