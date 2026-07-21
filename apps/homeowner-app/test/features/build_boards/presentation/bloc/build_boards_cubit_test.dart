import 'package:app/features/build_boards/domain/entities/build_board.dart';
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
    cubit.updateBoardFolders(originalId, const [
      BuildBoardFolder(
        id: 'architecture',
        title: 'Front elevation',
        categoryKey: 'Architecture',
        savedEstimateDesignIds: ['estimate-1'],
        savedDesigns: [
          BuildBoardSavedDesign(
            designId: 'design-1',
            title: 'Ivory Villa',
            previewImageUrl: 'https://example.com/ivory.jpg',
            productId: 'product-1',
            routeArguments: {'flowKind': 'exteriorPlotAll'},
          ),
        ],
      ),
    ]);
    cubit.duplicateBoard(originalId);

    expect(cubit.state.boards, hasLength(2));
    expect(cubit.state.boards.first.title, 'Dream home');
    expect(cubit.state.boards.first.folders.single.title, 'Front elevation');
    expect(cubit.state.boards.last.title, 'Copy of Dream home');
    expect(
      cubit.state.boards.last.folders.single.savedEstimateDesignIds,
      isEmpty,
    );
    expect(cubit.state.boards.last.folders.single.savedDesigns, isEmpty);
    expect(
      cubit.state.boards.last.folders.single.id,
      isNot(cubit.state.boards.first.folders.single.id),
    );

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
    expect(
      restored.state.boards.last.folders.single.categoryKey,
      'Architecture',
    );
    expect(restored.state.boards.last.folders.single.savedEstimateDesignIds, [
      'estimate-1',
    ]);
    expect(
      restored.state.boards.last.folders.single.savedDesigns.single.designId,
      'design-1',
    );
    expect(
      restored
          .state
          .boards
          .last
          .folders
          .single
          .savedDesigns
          .single
          .routeArguments['flowKind'],
      'exteriorPlotAll',
    );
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

  test('reconciles estimate ids linked to saved board folders', () async {
    final preferences = await SharedPreferences.getInstance();
    final reconciled = <Set<String>>[];
    final cubit = BuildBoardsCubit(
      preferences: preferences,
      reconcileBoardEstimates: (ids) async => reconciled.add(ids),
    );
    await Future<void>.delayed(Duration.zero);
    cubit.addBuildBoard('My home', 'scratch');
    final boardId = cubit.state.boards.single.id;

    cubit.updateBoardFolders(boardId, const [
      BuildBoardFolder(
        id: 'main-gate',
        title: 'Main Gate',
        categoryKey: 'Main Gate',
        savedEstimateDesignIds: ['legacy-board-estimate'],
      ),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(reconciled.last, {'legacy-board-estimate'});
    await cubit.close();
  });
}
