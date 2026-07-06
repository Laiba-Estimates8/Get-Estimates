class HomeownerProject {
  const HomeownerProject({
    required this.id,
    required this.title,
    required this.estimatedAmountPkr,
    required this.isOpen,
    required this.bidCount,
    required this.createdAt,
    required this.rawData,
  });

  final String id;
  final String title;
  final int estimatedAmountPkr;
  final bool isOpen;
  final int bidCount;
  final DateTime? createdAt;
  final Map<String, dynamic> rawData;
}
