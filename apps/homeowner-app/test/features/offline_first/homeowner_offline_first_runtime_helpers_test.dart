import 'package:app/features/checkout/data/local_models/homeowner_purchased_asset_local_model.dart';
import 'package:app/features/checkout/data/stores/user_purchased_assets_store.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('homeowner offline-first foundations', () {
    test('owner scope builds user and guest idempotency keys', () {
      const userScope = HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.user,
        id: 'uid-123',
      );
      const guestScope = HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.guest,
        id: 'guest-abc',
      );

      expect(
        userScope.idempotencyKey(entityType: 'saved_estimate', localId: 'est-1'),
        'uid-123:saved_estimate:est-1',
      );
      expect(
        guestScope.idempotencyKey(entityType: 'saved_design', localId: 'des-7'),
        'guest:guest-abc:saved_design:des-7',
      );
    });

    test('owner scope flags identify guest and user records', () {
      const userScope = HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.user,
        id: 'uid-456',
      );
      const guestScope = HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.guest,
        id: 'guest-def',
      );

      expect(userScope.isUser, isTrue);
      expect(userScope.isGuest, isFalse);
      expect(guestScope.isGuest, isTrue);
      expect(guestScope.isUser, isFalse);
    });

    test('saved estimate date text uses stable month formatting', () {
      final estimate = SavedEstimate(
        designId: 'design-1',
        title: 'Kitchen Window',
        detailPayload: const <String, dynamic>{},
        syncStatus: EntitySyncStatus.synced,
        createdAt: DateTime(2026, 7, 10, 10),
        updatedAt: DateTime(2026, 7, 11, 18, 30),
      );

      expect(estimate.dateText, 'Jul 11, 2026');
    });
  });

  group('saved designs local-first helpers', () {
    test('wishlist entry encode and decode preserve cached metadata', () {
      const meta = SavedDesignMeta(
        title: 'Oak Wardrobe',
        previewImageUrl: 'https://cdn.example.com/design.jpg',
        productId: 'prod-9',
      );

      final encoded = DesignWishlist.encodeEntry('design-9', meta);
      final decoded = DesignWishlist.decodeEntry(encoded);

      expect(decoded, isNotNull);
      expect(decoded!.key, 'design-9');
      expect(decoded.value.title, 'Oak Wardrobe');
      expect(
        decoded.value.previewImageUrl,
        'https://cdn.example.com/design.jpg',
      );
      expect(decoded.value.productId, 'prod-9');
    });
  });

  group('purchased assets local-first helpers', () {
    test('architecture remaining label uses term-two balance', () {
      const meta = PurchasedAssetMeta(
        productId: 'arch-1',
        title: 'Modern Layout',
        categoryId: 'architecture',
        paidArchitectureTerms: <int>[1],
        architectureFullPricePkr: 200000,
      );

      expect(
        purchasedAssetTerm2RemainingLabel(meta),
        'PKR 100,000 Remaining',
      );
    });

    test('purchased asset local model emits sorted paid-terms csv', () {
      final model = HomeownerPurchasedAssetLocalModel(
        productId: 'arch-2',
        ownerScope: const HomeownerOwnerScope(
          type: HomeownerOwnerScopeType.user,
          id: 'uid-77',
        ),
        title: 'Premium Architecture',
        subtitle: '',
        previewImageUrl: '',
        paidArchitectureTerms: const <int>[1, 2],
        syncStatus: EntitySyncStatus.synced,
        createdAt: DateTime(2026, 7, 11),
        updatedAt: DateTime(2026, 7, 11),
      );

      expect(model.paidArchitectureTermsCsv, '1,2');
    });
  });

  group('gallery catalog entities', () {
    test('gallery item source helpers reflect row origin', () {
      final galleryItem = InspirationGalleryItem(
        localId: 'gallery-1',
        sourceCollection: 'inspiration_gallery',
        sourceDocumentId: 'gallery-1',
        title: 'Gallery Item',
        tag: 'General',
        allTags: const <String>[],
        displayTags: const <String>[],
        description: '',
        category: 'Windows',
        categoryId: 'windows',
        subCategory: 'Sliding',
        subCategoryId: 'sliding_window',
        aspectRatio: 0.8,
        isArchitecture: false,
        cachedAt: DateTime(2026, 7, 11),
      );
      final productItem = InspirationGalleryItem(
        localId: 'product:1',
        sourceCollection: 'products',
        sourceDocumentId: '1',
        title: 'Product Item',
        tag: 'General',
        allTags: const <String>[],
        displayTags: const <String>[],
        description: '',
        category: 'Doors',
        categoryId: 'doors_gate',
        subCategory: 'Main Gate',
        subCategoryId: 'main_gate',
        aspectRatio: 1,
        isArchitecture: false,
        cachedAt: DateTime(2026, 7, 11),
      );

      expect(galleryItem.isGallerySource, isTrue);
      expect(galleryItem.isProductSource, isFalse);
      expect(productItem.isProductSource, isTrue);
      expect(productItem.isGallerySource, isFalse);
    });
  });
}
