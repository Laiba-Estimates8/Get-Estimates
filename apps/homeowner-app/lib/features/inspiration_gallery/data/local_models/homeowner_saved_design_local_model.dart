import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';

class HomeownerSavedDesignLocalModel {
  const HomeownerSavedDesignLocalModel({
    required this.designId,
    required this.ownerScope,
    required this.title,
    required this.previewImageUrl,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.remoteId,
    this.productId,
    this.syncedAt,
    this.deletedAt,
  });

  final String designId;
  final HomeownerOwnerScope ownerScope;
  final String? remoteId;
  final String title;
  final String previewImageUrl;
  final String? productId;
  final EntitySyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? syncedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  factory HomeownerSavedDesignLocalModel.fromRecord(
    HomeownerSavedDesignRecord record,
  ) {
    return HomeownerSavedDesignLocalModel(
      designId: record.designId,
      ownerScope: HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.values.byName(record.ownerScopeType),
        id: record.ownerScopeId,
      ),
      remoteId: record.remoteId,
      title: record.title,
      previewImageUrl: record.previewImageUrl,
      productId: record.productId,
      syncStatus: EntitySyncStatus.values.byName(record.syncStatus),
      createdAt: record.createdAt,
      updatedAt: record.updatedAt,
      syncedAt: record.syncedAt,
      deletedAt: record.deletedAt,
    );
  }

  HomeownerSavedDesignLocalModel copyWith({
    String? designId,
    HomeownerOwnerScope? ownerScope,
    String? remoteId,
    String? title,
    String? previewImageUrl,
    String? productId,
    EntitySyncStatus? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? syncedAt,
    DateTime? deletedAt,
  }) {
    return HomeownerSavedDesignLocalModel(
      designId: designId ?? this.designId,
      ownerScope: ownerScope ?? this.ownerScope,
      remoteId: remoteId ?? this.remoteId,
      title: title ?? this.title,
      previewImageUrl: previewImageUrl ?? this.previewImageUrl,
      productId: productId ?? this.productId,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }
}
