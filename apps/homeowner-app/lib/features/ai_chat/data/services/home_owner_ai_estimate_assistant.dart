import 'package:app/features/ai_chat/data/services/home_owner_ai_chat_client.dart';
import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_data_source.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

enum HomeOwnerEstimateCategory { mainGate, ceilings, railingsAndGrills }

class HomeOwnerEstimateAssistantResult {
  const HomeOwnerEstimateAssistantResult({
    required this.handled,
    this.reply,
    this.designSuggestions = const <HomeOwnerAiDesignSuggestion>[],
  });

  final bool handled;
  final String? reply;
  final List<HomeOwnerAiDesignSuggestion> designSuggestions;
}

class HomeOwnerAiDesignSuggestion {
  const HomeOwnerAiDesignSuggestion({
    required this.designId,
    required this.title,
    required this.category,
    required this.subcategory,
    this.productId,
    this.imageUrl,
    this.fallbackImageUrl,
    this.description = '',
    this.galleryImageUrls = const <String>[],
    this.listedPricePkr,
    this.materialRatePerSqft,
  });

  final String designId;
  final String title;
  final String category;
  final String subcategory;
  final String? productId;
  final String? imageUrl;
  final String? fallbackImageUrl;
  final String description;
  final List<String> galleryImageUrls;
  final int? listedPricePkr;
  final double? materialRatePerSqft;

  Map<String, dynamic> toJson() => {
    'designId': designId,
    'title': title,
    'category': category,
    'subcategory': subcategory,
    if (productId != null && productId!.trim().isNotEmpty)
      'productId': productId,
    if (imageUrl != null && imageUrl!.trim().isNotEmpty) 'imageUrl': imageUrl,
    if (fallbackImageUrl != null && fallbackImageUrl!.trim().isNotEmpty)
      'fallbackImageUrl': fallbackImageUrl,
    if (description.trim().isNotEmpty) 'description': description,
    if (galleryImageUrls.isNotEmpty) 'galleryImageUrls': galleryImageUrls,
    if (listedPricePkr != null) 'listedPricePkr': listedPricePkr,
    if (materialRatePerSqft != null) 'materialRatePerSqft': materialRatePerSqft,
  };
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

class _CatalogMatch {
  const _CatalogMatch({
    required this.id,
    required this.title,
    required this.category,
    required this.subcategory,
    required this.description,
    required this.score,
    this.productId,
    this.imageUrl,
    this.fallbackImageUrl,
    this.galleryImageUrls = const <String>[],
    this.listedPricePkr,
    this.materialRatePerSqft,
    this.fromInspirationGallery = false,
  });

  final String id;
  final String title;
  final String category;
  final String subcategory;
  final String description;
  final int score;
  final String? productId;
  final String? imageUrl;
  final String? fallbackImageUrl;
  final List<String> galleryImageUrls;
  final int? listedPricePkr;
  final double? materialRatePerSqft;
  final bool fromInspirationGallery;

  bool get hasConcretePrice =>
      (listedPricePkr != null && listedPricePkr! > 0) ||
      (materialRatePerSqft != null && materialRatePerSqft! > 0);

  HomeOwnerAiDesignSuggestion toSuggestion() => HomeOwnerAiDesignSuggestion(
    designId: id.replaceFirst(RegExp(r'^(gallery|product):'), ''),
    title: title,
    category: category,
    subcategory: subcategory,
    productId: productId,
    imageUrl: imageUrl,
    fallbackImageUrl: fallbackImageUrl,
    description: description,
    galleryImageUrls: galleryImageUrls,
    listedPricePkr: listedPricePkr,
    materialRatePerSqft: materialRatePerSqft,
  );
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
    // Only carry a prior category into the calculator when this turn is
    // actually asking for an estimate or supplying dimensions. Otherwise a
    // follow-up such as "which material is used?" can repeat the last quote.
    final currentLooksLikeEstimate =
        _containsEstimateIntent(userMessage) ||
        _containsDimensionHints(userMessage);
    final looksLikeEstimate = currentLooksLikeEstimate;
    final currentAsksMaterialGuidance =
        _containsMaterialGuidanceIntent(userMessage);
    final looksLikeCatalogRequest =
        !currentAsksMaterialGuidance &&
        (_containsCatalogIntent(userMessage) ||
            (currentLooksLikeEstimate && _containsCatalogIntent(allUserText)));
    if (!looksLikeEstimate) {
      if (!looksLikeCatalogRequest) {
        return const HomeOwnerEstimateAssistantResult(handled: false);
      }
      return _maybeHandleCatalog(allUserText);
    }

    final request = _extractRequest(allUserText, category);
    if (request.category == null) {
      if (looksLikeCatalogRequest) {
        final catalogResult = await _maybeHandleCatalog(allUserText);
        if (catalogResult.handled) return catalogResult;
      }
      final broadRoom = _extractRoomType(allUserText.toLowerCase());
      final reply = broadRoom == null
          ? 'I can calculate real estimates for Main Gate, Ceilings, and Railings & Grills. Tell me the category plus width and height in feet, for example: "ceiling 12 x 10 living room" or "main gate width 12 height 8".'
          : 'For ${_titleCase(broadRoom)} I need the item category first, because the app calculates by category. I can give a real estimate for ceilings, main gate, or railings & grills. Example: "living room ceiling 12 x 10".';
      return HomeOwnerEstimateAssistantResult(handled: true, reply: reply);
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

  static Future<HomeOwnerEstimateAssistantResult> _maybeHandleCatalog(
    String text,
  ) async {
    if (_looksLikeAllCategoriesRequest(text)) {
      return _buildCategoryShowcaseReply();
    }

    final matches = await _searchCatalog(text);
    final lower = text.toLowerCase();
    final wantsPrice =
        _containsEstimateIntent(lower) ||
        lower.contains('how much') ||
        lower.contains('price') ||
        lower.contains('pricing') ||
        lower.contains('cost');
    final wantsIdeas =
        lower.contains('show') ||
        lower.contains('idea') ||
        lower.contains('ideas') ||
        lower.contains('design') ||
        lower.contains('designs') ||
        lower.contains('inspiration') ||
        lower.contains('gallery');

    if (matches.isEmpty) {
      if (!wantsPrice) {
        return const HomeOwnerEstimateAssistantResult(handled: false);
      }
      return const HomeOwnerEstimateAssistantResult(
        handled: true,
        reply:
            'I could not find a matching inspiration gallery design with stored PKR pricing yet. Please send the exact design title from your gallery, or I can calculate a real estimate for Main Gate, Ceilings, or Railings & Grills if you share dimensions in feet.',
      );
    }

    final top = matches.first;
    if (wantsPrice) {
      if (top.listedPricePkr != null && top.listedPricePkr! > 0) {
        final whereLine = _catalogWhereLine(top);
        return HomeOwnerEstimateAssistantResult(
          handled: true,
          reply:
              'I found a matching ${top.fromInspirationGallery ? 'inspiration design' : 'product'} in the app:\nTitle: ${top.title}$whereLine\nListed price: ${_currency.format(top.listedPricePkr)}\n\nIf you want, send another design name and I will check that one too.',
          designSuggestions: [top.toSuggestion()],
        );
      }
      if (top.materialRatePerSqft != null && top.materialRatePerSqft! > 0) {
        final whereLine = _catalogWhereLine(top);
        return HomeOwnerEstimateAssistantResult(
          handled: true,
          reply:
              'I found a matching ${top.fromInspirationGallery ? 'inspiration design' : 'product'} in the app:\nTitle: ${top.title}$whereLine\nMaterial rate: ${_currency.format(top.materialRatePerSqft)} per sq ft\n\nTo turn that into a full estimate, send width x height in feet or open the design and continue from the estimate flow.',
          designSuggestions: [top.toSuggestion()],
        );
      }
      final suggestions = matches.take(3).map((m) => '• ${m.title}').join('\n');
      return HomeOwnerEstimateAssistantResult(
        handled: true,
        reply:
            'I found matching inspiration designs, but this one does not have a stored PKR price yet:\n$suggestions\n\nTell me the exact design title you want, and I will use any available listed price or material rate from the app.',
        designSuggestions: matches
            .take(3)
            .map((m) => m.toSuggestion())
            .toList(),
      );
    }

    if (wantsIdeas) {
      final lines = matches
          .take(3)
          .map((m) {
            final category = _catalogCategoryLabel(m);
            final suffix = m.listedPricePkr != null && m.listedPricePkr! > 0
                ? ' · ${_currency.format(m.listedPricePkr)}'
                : '';
            return '• ${m.title}${category.isEmpty ? '' : ' — $category'}$suffix';
          })
          .join('\n');
      return HomeOwnerEstimateAssistantResult(
        handled: true,
        reply:
            'Here are matching inspiration gallery designs from the app:\n$lines\n\nIf you want pricing, send the exact design name and I will check whether that item has a listed PKR price or a material rate saved.',
        designSuggestions: matches
            .take(3)
            .map((m) => m.toSuggestion())
            .toList(),
      );
    }

    return const HomeOwnerEstimateAssistantResult(handled: false);
  }

  static Future<HomeOwnerEstimateAssistantResult>
  _buildCategoryShowcaseReply() async {
    final sources = await fetchActiveInspirationSources();
    final productDocsById = <String, Map<String, dynamic>>{
      for (final doc in sources.productDocs) doc.id: doc.data(),
    };
    final grouped = <String, _CatalogMatch>{};

    for (final doc in sources.galleryDocs) {
      final data = doc.data();
      final category = (data['category'] ?? '').toString().trim();
      final subcategory = (data['subCategory'] ?? '').toString().trim();
      final title = _catalogTitle(data, fallback: '');
      if (category.isEmpty || title.isEmpty) continue;
      final linkedProductId = (data['productId'] ?? '').toString().trim();
      final linkedProduct = productDocsById[linkedProductId];
      final candidate = _CatalogMatch(
        id: 'gallery:${doc.id}',
        title: title,
        category: category,
        subcategory: subcategory,
        description: (data['description'] ?? '').toString().trim(),
        productId: linkedProductId.isEmpty ? null : linkedProductId,
        imageUrl: _resolvePrimaryImageUrl(data, linkedProduct),
        fallbackImageUrl: _resolveFallbackImageUrl(data, linkedProduct),
        galleryImageUrls: _resolveGalleryImageUrls(data, linkedProduct),
        listedPricePkr: _listedPricePkrFromData(linkedProduct ?? data),
        materialRatePerSqft: _materialRatePerSqftFromData(
          linkedProduct ?? data,
        ),
        score: 1,
        fromInspirationGallery: true,
      );
      final key = category.toLowerCase();
      final existing = grouped[key];
      if (existing == null ||
          (candidate.hasConcretePrice && !existing.hasConcretePrice) ||
          candidate.title.length < existing.title.length) {
        grouped[key] = candidate;
      }
    }

    if (grouped.isEmpty) {
      return const HomeOwnerEstimateAssistantResult(
        handled: true,
        reply:
            'I can guide users through inspiration designs by category, but I could not load the gallery catalog right now. Please try again in a moment.',
      );
    }

    final categories = grouped.values.toList()
      ..sort((a, b) => a.category.compareTo(b.category));
    final lines = categories
        .take(6)
        .map((item) {
          final pricing =
              item.listedPricePkr != null && item.listedPricePkr! > 0
              ? ' · ${_currency.format(item.listedPricePkr)}'
              : item.materialRatePerSqft != null &&
                    item.materialRatePerSqft! > 0
              ? ' · ${_currency.format(item.materialRatePerSqft)} / sq ft'
              : '';
          return '• ${_titleCase(item.category)}: ${item.title}$pricing';
        })
        .join('\n');

    return HomeOwnerEstimateAssistantResult(
      handled: true,
      reply:
          'Here are sample inspiration designs across categories in the app:\n$lines\n\nUsers can pick a design, then I can help with the next estimate step. For listed-price items I can return the saved PKR amount, and for supported estimate categories like Main Gate, Ceilings, and Railings & Grills I can calculate from width and height in feet.',
      designSuggestions: categories
          .take(6)
          .map((item) => item.toSuggestion())
          .toList(),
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
        lower.contains('how much');
  }

  static bool _containsCatalogIntent(String text) {
    final lower = text.toLowerCase();
    return lower.contains('inspiration') ||
        lower.contains('gallery') ||
        lower.contains('category') ||
        lower.contains('categories') ||
        lower.contains('design') ||
        lower.contains('designs') ||
        lower.contains('idea') ||
        lower.contains('ideas') ||
        lower.contains('sofa') ||
        lower.contains('couch') ||
        lower.contains('wardrobe') ||
        lower.contains('door') ||
        lower.contains('window') ||
        lower.contains('panel') ||
        lower.contains('grill') ||
        lower.contains('gate') ||
        lower.contains('ceiling') ||
        lower.contains('kitchen') ||
        lower.contains('bedroom') ||
        lower.contains('living room');
  }

  static bool _containsMaterialGuidanceIntent(String text) {
    final lower = text.toLowerCase();
    return lower.contains('material') ||
        lower.contains('which type') ||
        lower.contains('types used') ||
        lower.contains('konsa material') ||
        lower.contains('kaunsa material') ||
        lower.contains('best material');
  }

  static bool _looksLikeAllCategoriesRequest(String text) {
    final lower = text.toLowerCase();
    return (lower.contains('every category') ||
            lower.contains('all categories') ||
            lower.contains('each category') ||
            lower.contains('show categories') ||
            lower.contains('which categories')) &&
        (lower.contains('design') ||
            lower.contains('designs') ||
            lower.contains('inspiration') ||
            lower.contains('gallery') ||
            lower.contains('show'));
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

  static Future<List<_CatalogMatch>> _searchCatalog(String query) async {
    final sources = await fetchActiveInspirationSources();
    final productDocsById = <String, Map<String, dynamic>>{
      for (final doc in sources.productDocs) doc.id: doc.data(),
    };

    final matches = <_CatalogMatch>[];
    for (final doc in sources.galleryDocs) {
      final data = doc.data();
      final score = _catalogScore(query, data);
      if (score <= 0) continue;
      final linkedProductId = (data['productId'] ?? '').toString().trim();
      final linkedProduct = productDocsById[linkedProductId];
      matches.add(
        _CatalogMatch(
          id: 'gallery:${doc.id}',
          title: _catalogTitle(data, fallback: 'Design ${doc.id}'),
          category: (data['category'] ?? '').toString().trim(),
          subcategory: (data['subCategory'] ?? '').toString().trim(),
          description: (data['description'] ?? '').toString().trim(),
          productId: linkedProductId.isEmpty ? null : linkedProductId,
          imageUrl: _resolvePrimaryImageUrl(data, linkedProduct),
          fallbackImageUrl: _resolveFallbackImageUrl(data, linkedProduct),
          galleryImageUrls: _resolveGalleryImageUrls(data, linkedProduct),
          listedPricePkr: _listedPricePkrFromData(linkedProduct ?? data),
          materialRatePerSqft: _materialRatePerSqftFromData(
            linkedProduct ?? data,
          ),
          score: score + 6,
          fromInspirationGallery: true,
        ),
      );
    }

    for (final doc in sources.productDocs) {
      final data = doc.data();
      final score = _catalogScore(query, data);
      if (score <= 0) continue;
      matches.add(
        _CatalogMatch(
          id: 'product:${doc.id}',
          title: _catalogTitle(data, fallback: 'Product ${doc.id}'),
          category: (data['category'] ?? '').toString().trim(),
          subcategory: (data['subCategory'] ?? '').toString().trim(),
          description: (data['description'] ?? '').toString().trim(),
          productId: doc.id,
          imageUrl: _resolvePrimaryImageUrl(data, null),
          fallbackImageUrl: _resolveFallbackImageUrl(data, null),
          galleryImageUrls: _resolveGalleryImageUrls(data, null),
          listedPricePkr: _listedPricePkrFromData(data),
          materialRatePerSqft: _materialRatePerSqftFromData(data),
          score: score,
        ),
      );
    }

    final deduped = <String, _CatalogMatch>{};
    for (final match in matches) {
      final key = (match.productId ?? match.title).toLowerCase().trim();
      final existing = deduped[key];
      if (existing == null ||
          match.score > existing.score ||
          (match.hasConcretePrice && !existing.hasConcretePrice) ||
          (match.fromInspirationGallery && !existing.fromInspirationGallery)) {
        deduped[key] = match;
      }
    }

    final out = deduped.values.toList()
      ..sort((a, b) {
        final scoreCmp = b.score.compareTo(a.score);
        if (scoreCmp != 0) return scoreCmp;
        if (a.hasConcretePrice != b.hasConcretePrice) {
          return a.hasConcretePrice ? -1 : 1;
        }
        return a.title.compareTo(b.title);
      });
    return out;
  }

  static int _catalogScore(String query, Map<String, dynamic> data) {
    final title = _catalogTitle(data).toLowerCase();
    final category = (data['category'] ?? '').toString().toLowerCase();
    final subcategory = (data['subCategory'] ?? '').toString().toLowerCase();
    final description = (data['description'] ?? '').toString().toLowerCase();
    final tags = _stringListFrom(
      data['tags'],
    ).map((e) => e.toLowerCase()).toList();
    final tokens = _catalogTokens(query);
    if (tokens.isEmpty) return 0;

    var score = 0;
    final normalizedQuery = query.toLowerCase().trim();
    if (normalizedQuery.isNotEmpty && title.contains(normalizedQuery)) {
      score += 60;
    }
    for (final token in tokens) {
      if (title.contains(token)) score += 18;
      if (subcategory.contains(token)) score += 12;
      if (category.contains(token)) score += 10;
      if (description.contains(token)) score += 4;
      if (tags.any((t) => t.contains(token))) score += 8;
    }
    return score >= 18 ? score : 0;
  }

  static List<String> _catalogTokens(String text) {
    const stopWords = <String>{
      'a',
      'an',
      'and',
      'for',
      'from',
      'get',
      'give',
      'how',
      'i',
      'ideas',
      'in',
      'is',
      'me',
      'my',
      'of',
      'on',
      'or',
      'price',
      'pricing',
      'show',
      'the',
      'to',
      'want',
      'with',
    };
    return text
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .map((part) => part.trim())
        .where((part) => part.length >= 3 && !stopWords.contains(part))
        .toList();
  }

  static List<String> _stringListFrom(dynamic raw) {
    if (raw is! List) return const <String>[];
    return raw
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static String _catalogTitle(
    Map<String, dynamic> data, {
    String fallback = '',
  }) {
    final title = (data['title'] ?? data['name'] ?? '').toString().trim();
    return title.isEmpty ? fallback : title;
  }

  static int? _listedPricePkrFromData(Map<String, dynamic>? data) {
    if (data == null) return null;
    final raw = data['price'];
    if (raw is num && raw >= 0) return raw.round();
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return null;
      final asInt = int.tryParse(trimmed);
      if (asInt != null && asInt >= 0) return asInt;
      final asDouble = double.tryParse(trimmed);
      if (asDouble != null && asDouble >= 0) return asDouble.round();
    }
    return null;
  }

  static double? _materialRatePerSqftFromData(Map<String, dynamic>? data) {
    if (data == null) return null;
    final rawMap = data['materialPricesByPillar'];
    if (rawMap is Map) {
      for (final entry in rawMap.values) {
        if (entry is num && entry > 0) return entry.toDouble();
        if (entry is String) {
          final parsed = double.tryParse(entry.trim());
          if (parsed != null && parsed > 0) return parsed;
        }
      }
    }
    final legacy = data['materialPricePerSqft'];
    if (legacy is num && legacy > 0) return legacy.toDouble();
    if (legacy is String) {
      final parsed = double.tryParse(legacy.trim());
      if (parsed != null && parsed > 0) return parsed;
    }
    return null;
  }

  static String _catalogCategoryLabel(_CatalogMatch match) {
    final category = match.category.trim();
    final subcategory = match.subcategory.trim();
    if (category.isEmpty && subcategory.isEmpty) return '';
    if (category.isEmpty) return _titleCase(subcategory);
    if (subcategory.isEmpty) return _titleCase(category);
    return '${_titleCase(category)} / ${_titleCase(subcategory)}';
  }

  static String _catalogWhereLine(_CatalogMatch match) {
    final category = _catalogCategoryLabel(match);
    if (category.isEmpty) return '';
    return '\nCategory: $category';
  }

  static String? _resolvePrimaryImageUrl(
    Map<String, dynamic> data,
    Map<String, dynamic>? linkedProduct,
  ) {
    for (final raw in [
      data['thumbnailUrl'],
      data['imageUrl'],
      if (linkedProduct != null) linkedProduct['imageUrl'],
    ]) {
      final text = (raw ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
    final gallery = _resolveGalleryImageUrls(data, linkedProduct);
    return gallery.isNotEmpty ? gallery.first : null;
  }

  static String? _resolveFallbackImageUrl(
    Map<String, dynamic> data,
    Map<String, dynamic>? linkedProduct,
  ) {
    final gallery = _resolveGalleryImageUrls(data, linkedProduct);
    if (gallery.isEmpty) return null;
    final primary = _resolvePrimaryImageUrl(data, linkedProduct);
    if (primary == null || primary == gallery.first) return null;
    return gallery.first;
  }

  static List<String> _resolveGalleryImageUrls(
    Map<String, dynamic> data,
    Map<String, dynamic>? linkedProduct,
  ) {
    final out = <String>[];

    void add(dynamic raw) {
      final text = (raw ?? '').toString().trim();
      if (text.isNotEmpty && !out.contains(text)) out.add(text);
    }

    void addFrom(dynamic raw) {
      if (raw is! List) return;
      for (final item in raw) {
        add(item);
      }
    }

    addFrom(data['imageUrls']);
    addFrom(data['galleryImageUrls']);
    add(data['imageUrl']);
    add(data['thumbnailUrl']);

    if (linkedProduct != null) {
      addFrom(linkedProduct['imageUrls']);
      addFrom(linkedProduct['galleryImageUrls']);
      add(linkedProduct['imageUrl']);
      add(linkedProduct['thumbnailUrl']);
    }

    return out;
  }
}
