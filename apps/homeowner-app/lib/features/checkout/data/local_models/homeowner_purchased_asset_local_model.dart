import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';

class HomeownerPurchasedAssetLocalModel {
  const HomeownerPurchasedAssetLocalModel({
    required this.productId,
    required this.ownerScope,
    required this.title,
    required this.subtitle,
    required this.previewImageUrl,
    required this.paidArchitectureTerms,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.remoteId,
    this.purchasedAt,
    this.unitPricePkr,
    this.categoryId,
    this.architectureFullPricePkr,
    this.syncedAt,
    this.deletedAt,
  });

  final String productId;
  final HomeownerOwnerScope ownerScope;
  final String? remoteId;
  final String title;
  final String subtitle;
  final String previewImageUrl;
  final DateTime? purchasedAt;
  final int? unitPricePkr;
  final String? categoryId;
  final List<int> paidArchitectureTerms;
  final int? architectureFullPricePkr;
  final EntitySyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? syncedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  String? get paidArchitectureTermsCsv =>
      paidArchitectureTerms.isEmpty ? null : paidArchitectureTerms.join(',');

  factory HomeownerPurchasedAssetLocalModel.fromRecord(
    HomeownerPurchasedAssetRecord record,
  ) {
    return HomeownerPurchasedAssetLocalModel(
      productId: record.productId,
      ownerScope: HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.values.byName(record.ownerScopeType),
        id: record.ownerScopeId,
      ),
      remoteId: record.remoteId,
      title: record.title,
      subtitle: record.subtitle,
      previewImageUrl: record.previewImageUrl,
      purchasedAt: record.purchasedAt,
      unitPricePkr: record.unitPricePkr,
      categoryId: record.categoryId,
      paidArchitectureTerms: _parseTerms(record.paidArchitectureTermsCsv),
      architectureFullPricePkr: record.architectureFullPricePkr,
      syncStatus: EntitySyncStatus.values.byName(record.syncStatus),
      createdAt: record.createdAt,
      updatedAt: record.updatedAt,
      syncedAt: record.syncedAt,
      deletedAt: record.deletedAt,
    );
  }

  HomeownerPurchasedAssetLocalModel copyWith({
    String? productId,
    HomeownerOwnerScope? ownerScope,
    String? remoteId,
    String? title,
    String? subtitle,
    String? previewImageUrl,
    DateTime? purchasedAt,
    int? unitPricePkr,
    String? categoryId,
    List<int>? paidArchitectureTerms,
    int? architectureFullPricePkr,
    EntitySyncStatus? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? syncedAt,
    DateTime? deletedAt,
  }) {
    return HomeownerPurchasedAssetLocalModel(
      productId: productId ?? this.productId,
      ownerScope: ownerScope ?? this.ownerScope,
      remoteId: remoteId ?? this.remoteId,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      previewImageUrl: previewImageUrl ?? this.previewImageUrl,
      purchasedAt: purchasedAt ?? this.purchasedAt,
      unitPricePkr: unitPricePkr ?? this.unitPricePkr,
      categoryId: categoryId ?? this.categoryId,
      paidArchitectureTerms:
          paidArchitectureTerms ?? this.paidArchitectureTerms,
      architectureFullPricePkr:
          architectureFullPricePkr ?? this.architectureFullPricePkr,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  static List<int> _parseTerms(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const <int>[];
    }
    final terms = <int>{};
    for (final part in raw.split(',')) {
      final parsed = int.tryParse(part.trim());
      if (parsed == null) {
        continue;
      }
      if (parsed == 1 || parsed == 2) {
        terms.add(parsed);
      }
    }
    final result = terms.toList()..sort();
    return result;
  }
}
