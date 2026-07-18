import 'package:app/features/build_boards/domain/entities/build_board.dart';

class BuildBoardsState {
  final List<BuildBoard> boards;
  final bool isAdding;

  const BuildBoardsState({
    this.boards = const [],
    this.isAdding = false,
  });

  BuildBoardsState copyWith({
    List<BuildBoard>? boards,
    bool? isAdding,
  }) {
    return BuildBoardsState(
      boards: boards ?? this.boards,
      isAdding: isAdding ?? this.isAdding,
    );
  }
}
