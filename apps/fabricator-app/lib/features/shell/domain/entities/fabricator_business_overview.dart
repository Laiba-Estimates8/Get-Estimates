enum FabricatorOverviewPeriod { today, week, month, year }

enum FabricatorOverviewMetric { bids, jobs }

class FabricatorOverviewBucket {
  const FabricatorOverviewBucket(this.label, this.count);
  final String label;
  final int count;
}

class FabricatorBusinessOverview {
  const FabricatorBusinessOverview({
    this.buckets = const [],
    this.submittedBids = 0,
    this.activeJobs = 0,
    this.pendingBids = 0,
    this.otherBids = 0,
    this.undatedBids = 0,
  });
  final List<FabricatorOverviewBucket> buckets;
  final int submittedBids;
  final int activeJobs;
  final int pendingBids;
  final int otherBids;
  final int undatedBids;
  int get chartTotal => buckets.fold(0, (sum, bucket) => sum + bucket.count);
}
