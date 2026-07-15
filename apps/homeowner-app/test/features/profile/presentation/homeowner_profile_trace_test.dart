import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/logging/route_logging.dart';
import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile_data.dart';
import 'package:app/features/profile/domain/entities/fabricator_public_past_project.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:app/features/profile/presentation/pages/homeowner_edit_profile_page.dart';
import 'package:app/shared/presentation/bloc_observer/homeowner_app_bloc_observer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BlocObserver originalObserver;
  late List<Map<String, dynamic>> payloads;
  late HomeownerRouteLoggingCoordinator coordinator;

  setUp(() {
    originalObserver = Bloc.observer;
    Bloc.observer = HomeownerAppBlocObserver();
    coordinator = HomeownerRouteLoggingCoordinator.forTest();
    coordinator.debugResetState();
    payloads = <Map<String, dynamic>>[];
    HomeownerLogger.clearTrace();
    HomeownerLogger.testListener = (line) {
      payloads.add(_decodePayload(line));
    };
  });

  tearDown(() {
    Bloc.observer = originalObserver;
    HomeownerLogger.testListener = null;
    HomeownerLogger.clearTrace();
  });

  testWidgets(
    'keeps one trace id across route, ui action, cubit state, and repository events',
    (tester) async {
      const traceId = 'trace-profile-proof';
      final routeState = coordinator.startRoute(
        const RouteSettings(
          name: AppRouter.homeOwnerEditProfile,
          arguments: <String, Object?>{'traceId': traceId},
        ),
      );
      coordinator.completeRoute(routeState);

      final repository = _TraceProofProfileRepository();
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 690),
          minTextAdapt: true,
          splitScreenMode: true,
          child: MaterialApp(
            onGenerateRoute: (settings) {
              return MaterialPageRoute<void>(
                settings: settings,
                builder: (_) =>
                    HomeownerEditProfilePage(repository: repository),
              );
            },
            initialRoute: AppRouter.homeOwnerEditProfile,
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'Updated Trace User',
      );
      final saveButton = find.text('Save Changes');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pump();
      await tester.pumpAndSettle();

      final tracedPayloads = payloads
          .where((payload) {
            final metadata = Map<String, dynamic>.from(
              payload['metadata'] as Map<String, dynamic>,
            );
            return metadata['traceId'] == traceId;
          })
          .toList(growable: false);

      expect(
        tracedPayloads.any(
          (payload) => payload['event'] == 'route_navigate_start',
        ),
        isTrue,
      );
      expect(
        tracedPayloads.any(
          (payload) => payload['event'] == 'route_navigate_complete',
        ),
        isTrue,
      );
      expect(
        tracedPayloads.any((payload) => payload['event'] == 'ui_action'),
        isTrue,
      );
      expect(
        tracedPayloads.any(
          (payload) => payload['event'] == 'bloc_state_change',
        ),
        isTrue,
      );
      expect(
        tracedPayloads.any(
          (payload) => payload['event'] == 'repository_write_start',
        ),
        isTrue,
      );
      expect(
        tracedPayloads.any(
          (payload) => payload['event'] == 'repository_write_error',
        ),
        isTrue,
      );

      final uiActionPayload = tracedPayloads.firstWhere(
        (payload) => payload['event'] == 'ui_action',
      );
      final uiMetadata = Map<String, dynamic>.from(
        uiActionPayload['metadata'] as Map<String, dynamic>,
      );
      expect(uiMetadata['action'], 'profile_edit_save_tap');

      final repositoryPayload = tracedPayloads.firstWhere(
        (payload) => payload['event'] == 'repository_write_error',
      );
      final repositoryMetadata = Map<String, dynamic>.from(
        repositoryPayload['metadata'] as Map<String, dynamic>,
      );
      expect(repositoryMetadata['operation'], 'updateProfileName');
      expect(repository.lastUpdatedName, 'Updated Trace User');
    },
  );
}

class _TraceProofProfileRepository
    implements HomeownerProfileRepositoryContract {
  String? lastUpdatedName;

  @override
  Future<HomeownerProfileData?> fetchCurrentProfile() async {
    HomeownerLogger.repositoryLoadStart(
      feature: 'profile',
      route: AppRouter.homeOwnerEditProfile,
      operation: 'fetchCurrentProfile',
      traceId: HomeownerLogger.activeTraceId,
    );
    final profile = const HomeownerProfileData(
      name: 'Trace User',
      phoneNumber: '+92 300 0000000',
    );
    HomeownerLogger.repositoryLoadSuccess(
      feature: 'profile',
      route: AppRouter.homeOwnerEditProfile,
      operation: 'fetchCurrentProfile',
      durationMs: 0,
      traceId: HomeownerLogger.activeTraceId,
      fields: <String, Object?>{'hasDocument': true},
    );
    return profile;
  }

  @override
  Future<void> updateProfile({
    required String name,
    required String city,
    String? newProfileImageLocalPath,
  }) async {
    lastUpdatedName = name;
    HomeownerLogger.repositoryWriteStart(
      feature: 'profile',
      route: AppRouter.homeOwnerEditProfile,
      operation: 'updateProfileName',
      traceId: HomeownerLogger.activeTraceId,
    );
    final error = StateError('Trace proof forced repository write failure');
    HomeownerLogger.repositoryWriteError(
      feature: 'profile',
      route: AppRouter.homeOwnerEditProfile,
      operation: 'updateProfileName',
      durationMs: 0,
      traceId: HomeownerLogger.activeTraceId,
      error: error,
    );
    throw error;
  }

  @override
  Future<void> scheduleAccountDeletion() async {}

  @override
  Future<void> signOut() async {}

  @override
  Stream<HomeownerProfileData?> watchCurrentProfile() {
    return const Stream<HomeownerProfileData?>.empty();
  }

  @override
  Stream<FabricatorProfileData?> watchFabricatorProfile({
    required String vendorId,
    required String fallbackName,
    required String fallbackCompany,
    required String fallbackAvatarUrl,
  }) {
    return const Stream<FabricatorProfileData?>.empty();
  }

  @override
  Stream<List<FabricatorPublicPastProject>> watchFabricatorPastProjects(
    String vendorId,
  ) {
    return const Stream<List<FabricatorPublicPastProject>>.empty();
  }
}

Map<String, dynamic> _decodePayload(String line) {
  const prefix = '[HomeownerLog] ';
  final encoded = line.startsWith(prefix)
      ? line.substring(prefix.length)
      : line;
  return jsonDecode(encoded) as Map<String, dynamic>;
}
