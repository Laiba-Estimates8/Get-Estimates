import 'dart:convert';

import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';

class HomeownerSavedEstimateLocalModel {
  const HomeownerSavedEstimateLocalModel({
    required this.localId,
    required this.ownerScope,
    required this.title,
    required this.detailPayload,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.remoteId,
    this.folderIconId,
    this.flowLabel,
    this.syncedAt,
    this.deletedAt,
  });

  final String localId;
  final HomeownerOwnerScope ownerScope;
  final String? remoteId;
  final String title;
  final String? folderIconId;
  final String? flowLabel;
  final Map<String, dynamic> detailPayload;
  final EntitySyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? syncedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  String get detailPayloadJson => jsonEncode(detailPayload);

  factory HomeownerSavedEstimateLocalModel.fromRecord(
    HomeownerSavedEstimateRecord record,
  ) {
    return HomeownerSavedEstimateLocalModel(
      localId: record.localId,
      ownerScope: HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.values.byName(record.ownerScopeType),
        id: record.ownerScopeId,
      ),
      remoteId: record.remoteId,
      title: record.title,
      folderIconId: record.folderIconId,
      flowLabel: record.flowLabel,
      detailPayload: _decodeJsonMap(record.detailPayloadJson),
      syncStatus: EntitySyncStatus.values.byName(record.syncStatus),
      createdAt: record.createdAt,
      updatedAt: record.updatedAt,
      syncedAt: record.syncedAt,
      deletedAt: record.deletedAt,
    );
  }

  HomeownerSavedEstimateLocalModel copyWith({
    String? localId,
    HomeownerOwnerScope? ownerScope,
    String? remoteId,
    String? title,
    String? folderIconId,
    String? flowLabel,
    Map<String, dynamic>? detailPayload,
    EntitySyncStatus? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? syncedAt,
    DateTime? deletedAt,
  }) {
    return HomeownerSavedEstimateLocalModel(
      localId: localId ?? this.localId,
      ownerScope: ownerScope ?? this.ownerScope,
      remoteId: remoteId ?? this.remoteId,
      title: title ?? this.title,
      folderIconId: folderIconId ?? this.folderIconId,
      flowLabel: flowLabel ?? this.flowLabel,
      detailPayload: detailPayload ?? this.detailPayload,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  static Map<String, dynamic> _decodeJsonMap(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    }
    return <String, dynamic>{};
  }
}
