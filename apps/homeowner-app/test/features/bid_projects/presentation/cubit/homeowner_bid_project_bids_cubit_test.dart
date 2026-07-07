import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/bid_projects/domain/usecases/accept_bid_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/reject_bid_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_bid_project_view_usecase.dart';
import 'package:app/features/bid_projects/presentation/cubit/homeowner_bid_project_bids_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HomeownerBidProjectBidsCubit', () {
    test('loads project view and emits success after accept', () async {
      final repository = _FakeHomeownerBidProjectsRepository();
      final cubit = HomeownerBidProjectBidsCubit(
        WatchBidProjectViewUseCase(repository),
        AcceptBidUseCase(repository),
        RejectBidUseCase(repository),
      );

      addTearDown(cubit.close);

      cubit.start('project-1');
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.view?.project.projectId, 'project-1');
      expect(cubit.state.view?.responses.length, 1);

      await cubit.acceptBid(
        bidProjectId: 'project-1',
        response: repository.response,
      );

      expect(repository.acceptedProjectId, 'project-1');
      expect(cubit.state.flashMessage, contains('accepted'));
    });

    test('emits success after reject', () async {
      final repository = _FakeHomeownerBidProjectsRepository();
      final cubit = HomeownerBidProjectBidsCubit(
        WatchBidProjectViewUseCase(repository),
        AcceptBidUseCase(repository),
        RejectBidUseCase(repository),
      );

      addTearDown(cubit.close);

      cubit.start('project-1');
      await Future<void>.delayed(Duration.zero);

      await cubit.rejectBid(
        bidProjectId: 'project-1',
        response: repository.response,
      );

      expect(repository.rejectedProjectId, 'project-1');
      expect(cubit.state.flashMessage, contains('rejected'));
    });
  });
}

class _FakeHomeownerBidProjectsRepository
    implements HomeownerBidProjectsRepositoryContract {
  String? acceptedProjectId;
  String? rejectedProjectId;

  late final HomeownerBidResponse response = HomeownerBidResponse(
    responseDocId: 'vendor-1',
    quotationAmount: 250000,
    vendorId: 'vendor-1',
    bidderName: 'Ali Fabricator',
    companyName: 'Ali Works',
    avatarUrl: '',
    customerBudget: 220000,
    quotedPriceLabel: 'PKR 250,000',
    customerBudgetLabel: 'PKR 220,000',
    differenceValue: 30000,
    differencePercent: 13.6,
    differenceText: '30,000 PKR (13.6%)',
    differenceColorValue: 0xFFC2410C,
    proposal: 'We can complete this in seven days.',
    submittedText: 'Submitted just now',
    submittedShortText: 'Just now',
    showVerifiedBadge: true,
    isRejected: false,
    createdAt: DateTime(2026, 6, 30, 10),
    rawData: const <String, dynamic>{},
  );

  @override
  Future<void> acceptBid({
    required String bidProjectId,
    required HomeownerBidResponse response,
  }) async {
    acceptedProjectId = bidProjectId;
  }

  @override
  Future<void> rejectBid({
    required String bidProjectId,
    required HomeownerBidResponse response,
  }) async {
    rejectedProjectId = bidProjectId;
  }

  @override
  Future<void> sendBidChatMessage({
    required String bidProjectId,
    required String vendorId,
    required String text,
    String messageType = 'text',
    String imageBase64 = '',
    String imageMime = '',
  }) async {}

  @override
  Stream<List<HomeownerBidChatMessage>> watchBidChatMessages({
    required String bidProjectId,
    required String vendorId,
  }) {
    return const Stream<List<HomeownerBidChatMessage>>.empty();
  }

  @override
  Stream<HomeownerBidChatContext?> watchBidChatContext({
    required String bidProjectId,
    required String vendorId,
  }) {
    return const Stream<HomeownerBidChatContext?>.empty();
  }

  @override
  Stream<String?> watchFabricatorAvatarUri(String vendorId) {
    return const Stream<String?>.empty();
  }

  @override
  Future<List<String>> loadSavedEstimateImageUrisForDesign({
    required String designId,
    String? homeownerId,
  }) async {
    return const <String>[];
  }

  @override
  Stream<HomeownerBidProjectView?> watchBidProjectView(String bidProjectId) {
    return Stream.value(
      HomeownerBidProjectView(
        project: HomeownerBidProject(
          projectId: 'project-1',
          homeownerId: 'homeowner-1',
          scope: 'main_gate',
          projectTitle: 'Main Gate',
          designId: 'gate-1',
          estimatedAmountPkr: 220000,
          status: 'Live',
          acceptedResponseId: '',
          projectData: const <String, dynamic>{},
        ),
        responses: [response],
      ),
    );
  }
}
