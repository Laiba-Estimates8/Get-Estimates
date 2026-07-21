import 'package:app/features/build_boards/presentation/bloc/build_boards_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('creates, edits, duplicates, reorders, and persists boards', () async {
    final preferences = await SharedPreferences.getInstance();
    final cubit = BuildBoardsCubit(preferences: preferences);
    await Future<void>.delayed(Duration.zero);

    cubit.addBuildBoard('My home', 'scratch', category: 'Architecture');
    final originalId = cubit.state.boards.single.id;
    cubit.renameBoard(originalId, 'Dream home');
    cubit.duplicateBoard(originalId);

    expect(cubit.state.boards, hasLength(2));
    expect(cubit.state.boards.first.title, 'Dream home');
    expect(cubit.state.boards.last.title, 'Copy of Dream home');

    cubit.reorderBoards(1, 0);
    expect(cubit.state.boards.first.title, 'Copy of Dream home');
    await Future<void>.delayed(Duration.zero);
    await cubit.close();

    final restored = BuildBoardsCubit(preferences: preferences);
    await Future<void>.delayed(Duration.zero);
    expect(restored.state.boards.map((board) => board.title), <String>[
      'Copy of Dream home',
      'Dream home',
    ]);
    await restored.close();
  });

  test('ignores invalid operations without corrupting state', () async {
    final preferences = await SharedPreferences.getInstance();
    final cubit = BuildBoardsCubit(preferences: preferences);
    await Future<void>.delayed(Duration.zero);
    cubit.addBuildBoard('Kitchen', 'remodel');

    cubit.renameBoard(cubit.state.boards.single.id, '   ');
    cubit.duplicateBoard('missing');
    cubit.reorderBoards(-1, 2);

    expect(cubit.state.boards.single.title, 'Kitchen');
    await cubit.close();
  });
}
