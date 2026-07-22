class SavedEstimatePersistencePolicy {
  const SavedEstimatePersistencePolicy._();

  static bool isBoardOnly({
    required String designId,
    Map<String, dynamic>? detailPayload,
  }) {
    return detailPayload?['boardEstimateMode'] == true ||
        designId.startsWith('board-estimate-');
  }

  static bool shouldSyncToCloud({
    required bool isSignedInUser,
    required String designId,
    Map<String, dynamic>? detailPayload,
  }) {
    return isSignedInUser &&
        !isBoardOnly(designId: designId, detailPayload: detailPayload);
  }
}
