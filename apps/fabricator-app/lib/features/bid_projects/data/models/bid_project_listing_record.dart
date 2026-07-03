class BidProjectListingRecord {
  const BidProjectListingRecord({
    required this.projectId,
    required this.vendorId,
    required this.title,
    required this.customerName,
    required this.daysLeftText,
    required this.windowsText,
    required this.sizeText,
    required this.tags,
    required this.budgetText,
    required this.customerBudgetPkr,
    required this.postedAgoText,
  });

  final String projectId;
  final String vendorId;
  final String title;
  final String customerName;
  final String daysLeftText;
  final String windowsText;
  final String sizeText;
  final List<String> tags;
  final String budgetText;
  final int customerBudgetPkr;
  final String postedAgoText;
}
