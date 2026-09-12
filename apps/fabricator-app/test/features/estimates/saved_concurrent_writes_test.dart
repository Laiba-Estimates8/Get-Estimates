import 'package:app/features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart';
import 'package:app/features/estimates/shared/data/datasources/saved_projects_local_datasource.dart';
import 'package:app/features/estimates/shared/data/models/saved_estimate_model.dart';
import 'package:app/features/estimates/shared/data/models/saved_project_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('concurrent saves and deletes preserve each estimate', () async {
    final source = SavedEstimatesLocalDataSource(currentUserId: () => 'owner');
    await source.loadState();
    await Future.wait([
      for (final id in ['a', 'b'])
        source.saveEstimate(
          SavedEstimateModel(designId: id, title: id, dateText: ''),
          triggerGlow: false,
        ),
    ]);
    expect(
      (await source.loadState()).estimates.map((e) => e.designId),
      unorderedEquals(['a', 'b']),
    );
    await Future.wait<Object?>([
      source.deleteEstimateByDesignId('a'),
      source.saveEstimate(
        const SavedEstimateModel(designId: 'c', title: 'c', dateText: ''),
        triggerGlow: false,
      ),
    ]);
    final reopened = SavedEstimatesLocalDataSource(
      currentUserId: () => 'owner',
    );
    expect(
      (await reopened.loadState()).estimates.map((e) => e.designId),
      unorderedEquals(['b', 'c']),
    );
    source.dispose();
    reopened.dispose();
  });
  test('concurrent project saves survive reopening', () async {
    final source = SavedProjectsLocalDataSource(currentUserId: () => 'owner');
    await Future.wait([
      for (final id in ['a', 'b'])
        source.saveProject(
          SavedProjectModel(
            designId: id,
            title: id,
            status: 'Saved',
            windowsText: '',
          ),
          triggerGlow: false,
        ),
    ]);
    final reopened = SavedProjectsLocalDataSource(currentUserId: () => 'owner');
    expect(
      (await reopened.loadState()).projects.map((e) => e.designId),
      unorderedEquals(['a', 'b']),
    );
    source.dispose();
    reopened.dispose();
  });
}
