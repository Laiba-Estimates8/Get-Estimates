import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';

abstract class FabricatorBidProjectsRepositoryContract {
  Stream<List<FabricatorBidProjectListing>> watchOpenBidListings();

  Future<FabricatorBidProjectContext> loadBidProjectContext(String projectId);

  Future<void> submitBid({
    required String projectId,
    required int customerBudget,
    required int quotationAmount,
    required String proposalText,
  });

  Stream<List<FabricatorSubmittedBidProject>> watchMySubmittedBids();

  Stream<List<FabricatorBidThreadSummary>> watchBidThreads();

  Future<FabricatorBidChatAccess> loadBidChatAccess({
    required String bidProjectId,
    required String vendorId,
    required String peerTitle,
  });

  Stream<List<BidChatMessage>> watchBidChatMessages({
    required String bidProjectId,
    required String vendorId,
  });

  Future<void> sendBidChatMessage({
    required String bidProjectId,
    required String vendorId,
    required String text,
    String messageType,
    String imageBase64,
    String imageMime,
  });

  Future<void> reportBidConversation({
    required String bidProjectId,
    required String homeownerId,
    required String reason,
  });

  Future<void> blockBidHomeowner(String homeownerId);
}
