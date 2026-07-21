class FabricatorProfileCompletion {
  const FabricatorProfileCompletion({
    required this.hasAccount,
    required this.isVerified,
    required this.pastProjectsCount,
    required this.hasPaidSubscription,
  });

  static const int accountWeight = 10;
  static const int verificationWeight = 30;
  static const int pastProjectsWeight = 40;
  static const int subscriptionWeight = 20;
  static const int requiredPastProjects = 5;

  final bool hasAccount;
  final bool isVerified;
  final int pastProjectsCount;
  final bool hasPaidSubscription;

  int get accountPercentage => hasAccount ? accountWeight : 0;

  int get verificationPercentage => isVerified ? verificationWeight : 0;

  int get pastProjectsPercentage {
    final cappedCount = pastProjectsCount.clamp(0, requiredPastProjects);
    return ((cappedCount / requiredPastProjects) * pastProjectsWeight).round();
  }

  int get subscriptionPercentage =>
      hasPaidSubscription ? subscriptionWeight : 0;

  int get percentage =>
      accountPercentage +
      verificationPercentage +
      pastProjectsPercentage +
      subscriptionPercentage;

  double get ratio => percentage.clamp(0, 100) / 100;

  static bool isPaidSubscription(Map<String, dynamic>? subscription) {
    final status = (subscription?['status'] ?? '').toString().trim();
    return status.toLowerCase() == 'active';
  }
}
