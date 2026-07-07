import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';

abstract class HomeownerBidProjectsRepositoryContract {
  Stream<HomeownerBidProjectView?> watchBidProjectView(String bidProjectId);

  Future<void> acceptBid({
    required String bidProjectId,
    required HomeownerBidResponse response,
  });

  Future<void> rejectBid({
    required String bidProjectId,
    required HomeownerBidResponse response,
  });

  Stream<List<HomeownerBidChatMessage>> watchBidChatMessages({
    required String bidProjectId,
    required String vendorId,
  });

  Stream<HomeownerBidChatContext?> watchBidChatContext({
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

  Stream<String?> watchFabricatorAvatarUri(String vendorId);

  Future<List<String>> loadSavedEstimateImageUrisForDesign({
    required String designId,
    String? homeownerId,
  });
}
