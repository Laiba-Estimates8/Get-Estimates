class MarketplaceBidService {
  MarketplaceBidService();

  Future<String> postBidProject({
    required String scope,
    required String projectTitle,
    required String designId,
    required int estimatedAmountByApp,
    required Map<String, dynamic> estimatePayload,
  }) async {
    throw UnsupportedError(
      'Marketplace listings can only be posted from the homeowner app.',
    );
  }
}
