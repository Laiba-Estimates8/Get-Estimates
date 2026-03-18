import 'package:flutter/foundation.dart';

class DesignWishlist {
  DesignWishlist._();

  static final DesignWishlist instance = DesignWishlist._();

  final ValueNotifier<Map<String, String>> _savedDesigns =
      ValueNotifier<Map<String, String>>({});

  ValueListenable<Map<String, String>> get savedDesignsListenable =>
      _savedDesigns;

  bool isSaved(String designId) => _savedDesigns.value.containsKey(designId);

  void toggle({
    required String designId,
    required String title,
  }) {
    final next = Map<String, String>.from(_savedDesigns.value);
    if (next.containsKey(designId)) {
      next.remove(designId);
    } else {
      next[designId] = title;
    }
    _savedDesigns.value = next;
  }
}
