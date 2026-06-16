import 'package:app/core/services/home_owner_ai_chat_client.dart';
import 'package:app/data/services/material_pricing_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

enum HomeOwnerEstimateCategory {
  mainGate,
  ceilings,
  railingsAndGrills,
}

class HomeOwnerEstimateAssistantResult {
  const HomeOwnerEstimateAssistantResult({
    required this.handled,
    this.reply,
  });

  final bool handled;
  final String? reply;
}

class _EstimateRequest {
  const _EstimateRequest({
    this.category,
    this.widthFt,
    this.heightFt,
    this.roomType,
  });

  final HomeOwnerEstimateCategory? category;
  final double? widthFt;
  final double? heightFt;
  final String? roomType;

  bool get hasDimensions =>
      widthFt != null && widthFt! > 0 && heightFt != null && heightFt! > 0;
}

class HomeOwnerAiEstimateAssistant {
  HomeOwnerAiEstimateAssistant._();

  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'en_PK',
    symbol: 'PKR ',
    decimalDigits: 0,
  );

  static Future<HomeOwnerEstimateAssistantResult> maybeHandle({
    required List<HomeOwnerAiChatMessage> history,
    required String userMessage,
  }) async {
    final allUserText = [
      ...history.where((m) => m.role == 'user').map((m) => m.content),
      userMessage,
    ].join(' \n ');

    final category = _detectCategory(allUserText);
    final looksLikeEstimate =
        category != null ||
        _containsEstimateIntent(allUserText) ||
        _containsDimensionHints(allUserText);
    if (!looksLikeEstimate) {
      return const HomeOwnerEstimateAssistantResult(handled: false);
    }

    final request = _extractRequest(allUserText, category);
    if (request.category == null) {
      final broadRoom = _extractRoomType(allUserText.toLowerCase());
      final reply = broadRoom == null
          ? 'I can calculate real estimates for Main Gate, Ceilings, and Railings & Grills. Tell me the category plus width and height in feet, for example: "ceiling 12 x 10 living room" or "main gate width 12 height 8".'
          : 'For ${_titleCase(broadRoom)} I need the item category first, because the app calculates by category. I can give a real estimate for ceilings, main gate, or railings & grills. Example: "living room ceiling 12 x 10".';
      return HomeOwnerEstimateAssistantResult(
        handled: true,
        reply: reply,
      );
    }

    if (request.category == HomeOwnerEstimateCategory.ceilings &&
        (request.roomType == null || request.roomType!.isEmpty)) {
      return const HomeOwnerEstimateAssistantResult(
        handled: true,
        reply:
            'Please tell me the ceiling room type too, like living room, bedroom, kitchen, drawing room, or bathroom.',
      );
    }

    if (!request.hasDimensions) {
      final label = _categoryLabel(request.category!);
      return HomeOwnerEstimateAssistantResult(
        handled: true,
        reply:
            'Please send the $label width and height in feet so I can calculate it. Example: "${_exampleFor(request.category!)}".',
      );
    }

    final pricingDoc = await _loadPricingDoc();
    final lineId = _lineIdFor(request.category!);
    final ratePerSqft = pricingDoc.rateFor(lineId);
    if (ratePerSqft <= 0) {
      return HomeOwnerEstimateAssistantResult(
        handled: true,
        reply:
            'I could not read the latest ${_categoryLabel(request.category!).toLowerCase()} pricing right now. Please try again in a moment.',
      );
    }

    final areaSqft = MaterialPricingDoc.rectAreaSqFtFromFeet(
      request.widthFt!,
      request.heightFt!,
    );
    final total = areaSqft * ratePerSqft;

    final roomLine = request.category == HomeOwnerEstimateCategory.ceilings
        ? '\nRoom type: ${_titleCase(request.roomType!)}'
        : '';
    return HomeOwnerEstimateAssistantResult(
      handled: true,
      reply:
          '${_categoryLabel(request.category!)} estimate:\nWidth: ${_formatFeet(request.widthFt!)} ft\nHeight: ${_formatFeet(request.heightFt!)} ft$roomLine\nArea: ${areaSqft.toStringAsFixed(areaSqft.truncateToDouble() == areaSqft ? 0 : 2)} sq ft\nRate: ${_currency.format(ratePerSqft)} per sq ft\nEstimated total: ${_currency.format(total)}\n\nThis uses the same app pricing source as the estimate flow. If you want, I can also help you refine it by design or material choice.',
    );
  }

  static Future<MaterialPricingDoc> _loadPricingDoc() async {
    final snap = await FirebaseFirestore.instance
        .collection('app_config')
        .doc('material_pricing')
        .get();
    return MaterialPricingDoc.fromFirestore(snap.data());
  }

  static bool _containsEstimateIntent(String text) {
    final lower = text.toLowerCase();
    return lower.contains('estimate') ||
        lower.contains('price') ||
        lower.contains('cost') ||
        lower.contains('quote') ||
        lower.contains('quotation') ||
        lower.contains('how much') ||
        lower.contains('design');
  }

  static bool _containsDimensionHints(String text) {
    final lower = text.toLowerCase();
    return RegExp(r'\b\d+(\.\d+)?\s*(x|by)\s*\d+(\.\d+)?\b').hasMatch(lower) ||
        lower.contains('width') ||
        lower.contains('height');
  }

  static HomeOwnerEstimateCategory? _detectCategory(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('main gate') || lower.contains('gate')) {
      return HomeOwnerEstimateCategory.mainGate;
    }
    if (lower.contains('ceiling') || lower.contains('ceilings')) {
      return HomeOwnerEstimateCategory.ceilings;
    }
    if (lower.contains('railing') ||
        lower.contains('railings') ||
        lower.contains('grill') ||
        lower.contains('grills') ||
        lower.contains('safety grill')) {
      return HomeOwnerEstimateCategory.railingsAndGrills;
    }
    return null;
  }

  static _EstimateRequest _extractRequest(
    String text,
    HomeOwnerEstimateCategory? category,
  ) {
    final lower = text.toLowerCase();
    final pair = _extractDimensionPair(lower);
    final width = _extractLabeledDimension(lower, 'width') ?? pair?.$1;
    final height = _extractLabeledDimension(lower, 'height') ?? pair?.$2;
    final roomType = category == HomeOwnerEstimateCategory.ceilings
        ? _extractRoomType(lower)
        : null;
    return _EstimateRequest(
      category: category,
      widthFt: width,
      heightFt: height,
      roomType: roomType,
    );
  }

  static (double, double)? _extractDimensionPair(String text) {
    final match = RegExp(
      r'(\d+(?:\.\d+)?)\s*(?:ft|feet|foot)?\s*(?:x|by)\s*(\d+(?:\.\d+)?)\s*(?:ft|feet|foot)?',
    ).firstMatch(text);
    if (match == null) return null;
    final first = double.tryParse(match.group(1)!);
    final second = double.tryParse(match.group(2)!);
    if (first == null || second == null) return null;
    return (first, second);
  }

  static double? _extractLabeledDimension(String text, String label) {
    final match = RegExp(
      '$label\\s*(?:is|=|:)?\\s*(\\d+(?:\\.\\d+)?)',
    ).firstMatch(text);
    if (match == null) return null;
    return double.tryParse(match.group(1)!);
  }

  static String? _extractRoomType(String text) {
    const roomTypes = <String>[
      'living room',
      'drawing room',
      'bedroom',
      'kitchen',
      'bathroom',
      'lounge',
      'hall',
      'dining room',
      'tv lounge',
    ];
    for (final roomType in roomTypes) {
      if (text.contains(roomType)) return roomType;
    }
    return null;
  }

  static String _lineIdFor(HomeOwnerEstimateCategory category) {
    switch (category) {
      case HomeOwnerEstimateCategory.mainGate:
        return 'main_gates.default';
      case HomeOwnerEstimateCategory.ceilings:
        return 'ceilings.default';
      case HomeOwnerEstimateCategory.railingsAndGrills:
        return 'railings_grills.default';
    }
  }

  static String _categoryLabel(HomeOwnerEstimateCategory category) {
    switch (category) {
      case HomeOwnerEstimateCategory.mainGate:
        return 'Main Gate';
      case HomeOwnerEstimateCategory.ceilings:
        return 'Ceilings';
      case HomeOwnerEstimateCategory.railingsAndGrills:
        return 'Railings & Grills';
    }
  }

  static String _exampleFor(HomeOwnerEstimateCategory category) {
    switch (category) {
      case HomeOwnerEstimateCategory.mainGate:
        return 'main gate 12 x 8';
      case HomeOwnerEstimateCategory.ceilings:
        return 'ceiling 12 x 10 living room';
      case HomeOwnerEstimateCategory.railingsAndGrills:
        return 'grill width 10 height 4';
    }
  }

  static String _formatFeet(double value) {
    return value.truncateToDouble() == value
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
  }

  static String _titleCase(String value) {
    return value
        .split(' ')
        .where((part) => part.trim().isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }
}
