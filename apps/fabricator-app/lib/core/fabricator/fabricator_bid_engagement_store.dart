import 'package:flutter/foundation.dart';

/// Set when the user taps **Bid Now** on Bid on Estimates. Used to reveal chat
/// on **My Projects** (Active & Pending only; Rejected never shows chat).
class FabricatorBidEngagementStore {
  FabricatorBidEngagementStore._();

  static final FabricatorBidEngagementStore instance =
      FabricatorBidEngagementStore._();

  final ValueNotifier<bool> bidNowTappedListenable = ValueNotifier<bool>(false);

  void markBidNowTapped() {
    if (bidNowTappedListenable.value) return;
    bidNowTappedListenable.value = true;
  }
}
