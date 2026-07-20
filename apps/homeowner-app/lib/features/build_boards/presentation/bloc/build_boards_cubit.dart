import 'package:app/features/build_boards/domain/entities/build_board.dart';
import 'package:app/features/build_boards/presentation/bloc/build_boards_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BuildBoardsCubit extends Cubit<BuildBoardsState> {
  BuildBoardsCubit() : super(const BuildBoardsState());

  void addBuildBoard(String title, String type, {String? category}) {
    final newBoard = BuildBoard(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      type: type,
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
    emit(state.copyWith(boards: [...state.boards, newBoard], isAdding: false));
  }

  void deleteBuildBoard(String id) {
    emit(
      state.copyWith(
        boards: state.boards.where((board) => board.id != id).toList(),
      ),
    );
  }

  void renameBoard(String id, String newTitle) {
    final updated = state.boards.map((b) {
      return b.id == id ? b.copyWith(title: newTitle.trim()) : b;
    }).toList();
    emit(state.copyWith(boards: updated));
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
    emit(state.copyWith(boards: updated));
  }

  void duplicateBoard(String id) {
    final original = state.boards.firstWhere((b) => b.id == id);
    final duplicate = original.copyWith(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: 'Copy of ${original.title}',
      createdAt: DateTime.now(),
    );
    final index = state.boards.indexWhere((b) => b.id == id);
    final updated = [...state.boards];
    updated.insert(index + 1, duplicate);
    emit(state.copyWith(boards: updated));
  }

  void reorderBoards(int oldIndex, int newIndex) {
    final updated = [...state.boards];
    if (newIndex > oldIndex) newIndex--;
    final item = updated.removeAt(oldIndex);
    updated.insert(newIndex, item);
    emit(state.copyWith(boards: updated));
  }

  void setAdding(bool adding) {
    emit(state.copyWith(isAdding: adding));
  }

  void reset() {
    emit(const BuildBoardsState());
  }
}
