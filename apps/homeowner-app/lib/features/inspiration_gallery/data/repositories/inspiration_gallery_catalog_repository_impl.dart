import 'dart:async' show unawaited;

import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_data_source.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/local_models/homeowner_inspiration_gallery_local_model.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_session_repository.dart';
import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_presentation_support.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_catalog_repository.dart';
import 'package:app/features/inspiration_gallery/domain/support/inspiration_user_visible_tags.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class InspirationGalleryCatalogRepositoryImpl
    implements InspirationGalleryCatalogRepository {
  InspirationGalleryCatalogRepositoryImpl({required this._localDatasource});

  static const Duration cacheStaleAfter = Duration(hours: 6);

  final InspirationGalleryLocalDatasource _localDatasource;
  Future<void>? _refreshInFlight;
  Future<void>? _completeRefreshInFlight;

  @override
  Stream<List<InspirationGalleryItem>> watchGalleryItems() {
    return _localDatasource.watchAllItems().map((rows) {
      final items = _buildBrowseItems(
        rows.map((row) => row.toEntity()).toList(growable: false),
      );
      InspirationRepository.replaceAll(
        items
            .where((item) => !item.isArchitecture)
            .map(_toCompatibilityProduct)
            .toList(growable: false),
      );
      return items;
    });
  }

  @override
  Future<List<InspirationGalleryItem>> getCachedGalleryItems() async {
    final rows = await _localDatasource.listAllItems();
    final items = _buildBrowseItems(
      rows.map((row) => row.toEntity()).toList(growable: false),
    );
    InspirationRepository.replaceAll(
      items
          .where((item) => !item.isArchitecture)
          .map(_toCompatibilityProduct)
          .toList(growable: false),
    );
    return items;
  }

  @override
  Future<void> refreshGalleryItems({bool forceRefresh = false}) async {
    final existing = _refreshInFlight;
    if (existing != null) {
      await existing;
      return;
    }

    final refresh = _refreshGalleryItems(forceRefresh: forceRefresh);
    _refreshInFlight = refresh;
    try {
      await refresh;
    } finally {
      if (identical(_refreshInFlight, refresh)) {
        _refreshInFlight = null;
      }
    }
  }

  Future<void> _refreshGalleryItems({required bool forceRefresh}) async {
    if (forceRefresh) {
      await _refreshCompleteCatalog(forceRefresh: true);
      return;
    }

    final latestCachedAt = await _localDatasource.latestCachedAt();
    if (latestCachedAt != null) {
      final cacheAge = DateTime.now().difference(latestCachedAt);
      if (cacheAge <= cacheStaleAfter) {
        return;
      }

      // Keep the complete cached catalog visible until its replacement is
      // ready. Replacing it with the small preview makes category products
      // disappear and reappear while a gallery page is already open.
      await _refreshCompleteCatalog(forceRefresh: false);
      return;
    }

    final previewDocs = await fetchActiveInspirationGalleryPreviewDocuments();
    await _replaceCachedSources((
      galleryDocs: previewDocs,
      productDocs: const <QueryDocumentSnapshot<Map<String, dynamic>>>[],
    ));

    unawaited(
      _refreshCompleteCatalog(forceRefresh: false).catchError((_) {
        // The preview remains usable when background completion is unavailable.
      }),
    );
  }

  Future<void> _refreshCompleteCatalog({required bool forceRefresh}) async {
    final existing = _completeRefreshInFlight;
    if (existing != null) {
      await existing;
      return;
    }

    final refresh = () async {
      final sources = await fetchActiveInspirationSources(
        forceRefresh: forceRefresh,
      );
      await _replaceCachedSources(sources);
    }();
    _completeRefreshInFlight = refresh;
    try {
      await refresh;
    } finally {
      if (identical(_completeRefreshInFlight, refresh)) {
        _completeRefreshInFlight = null;
      }
    }
  }

  Future<void> _replaceCachedSources(
    ActiveInspirationFirestoreSources sources,
  ) async {
    final cachedAt = DateTime.now();
    final models = <HomeownerInspirationGalleryLocalModel>[
      ...sources.galleryDocs.map(
        (doc) => _mapRemoteDoc(
          doc: doc,
          sourceCollection: 'inspiration_gallery',
          localId: doc.id,
          fallbackLabel: 'Design',
          productIdFromDoc: (data) =>
              (data['productId'] ?? '').toString().trim(),
          cachedAt: cachedAt,
        ),
      ),
      ...sources.productDocs.map(
        (doc) => _mapRemoteDoc(
          doc: doc,
          sourceCollection: 'products',
          localId: 'product:${doc.id}',
          fallbackLabel: 'Product',
          productIdFromDoc: (_) => doc.id,
          cachedAt: cachedAt,
        ),
      ),
    ];
    await _localDatasource.replaceAll(models);
    final items = _buildBrowseItems(
      models.map((model) => model.toEntity()).toList(growable: false),
    );
    InspirationRepository.replaceAll(
      items
          .where((item) => !item.isArchitecture)
          .map(_toCompatibilityProduct)
          .toList(growable: false),
    );
  }

  @override
  Future<bool> isCacheStale() async {
    final latest = await _localDatasource.latestCachedAt();
    if (latest == null) return true;
    return DateTime.now().difference(latest) > cacheStaleAfter;
  }

  @override
  Future<InspirationGalleryItem?> findCachedItemById(String localId) async {
    final row = await _localDatasource.findByLocalId(localId);
    return row?.toEntity();
  }

  @override
  Future<InspirationGalleryItem?> findCachedItemByProductId(
    String productId,
  ) async {
    final row = await _localDatasource.findByProductId(productId);
    return row?.toEntity();
  }

  @override
  Future<Map<String, dynamic>?> findCachedSourcePayloadByDesignId(
    String designId,
  ) async {
    final row = await _localDatasource.findByLocalId(designId);
    return row?.sourcePayload;
  }

  @override
  Future<Map<String, dynamic>?> findCachedSourcePayloadByProductId(
    String productId,
  ) async {
    final row = await _localDatasource.findByProductId(productId);
    return row?.sourcePayload;
  }

  List<InspirationGalleryItem> _buildBrowseItems(
    List<InspirationGalleryItem> sourceRows,
  ) {
    final galleryItems = sourceRows
        .where((item) => item.isGallerySource)
        .toList();
    final seenProductIds = galleryItems
        .map((item) => item.productId?.trim() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
    final productItems = sourceRows
        .where((item) => item.isProductSource)
        .where((item) => !seenProductIds.contains(item.productId?.trim() ?? ''))
        .toList();
    return interleaveInspirationCategoryItems(
      <InspirationGalleryItem>[...galleryItems, ...productItems],
      (item) =>
          item.categoryId.trim().isNotEmpty ? item.categoryId : item.category,
    );
  }

  HomeownerInspirationGalleryLocalModel _mapRemoteDoc({
    required QueryDocumentSnapshot<Map<String, dynamic>> doc,
    required String sourceCollection,
    required String localId,
    required String fallbackLabel,
    required String Function(Map<String, dynamic> data) productIdFromDoc,
    required DateTime cachedAt,
  }) {
    final data = doc.data();
    final sourcePayload = _lightweightSourcePayload(data);
    final galleryImageUrls = collectInspirationGalleryImageUris(sourcePayload);
    final hero = InspirationRepository.heroAndFallbackForGalleryTile(
      sourcePayload,
      galleryImageUrls,
    );
    final title = (data['title'] ?? data['name'] ?? '').toString().trim();
    final category = (data['category'] ?? '').toString().trim();
    final categoryId = InspirationRepository.normalizeCategoryId(data);
    final subCategory = (data['subCategory'] ?? '').toString().trim();
    final subCategoryId = InspirationRepository.normalizeSubCategoryId(
      data,
      categoryId,
    );
    final allTags = InspirationRepository.mergeTagsForSearch(
      data,
      categoryId: categoryId,
      subCategoryId: subCategoryId,
    );
    final productId = productIdFromDoc(data).trim();
    return HomeownerInspirationGalleryLocalModel(
      localId: localId,
      sourceCollection: sourceCollection,
      sourceDocumentId: doc.id,
      title: title.isEmpty
          ? '$fallbackLabel ${doc.id.length >= 6 ? doc.id.substring(0, 6) : doc.id}'
          : title,
      tag: _extractPrimaryTag(
        data,
        InspirationRepository.readStringList(data['displayTags']),
      ),
      allTags: allTags,
      displayTags: inspirationUserVisibleTags(
        InspirationRepository.readStringList(data['displayTags']),
      ),
      description: (data['descriptionText'] ?? data['description'] ?? '')
          .toString()
          .trim(),
      category: category,
      categoryId: categoryId,
      subCategory: subCategory,
      subCategoryId: subCategoryId,
      heroImageUrl: hero.displayUri.trim().isEmpty
          ? null
          : hero.displayUri.trim(),
      fallbackImageUrl: hero.fallbackUri.trim().isEmpty
          ? null
          : hero.fallbackUri.trim(),
      galleryImageUrls: galleryImageUrls,
      architectureImageKinds: InspirationRepository.readStringList(
        sourcePayload['architectureImageKinds'],
      ),
      architectureLayoutLocked: InspirationRepository.readBoolList(
        sourcePayload['architectureLayoutLocked'],
      ),
      productId: productId.isEmpty ? null : productId,
      aspectRatio: _initialAspectRatioFromData(data),
      isArchitecture: inspirationRowIsArchitectureCategory(
        categoryId: categoryId,
        allTags: allTags,
      ),
      sourceUpdatedAt: _readUpdatedAt(data['updatedAt']),
      cachedAt: cachedAt,
      sourcePayload: sourcePayload,
    );
  }

  Map<String, dynamic> _lightweightSourcePayload(Map<String, dynamic> data) {
    final payload = Map<String, dynamic>.from(data);
    payload.remove('imageCode');
    payload.remove('imageCodes');

    final images = payload['images'];
    if (images is List) {
      payload['images'] = [
        for (final image in images)
          if (image is Map)
            _lightweightImagePayload(Map<String, dynamic>.from(image)),
      ];
    }

    return payload;
  }

  Map<String, dynamic> _lightweightImagePayload(Map<String, dynamic> image) {
    image.remove('imageCode');
    return image;
  }

  String _extractPrimaryTag(
    Map<String, dynamic> data,
    List<String> displayTags,
  ) {
    for (final tag in displayTags) {
      if (isInspirationUserVisibleTag(tag)) {
        return tag;
      }
    }
    final visible = inspirationUserVisibleTags(displayTags);
    if (visible.isNotEmpty) {
      return visible.first;
    }
    final subCategory = (data['subCategory'] ?? '').toString().trim();
    if (subCategory.isNotEmpty) {
      return subCategory;
    }
    final category = (data['category'] ?? '').toString().trim();
    if (category.isNotEmpty) {
      return category;
    }
    return 'General';
  }

  double _initialAspectRatioFromData(Map<String, dynamic> data) {
    double? readRatio(dynamic value) {
      if (value is num && value > 0) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value.trim());
        if (parsed != null && parsed > 0) return parsed;
      }
      return null;
    }

    double? readDimension(dynamic value) {
      if (value is num && value > 0) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value.trim());
        if (parsed != null && parsed > 0) return parsed;
      }
      return null;
    }

    final explicitRatio =
        readRatio(data['aspectRatio']) ??
        readRatio(data['previewAspectRatio']) ??
        readRatio(data['imageAspectRatio']);
    if (explicitRatio != null) {
      return explicitRatio.clamp(0.05, 20.0);
    }

    final width =
        readDimension(data['previewWidth']) ??
        readDimension(data['imageWidth']) ??
        readDimension(data['width']);
    final height =
        readDimension(data['previewHeight']) ??
        readDimension(data['imageHeight']) ??
        readDimension(data['height']);
    if (width != null && height != null && height > 0) {
      return (width / height).clamp(0.05, 20.0);
    }

    return inspirationSquarePreviewAspectRatio;
  }

  DateTime? _readUpdatedAt(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  InspirationProduct _toCompatibilityProduct(InspirationGalleryItem item) {
    return InspirationProduct(
      id: item.localId,
      title: item.title,
      imageUrl: (item.heroImageUrl ?? '').trim(),
      category: item.category,
      subcategory: item.subCategory,
      categoryId: item.categoryId,
      subCategoryId: item.subCategoryId,
      allTags: item.allTags,
      tag: item.tag,
      displayTags: item.displayTags,
      description: item.description,
      galleryImageUrls: item.galleryImageUrls,
      productId: item.productId ?? '',
      fallbackImageUrl: (item.fallbackImageUrl ?? '').trim(),
    );
  }
}
