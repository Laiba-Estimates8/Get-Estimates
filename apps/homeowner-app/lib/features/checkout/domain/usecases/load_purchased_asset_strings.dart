Future<List<String>> loadPurchasedAssetStrings({
  required String requestedUid,
  required String? Function() currentUid,
  required Future<List<String>> Function(String uid) load,
}) async {
  void checkSession() {
    if (requestedUid.isEmpty || currentUid() != requestedUid) {
      throw StateError('Sign in again to access purchased assets.');
    }
  }

  checkSession();
  final result = await load(requestedUid);
  checkSession();
  return List.unmodifiable(result);
}
