import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:app/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart'
    as feature;

/// One row on **Bid on Estimates** backed by [bid_projects] / Firestore.
class FabricatorOpenBidListing {
  const FabricatorOpenBidListing({
    required this.bidProjectId,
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

  final String bidProjectId;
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

class FabricatorBidProjectsRepository {
  FabricatorBidProjectsRepository._();

  static final FabricatorBidProjectsRepository instance =
      FabricatorBidProjectsRepository._();

  final FirestoreFabricatorBidProjectsRepository _repository =
      FirestoreFabricatorBidProjectsRepository.instance;

  Stream<List<FabricatorOpenBidListing>> watchOpenBidListings() {
    return _repository.watchOpenBidListings().map(
      (listings) => listings
          .map(
            (item) => FabricatorOpenBidListing(
              bidProjectId: item.bidProjectId,
              title: item.title,
              customerName: item.customerName,
              daysLeftText: item.daysLeftText,
              windowsText: item.windowsText,
              sizeText: item.sizeText,
              tags: item.tags,
              budgetText: item.budgetText,
              customerBudgetPkr: item.customerBudgetPkr,
              postedAgoText: item.postedAgoText,
            ),
          )
          .toList(growable: false),
    );
  }

  Stream<List<FabricatorProjectCardData>> watchMyBidProjectCards() {
    return _repository.watchMySubmittedBids().map(
      (projects) => projects
          .map(_toCardData)
          .toList(growable: false),
    );
  }

  FabricatorProjectCardData _toCardData(
    feature.FabricatorSubmittedBidProject project,
  ) {
    return FabricatorProjectCardData(
      designId: project.bidProjectId,
      title: project.title,
      status: project.status,
      location: project.location,
      customerName: project.customerName,
      windowsText: project.windowsText,
      sizeText: project.sizeText,
      tags: project.tags,
      budgetText: project.budgetText,
      estimatesText: project.estimatesText,
      dateText: project.dateText,
      postedAgoText: project.postedAgoText,
      customerBudgetPkr: project.customerBudgetPkr,
    );
  }
}
