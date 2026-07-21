import 'dart:convert';

import 'package:app/features/build_boards/domain/entities/build_board.dart';
import 'package:app/features/build_boards/presentation/bloc/build_boards_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BuildBoardsCubit extends Cubit<BuildBoardsState> {
  BuildBoardsCubit({this._preferences})
    : super(const BuildBoardsState(isLoading: true)) {
    loadBoards();
  }

  static const _storageKey = 'homeowner.build_boards.v1';
  SharedPreferences? _preferences;

  Future<void> loadBoards() async {
    try {
      final preferences = _preferences ??=
          await SharedPreferences.getInstance();
      final raw = preferences.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        emit(state.copyWith(isLoading: false, clearError: true));
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) throw const FormatException('Invalid board data');
      final boards = decoded
          .whereType<Map>()
          .map((item) => BuildBoard.fromJson(Map<String, dynamic>.from(item)))
          .where((board) => board.id.isNotEmpty)
          .toList(growable: false);
      emit(state.copyWith(boards: boards, isLoading: false, clearError: true));
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Your saved boards could not be loaded.',
        ),
      );
    }
  }

  Future<void> _save(List<BuildBoard> boards) async {
    try {
      final preferences = _preferences ??=
          await SharedPreferences.getInstance();
      await preferences.setString(
        _storageKey,
        jsonEncode(boards.map((board) => board.toJson()).toList()),
      );
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(errorMessage: 'Changes could not be saved.'));
      }
    }
  }

  void _commit(List<BuildBoard> boards) {
    final snapshot = List<BuildBoard>.unmodifiable(boards);
    emit(state.copyWith(boards: snapshot, isAdding: false, clearError: true));
    _save(snapshot);
  }

  void addBuildBoard(String title, String type, {String? category}) {
    final newBoard = BuildBoard(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title.trim().isEmpty ? 'Untitled board' : title.trim(),
      type: type == 'remodel' ? 'remodel' : 'scratch',
      createdAt: DateTime.now(),
      category: category,
      description: type == 'scratch'
          ? (category != null
                ? 'Build from Scratch · $category'
                : 'Custom project built from standard specifications')
          : (category != null
                ? 'Remodel & Renovation · $category'
                : 'Renovation or remodel project based on existing structure'),
      imageAsset: type == 'scratch'
          ? 'assets/images/home_owner_build_boards_icon.png'
          : null,
    );
    _commit([...state.boards, newBoard]);
  }

  void deleteBuildBoard(String id) {
    _commit(state.boards.where((board) => board.id != id).toList());
  }

  void renameBoard(String id, String newTitle) {
    if (newTitle.trim().isEmpty) return;
    final updated = state.boards.map((b) {
      return b.id == id ? b.copyWith(title: newTitle.trim()) : b;
    }).toList();
    _commit(updated);
  }

  void updateBoardCategory(String id, String category) {
    final updated = state.boards.map((board) {
      if (board.id != id) return board;
      final track = board.type == 'scratch'
          ? 'Build from Scratch'
          : 'Remodel & Renovation';
      return board.copyWith(
        title: category,
        category: category,
        description: '$track · $category',
      );
    }).toList();
    _commit(updated);
  }

  void duplicateBoard(String id) {
    final index = state.boards.indexWhere((b) => b.id == id);
    if (index < 0) return;
    final original = state.boards[index];
    final duplicate = original.copyWith(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: 'Copy of ${original.title}',
      createdAt: DateTime.now(),
    );
    final updated = [...state.boards];
    updated.insert(index + 1, duplicate);
    _commit(updated);
  }

  void reorderBoards(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= state.boards.length) return;
    final updated = [...state.boards];
    newIndex = newIndex.clamp(0, updated.length - 1);
    final item = updated.removeAt(oldIndex);
    updated.insert(newIndex, item);
    _commit(updated);
  }

  void setAdding(bool adding) {
    emit(state.copyWith(isAdding: adding));
  }

  void clearAll() {
    _commit(const []);
  }
}
