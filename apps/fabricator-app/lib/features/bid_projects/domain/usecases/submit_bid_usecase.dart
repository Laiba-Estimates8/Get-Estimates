import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class SubmitBidUseCase {
  const SubmitBidUseCase(this._repository);

  final FabricatorBidProjectsRepositoryContract _repository;

  Future<void> call({
    required String projectId,
    required int customerBudget,
    required int quotationAmount,
    required String proposalText,
  }) {
    return _repository.submitBid(
      projectId: projectId,
      customerBudget: customerBudget,
      quotationAmount: quotationAmount,
      proposalText: proposalText,
    );
  }
}
