import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';

class FabricatorProjectCardData {
  const FabricatorProjectCardData({
    required this.designId,
    required this.title,
    required this.status,
    required this.location,
    required this.windowsText,
    required this.budgetText,
    required this.estimatesText,
    required this.dateText,
    this.customerName,
    this.sizeText = '—',
    this.tags = const <String>[],
    this.postedAgoText,

    /// Customer budget in PKR from [bid_projects] (for **View Bid** / submit args).
    this.customerBudgetPkr = 0,
  });

  final String designId;
  final String title;
  final String status;
  final String location;
  final String windowsText;
  final String budgetText;
  final String estimatesText;
  final String dateText;

  /// Shown under title; falls back to [location] when null/empty.
  final String? customerName;
  final String sizeText;
  final List<String> tags;

  /// Footer “time” line; falls back to [dateText] when null.
  final String? postedAgoText;

  final int customerBudgetPkr;

  FabricatorProjectCardData copyWith({
    String? designId,
    String? title,
    String? status,
    String? location,
    String? windowsText,
    String? budgetText,
    String? estimatesText,
    String? dateText,
    String? customerName,
    String? sizeText,
    List<String>? tags,
    String? postedAgoText,
    int? customerBudgetPkr,
  }) {
    return FabricatorProjectCardData(
      designId: designId ?? this.designId,
      title: title ?? this.title,
      status: status ?? this.status,
      location: location ?? this.location,
      windowsText: windowsText ?? this.windowsText,
      budgetText: budgetText ?? this.budgetText,
      estimatesText: estimatesText ?? this.estimatesText,
      dateText: dateText ?? this.dateText,
      customerName: customerName ?? this.customerName,
      sizeText: sizeText ?? this.sizeText,
      tags: tags ?? this.tags,
      postedAgoText: postedAgoText ?? this.postedAgoText,
      customerBudgetPkr: customerBudgetPkr ?? this.customerBudgetPkr,
    );
  }
}

/// Merges Firestore-backed bid projects, local “Bid Now” queue, and saved designs.
List<FabricatorProjectCardData> buildFabricatorProjectFeed(
  List<SavedProject> savedProjects,
  List<FabricatorProjectCardData> submittedFromBid,
  List<FabricatorProjectCardData> firestoreBidProjects,
) {
  final mappedSaved = savedProjects.map((item) {
    return FabricatorProjectCardData(
      designId: item.designId,
      title: item.title,
      status: item.status,
      location: 'Saved Project',
      customerName: 'Saved estimate',
      windowsText: item.windowsText,
      sizeText: '—',
      tags: const ['Saved'],
      budgetText: 'PKR 120,000',
      estimatesText: '1 estimate',
      dateText: 'Today',
      postedAgoText: 'Just now',
    );
  }).toList();

  final backendIds = firestoreBidProjects.map((e) => e.designId).toSet();
  final mergedSubmitted = submittedFromBid
      .where((p) => !backendIds.contains(p.designId))
      .toList();

  return <FabricatorProjectCardData>[
    ...firestoreBidProjects,
    ...mergedSubmitted,
    ...mappedSaved,
  ];
}

/// Home "My Projects" preview: **Active** tab (won / in-progress).
bool isFabricatorProjectActive(FabricatorProjectCardData data) {
  final s = data.status.trim().toLowerCase();
  if (s.contains('rejected')) return false;
  if (s.contains('pending')) return false;
  if (s.contains('open')) return false;
  if (s.contains('close') || s.contains('closed')) return false;
  if (s.contains('accepted')) return true;
  if (s.contains('active')) return true;
  return false;
}
