import 'package:app/core/fabricator/saved_projects_store.dart';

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
    );
  }
}

const _baseProjects = <FabricatorProjectCardData>[
  FabricatorProjectCardData(
    designId: 'villa-windows-project',
    title: 'Villa Windows',
    status: 'Pending',
    location: 'DHA Phase 5, Karachi',
    customerName: 'Ahmed Khan',
    windowsText: '8 windows',
    sizeText: '1.5 × 2 m',
    tags: ['White', 'Sliding', 'Double Glazing'],
    budgetText: 'PKR 150,000',
    estimatesText: '2 estimates',
    dateText: 'Jan 15, 2024',
    postedAgoText: '2 hours ago',
  ),
  FabricatorProjectCardData(
    designId: 'office-building-glazing-project',
    title: 'Office Building Glazing',
    status: 'Accepted',
    location: 'Bahria Town, Lahore',
    customerName: 'Sara Malik',
    windowsText: '8 windows',
    sizeText: '2.4 × 3 m',
    tags: ['Curtain wall', 'Tempered', 'Commercial'],
    budgetText: 'PKR 125,000',
    estimatesText: '3 estimates',
    dateText: 'Feb 10, 2024',
    postedAgoText: '1 day ago',
  ),
  FabricatorProjectCardData(
    designId: 'apartment-windows-project',
    title: 'Apartment Windows',
    status: 'Rejected',
    location: 'Gulshan-e-Iqbal, Karachi',
    customerName: 'Omar Farooq',
    windowsText: '8 windows',
    sizeText: '1.2 × 1.5 m',
    tags: ['UPVC', 'Fixed'],
    budgetText: 'PKR 95,000',
    estimatesText: '1 estimate',
    dateText: 'Mar 5, 2024',
    postedAgoText: '5 days ago',
  ),
  FabricatorProjectCardData(
    designId: 'shopping-mall-project',
    title: 'Shopping Mall',
    status: 'Pending',
    location: 'Blue Area, Islamabad',
    customerName: 'Hassan Raza',
    windowsText: '12 windows',
    sizeText: '3 × 2.5 m',
    tags: ['Aluminum', 'Sliding', 'Tinted'],
    budgetText: 'PKR 230,000',
    estimatesText: '4 estimates',
    dateText: 'Mar 20, 2024',
    postedAgoText: '3 hours ago',
  ),
];

List<FabricatorProjectCardData> buildFabricatorProjectFeed(
  List<SavedProjectEntry> savedProjects,
  List<FabricatorProjectCardData> submittedFromBid,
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

  return <FabricatorProjectCardData>[
    ...mappedSaved,
    ...submittedFromBid,
    ..._baseProjects,
  ];
}

/// Home "My Projects" preview: same projects as My Projects → **Active** tab
/// (matches [FabricatorProjectsPage] filter for accepted / in-progress won work).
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
