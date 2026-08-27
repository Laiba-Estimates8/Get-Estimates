abstract interface class ArchitectSubscriptionRepository {
  Stream<Map<String, dynamic>?> watchCurrentSubscription();
}
