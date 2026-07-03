import 'package:app/features/bid_projects/data/models/bid_project_listing_record.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';

extension BidProjectListingRecordMapper on BidProjectListingRecord {
  FabricatorBidProjectListing toDomain() {
    return FabricatorBidProjectListing(
      bidProjectId: projectId,
      vendorId: vendorId,
      title: title,
      customerName: customerName,
      daysLeftText: daysLeftText,
      windowsText: windowsText,
      sizeText: sizeText,
      tags: tags,
      budgetText: budgetText,
      customerBudgetPkr: customerBudgetPkr,
      postedAgoText: postedAgoText,
    );
  }
}
