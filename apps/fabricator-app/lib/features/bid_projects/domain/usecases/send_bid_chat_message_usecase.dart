import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class SendBidChatMessageUseCase {
  const SendBidChatMessageUseCase(this._repository);

  final FabricatorBidProjectsRepositoryContract _repository;

  Future<void> call({
    required String bidProjectId,
    required String vendorId,
    required String text,
    String messageType = 'text',
    String imageBase64 = '',
    String imageMime = '',
  }) {
    return _repository.sendBidChatMessage(
      bidProjectId: bidProjectId,
      vendorId: vendorId,
      text: text,
      messageType: messageType,
      imageBase64: imageBase64,
      imageMime: imageMime,
    );
  }
}
