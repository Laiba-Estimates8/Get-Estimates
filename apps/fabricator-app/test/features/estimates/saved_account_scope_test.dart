import 'dart:async';
import 'package:app/features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart';
import 'package:app/features/estimates/shared/data/datasources/saved_projects_local_datasource.dart';
import 'package:app/features/estimates/shared/data/models/saved_estimate_model.dart';
import 'package:app/features/estimates/shared/data/models/saved_project_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'saved data stays with its owner across logout and account changes',
    () async {
      SharedPreferences.setMockInitialValues({
        'fabricator_saved_projects_v1': [
          '{"designId":"legacy-unowned","title":"Old"}',
        ],
      });
      String? uid = 'account-a';
      final sessions = StreamController<String?>.broadcast(sync: true);
      final projects = SavedProjectsLocalDataSource(
        currentUserId: () => uid,
        authChanges: sessions.stream,
      );
      final estimates = SavedEstimatesLocalDataSource(
        currentUserId: () => uid,
        authChanges: sessions.stream,
      );
      expect((await projects.loadState()).projects, isEmpty);
      await projects.saveProject(
        const SavedProjectModel(
          designId: 'one',
          title: 'A',
          status: 'Saved',
          windowsText: '',
        ),
        triggerGlow: false,
      );
      await estimates.saveEstimate(
        const SavedEstimateModel(designId: 'one', title: 'A', dateText: ''),
        triggerGlow: false,
      );
      for (final next in [null, 'account-b']) {
        uid = next;
        sessions.add(next);
        expect((await projects.loadState()).projects, isEmpty);
        expect((await estimates.loadState()).estimates, isEmpty);
      }
      uid = 'account-a';
      sessions.add(uid);
      expect((await projects.loadState()).projects.single.designId, 'one');
      expect((await estimates.loadState()).estimates.single.designId, 'one');
      projects.dispose();
      estimates.dispose();
      await sessions.close();
    },
  );
}
