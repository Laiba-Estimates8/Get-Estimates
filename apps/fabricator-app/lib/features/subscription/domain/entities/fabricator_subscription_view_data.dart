class FabricatorSubscriptionViewData {
  const FabricatorSubscriptionViewData({
    required this.uid,
    required this.subscription,
    required this.catalog,
    required this.paymentConfig,
    required this.paymentRequests,
    required this.accountName,
    this.isLocalCache = false,
  });

  final String uid;
  final Map<String, dynamic>? subscription;
  final Map<String, dynamic> catalog;
  final Map<String, dynamic> paymentConfig;
  final List<Map<String, dynamic>> paymentRequests;
  final String accountName;
  final bool isLocalCache;

  FabricatorSubscriptionViewData copyWith({
    String? uid,
    Map<String, dynamic>? subscription,
    bool clearSubscription = false,
    Map<String, dynamic>? catalog,
    Map<String, dynamic>? paymentConfig,
    List<Map<String, dynamic>>? paymentRequests,
    String? accountName,
    bool? isLocalCache,
  }) {
    return FabricatorSubscriptionViewData(
      uid: uid ?? this.uid,
      subscription: clearSubscription
          ? null
          : (subscription ?? this.subscription),
      catalog: catalog ?? this.catalog,
      paymentConfig: paymentConfig ?? this.paymentConfig,
      paymentRequests: paymentRequests ?? this.paymentRequests,
      accountName: accountName ?? this.accountName,
      isLocalCache: isLocalCache ?? this.isLocalCache,
    );
  }
}
