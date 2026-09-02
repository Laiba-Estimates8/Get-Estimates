import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:flutter/foundation.dart';

/// Tracks estimates the fabricator bid on via **Bid on Estimates** → **Bid Now**.
/// Those rows disappear from the bid list and appear under **My Projects → Pending**;
/// when the customer accepts (`onCustomerAcceptedBid`), status moves to **Accepted**
/// (shown in **Active** tab).
class FabricatorSubmittedBidsStore {
  FabricatorSubmittedBidsStore._();

  static final FabricatorSubmittedBidsStore instance =
      FabricatorSubmittedBidsStore._();

  /// Design IDs for listings on Bid on Estimates hidden after **Bid Now**.
  static const openBidListingIdPrefix = 'fabricator-open-bid-';

  final ValueNotifier<Set<String>> _hiddenBidListingIds =
      ValueNotifier<Set<String>>({});

  final ValueNotifier<List<FabricatorProjectCardData>> _submittedProjects =
      ValueNotifier<List<FabricatorProjectCardData>>([]);

  ValueListenable<Set<String>> get hiddenBidListingIdsListenable =>
      _hiddenBidListingIds;

  ValueListenable<List<FabricatorProjectCardData>> get projectsListenable =>
      _submittedProjects;

  /// Call when the fabricator completes **Bid Now** for an open estimate listing.
  void recordBidNowSubmission({
    required String bidListingId,
    required FabricatorProjectCardData pendingProjectCard,
  }) {
    _hiddenBidListingIds.value = {..._hiddenBidListingIds.value, bidListingId};
    final list = List<FabricatorProjectCardData>.from(_submittedProjects.value);
    final idx = list.indexWhere(
      (p) => p.designId == pendingProjectCard.designId,
    );
    if (idx >= 0) {
      list[idx] = pendingProjectCard;
    } else {
      list.insert(0, pendingProjectCard);
    }
    _submittedProjects.value = list;
  }

  /// Call when the home owner accepts the bid (integrate with backend / FCM).
  void onCustomerAcceptedBid(String projectDesignId) {
    final list = List<FabricatorProjectCardData>.from(_submittedProjects.value);
    final idx = list.indexWhere((p) => p.designId == projectDesignId);
    if (idx < 0) return;
    list[idx] = list[idx].copyWith(
      status: 'Accepted',
      estimatesText: 'Bid accepted',
    );
    _submittedProjects.value = list;
  }

  static bool isOpenBidListing(String designId) =>
      designId.startsWith(openBidListingIdPrefix);
}
