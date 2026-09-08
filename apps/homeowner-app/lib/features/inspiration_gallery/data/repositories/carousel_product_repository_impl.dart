import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/carousel_product.dart';
import '../../domain/repositories/carousel_product_repository.dart';

typedef CarouselDocumentReader =
    Future<Map<String, dynamic>?> Function(String collection, String id);

class CarouselProductRepositoryImpl implements CarouselProductRepository {
  CarouselProductRepositoryImpl({CarouselDocumentReader? read})
    : _read = read ?? _readDocument;
  final CarouselDocumentReader _read;

  static Future<Map<String, dynamic>?> _readDocument(
    String collection,
    String id,
  ) async {
    final ref = FirebaseFirestore.instance.collection(collection).doc(id);
    try {
      return (await ref
              .get(const GetOptions(source: Source.server))
              .timeout(const Duration(seconds: 8)))
          .data();
    } on TimeoutException {
      return (await ref.get(const GetOptions(source: Source.cache))).data();
    } on FirebaseException catch (error) {
      if (error.code != 'unavailable' && error.code != 'deadline-exceeded') {
        rethrow;
      }
      return (await ref.get(const GetOptions(source: Source.cache))).data();
    }
  }

  @override
  Future<CarouselProduct> load(String feedId) async {
    final source = CarouselSource.fromFeedId(feedId);
    final data = await _read(source.collection, source.id);
    if (data == null || !_active(data)) throw StateError('Product unavailable');
    final linkedId = source.collection == 'products'
        ? source.id
        : (data['productId'] ?? '').toString().trim();
    Map<String, dynamic>? linked;
    if (source.collection != 'products' && linkedId.isNotEmpty) {
      linked = await _read('products', linkedId);
      if (linked == null || !_active(linked)) {
        throw StateError('Product unavailable');
      }
    }
    final images = _originals(linked ?? {});
    final imageData = images.isNotEmpty ? linked! : data;
    if (images.isEmpty) images.addAll(_originals(data));
    if (images.isEmpty) throw StateError('Original product image unavailable');
    String field(List<String> keys) {
      for (final row in [linked, data]) {
        if (row == null) continue;
        for (final key in keys) {
          final value = (row[key] ?? '').toString().trim();
          if (value.isNotEmpty) return value;
        }
      }
      return '';
    }

    final metadata = imageData['metadata'] is Map
        ? imageData['metadata'] as Map
        : const {};
    final kinds =
        imageData['architectureImageKinds'] ??
        metadata['architectureImageKinds'];
    final locks =
        imageData['architectureLayoutLocked'] ??
        metadata['architectureLayoutLocked'];
    final rows = imageData['images'] is List
        ? imageData['images'] as List
        : const [];
    return CarouselProduct(
      designId: source.id,
      productId: linkedId,
      title: field(['title', 'name']),
      images: images,
      description: field(['descriptionText', 'description']),
      descriptionHtml: field(['descriptionHtml']),
      tags: _strings(
        data['categoryTags'] ?? data['displayTags'] ?? data['tags'],
      ),
      imageKinds: List.generate(
        images.length,
        (i) => kinds is List && i < kinds.length
            ? kinds[i].toString()
            : i < rows.length && rows[i] is Map
            ? ((rows[i] as Map)['architectureImageKind'] ?? '').toString()
            : '',
      ),
      imageLocks: List.generate(
        images.length,
        (i) => locks is List && i < locks.length
            ? locks[i] == true
            : i < rows.length && rows[i] is Map
            ? (rows[i] as Map)['lockedUntilPurchase'] == true
            : false,
      ),
    );
  }

  static bool _active(Map<String, dynamic> row) => [
    '',
    'active',
    'published',
  ].contains((row['status'] ?? '').toString().toLowerCase());

  static List<String> _strings(Object? value) => value is List
      ? value
            .map((v) => v.toString().trim())
            .where((v) => v.isNotEmpty)
            .toList()
      : [];

  static List<String> _originals(Map<String, dynamic> row) {
    final result = <String>[];
    void add(Object? raw) {
      if (raw is! String) return;
      final value = raw.trim();
      if (value.isEmpty || result.contains(value)) return;
      String decoded;
      try {
        decoded = Uri.decodeComponent(value);
      } catch (_) {
        return;
      }
      if (decoded.contains('/thumbnails/') ||
          decoded.contains('carousel_thumbnails/')) {
        return;
      }
      if (value.startsWith('https://') ||
          value.startsWith('gs://') ||
          value.startsWith('data:image/')) {
        result.add(value);
      }
    }

    // Keep published gallery order so per-image layout locks stay aligned.
    for (final key in ['imageUrls', 'galleryImageUrls']) {
      for (final value in _strings(row[key])) {
        add(value);
      }
      if (result.isNotEmpty) break;
    }
    if (result.isEmpty && row['images'] is List) {
      for (final value in row['images'] as List) {
        if (value is Map) {
          add(
            value['originalImageUrl'] ??
                value['downloadUrl'] ??
                value['url'] ??
                value['storageUrl'] ??
                value['imageCode'],
          );
        } else {
          add(value);
        }
      }
    }
    if (result.isEmpty) {
      for (final key in [
        'originalImageUrl',
        'primaryImageUrl',
        'imageUrl',
        'storageUrl',
        'imageCode',
      ]) {
        add(row[key]);
      }
    }
    return result;
  }
}
