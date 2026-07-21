import 'package:app/features/build_boards/domain/entities/build_board.dart';

class BuildBoardsState {
  final List<BuildBoard> boards;
  final bool isAdding;
  final bool isLoading;
  final String? errorMessage;

  const BuildBoardsState({
    this.boards = const [],
    this.isAdding = false,
    this.isLoading = false,
    this.errorMessage,
  });

  BuildBoardsState copyWith({
    List<BuildBoard>? boards,
    bool? isAdding,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BuildBoardsState(
      boards: boards ?? this.boards,
      isAdding: isAdding ?? this.isAdding,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
