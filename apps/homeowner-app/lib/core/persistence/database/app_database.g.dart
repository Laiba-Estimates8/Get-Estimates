// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $HomeownerSavedEstimateRecordsTable extends HomeownerSavedEstimateRecords
    with
        TableInfo<
          $HomeownerSavedEstimateRecordsTable,
          HomeownerSavedEstimateRecord
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HomeownerSavedEstimateRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerScopeTypeMeta = const VerificationMeta(
    'ownerScopeType',
  );
  @override
  late final GeneratedColumn<String> ownerScopeType = GeneratedColumn<String>(
    'owner_scope_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerScopeIdMeta = const VerificationMeta(
    'ownerScopeId',
  );
  @override
  late final GeneratedColumn<String> ownerScopeId = GeneratedColumn<String>(
    'owner_scope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _folderIconIdMeta = const VerificationMeta(
    'folderIconId',
  );
  @override
  late final GeneratedColumn<String> folderIconId = GeneratedColumn<String>(
    'folder_icon_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _flowLabelMeta = const VerificationMeta(
    'flowLabel',
  );
  @override
  late final GeneratedColumn<String> flowLabel = GeneratedColumn<String>(
    'flow_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _detailPayloadJsonMeta = const VerificationMeta(
    'detailPayloadJson',
  );
  @override
  late final GeneratedColumn<String> detailPayloadJson =
      GeneratedColumn<String>(
        'detail_payload_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localId,
    ownerScopeType,
    ownerScopeId,
    remoteId,
    title,
    folderIconId,
    flowLabel,
    detailPayloadJson,
    syncStatus,
    createdAt,
    updatedAt,
    syncedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'homeowner_saved_estimate_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<HomeownerSavedEstimateRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('owner_scope_type')) {
      context.handle(
        _ownerScopeTypeMeta,
        ownerScopeType.isAcceptableOrUnknown(
          data['owner_scope_type']!,
          _ownerScopeTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerScopeTypeMeta);
    }
    if (data.containsKey('owner_scope_id')) {
      context.handle(
        _ownerScopeIdMeta,
        ownerScopeId.isAcceptableOrUnknown(
          data['owner_scope_id']!,
          _ownerScopeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerScopeIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('folder_icon_id')) {
      context.handle(
        _folderIconIdMeta,
        folderIconId.isAcceptableOrUnknown(
          data['folder_icon_id']!,
          _folderIconIdMeta,
        ),
      );
    }
    if (data.containsKey('flow_label')) {
      context.handle(
        _flowLabelMeta,
        flowLabel.isAcceptableOrUnknown(data['flow_label']!, _flowLabelMeta),
      );
    }
    if (data.containsKey('detail_payload_json')) {
      context.handle(
        _detailPayloadJsonMeta,
        detailPayloadJson.isAcceptableOrUnknown(
          data['detail_payload_json']!,
          _detailPayloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_detailPayloadJsonMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    } else if (isInserting) {
      context.missing(_syncStatusMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    localId,
    ownerScopeType,
    ownerScopeId,
  };
  @override
  HomeownerSavedEstimateRecord map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HomeownerSavedEstimateRecord(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      ownerScopeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_scope_type'],
      )!,
      ownerScopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_scope_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      folderIconId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder_icon_id'],
      ),
      flowLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flow_label'],
      ),
      detailPayloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail_payload_json'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $HomeownerSavedEstimateRecordsTable createAlias(String alias) {
    return $HomeownerSavedEstimateRecordsTable(attachedDatabase, alias);
  }
}

class HomeownerSavedEstimateRecord extends DataClass
    implements Insertable<HomeownerSavedEstimateRecord> {
  final String localId;
  final String ownerScopeType;
  final String ownerScopeId;
  final String? remoteId;
  final String title;
  final String? folderIconId;
  final String? flowLabel;
  final String detailPayloadJson;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? syncedAt;
  final DateTime? deletedAt;
  const HomeownerSavedEstimateRecord({
    required this.localId,
    required this.ownerScopeType,
    required this.ownerScopeId,
    this.remoteId,
    required this.title,
    this.folderIconId,
    this.flowLabel,
    required this.detailPayloadJson,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.syncedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    map['owner_scope_type'] = Variable<String>(ownerScopeType);
    map['owner_scope_id'] = Variable<String>(ownerScopeId);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || folderIconId != null) {
      map['folder_icon_id'] = Variable<String>(folderIconId);
    }
    if (!nullToAbsent || flowLabel != null) {
      map['flow_label'] = Variable<String>(flowLabel);
    }
    map['detail_payload_json'] = Variable<String>(detailPayloadJson);
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  HomeownerSavedEstimateRecordsCompanion toCompanion(bool nullToAbsent) {
    return HomeownerSavedEstimateRecordsCompanion(
      localId: Value(localId),
      ownerScopeType: Value(ownerScopeType),
      ownerScopeId: Value(ownerScopeId),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      title: Value(title),
      folderIconId: folderIconId == null && nullToAbsent
          ? const Value.absent()
          : Value(folderIconId),
      flowLabel: flowLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(flowLabel),
      detailPayloadJson: Value(detailPayloadJson),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory HomeownerSavedEstimateRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HomeownerSavedEstimateRecord(
      localId: serializer.fromJson<String>(json['localId']),
      ownerScopeType: serializer.fromJson<String>(json['ownerScopeType']),
      ownerScopeId: serializer.fromJson<String>(json['ownerScopeId']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      title: serializer.fromJson<String>(json['title']),
      folderIconId: serializer.fromJson<String?>(json['folderIconId']),
      flowLabel: serializer.fromJson<String?>(json['flowLabel']),
      detailPayloadJson: serializer.fromJson<String>(json['detailPayloadJson']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'ownerScopeType': serializer.toJson<String>(ownerScopeType),
      'ownerScopeId': serializer.toJson<String>(ownerScopeId),
      'remoteId': serializer.toJson<String?>(remoteId),
      'title': serializer.toJson<String>(title),
      'folderIconId': serializer.toJson<String?>(folderIconId),
      'flowLabel': serializer.toJson<String?>(flowLabel),
      'detailPayloadJson': serializer.toJson<String>(detailPayloadJson),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  HomeownerSavedEstimateRecord copyWith({
    String? localId,
    String? ownerScopeType,
    String? ownerScopeId,
    Value<String?> remoteId = const Value.absent(),
    String? title,
    Value<String?> folderIconId = const Value.absent(),
    Value<String?> flowLabel = const Value.absent(),
    String? detailPayloadJson,
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> syncedAt = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => HomeownerSavedEstimateRecord(
    localId: localId ?? this.localId,
    ownerScopeType: ownerScopeType ?? this.ownerScopeType,
    ownerScopeId: ownerScopeId ?? this.ownerScopeId,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    title: title ?? this.title,
    folderIconId: folderIconId.present ? folderIconId.value : this.folderIconId,
    flowLabel: flowLabel.present ? flowLabel.value : this.flowLabel,
    detailPayloadJson: detailPayloadJson ?? this.detailPayloadJson,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  HomeownerSavedEstimateRecord copyWithCompanion(
    HomeownerSavedEstimateRecordsCompanion data,
  ) {
    return HomeownerSavedEstimateRecord(
      localId: data.localId.present ? data.localId.value : this.localId,
      ownerScopeType: data.ownerScopeType.present
          ? data.ownerScopeType.value
          : this.ownerScopeType,
      ownerScopeId: data.ownerScopeId.present
          ? data.ownerScopeId.value
          : this.ownerScopeId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      title: data.title.present ? data.title.value : this.title,
      folderIconId: data.folderIconId.present
          ? data.folderIconId.value
          : this.folderIconId,
      flowLabel: data.flowLabel.present ? data.flowLabel.value : this.flowLabel,
      detailPayloadJson: data.detailPayloadJson.present
          ? data.detailPayloadJson.value
          : this.detailPayloadJson,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HomeownerSavedEstimateRecord(')
          ..write('localId: $localId, ')
          ..write('ownerScopeType: $ownerScopeType, ')
          ..write('ownerScopeId: $ownerScopeId, ')
          ..write('remoteId: $remoteId, ')
          ..write('title: $title, ')
          ..write('folderIconId: $folderIconId, ')
          ..write('flowLabel: $flowLabel, ')
          ..write('detailPayloadJson: $detailPayloadJson, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    localId,
    ownerScopeType,
    ownerScopeId,
    remoteId,
    title,
    folderIconId,
    flowLabel,
    detailPayloadJson,
    syncStatus,
    createdAt,
    updatedAt,
    syncedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HomeownerSavedEstimateRecord &&
          other.localId == this.localId &&
          other.ownerScopeType == this.ownerScopeType &&
          other.ownerScopeId == this.ownerScopeId &&
          other.remoteId == this.remoteId &&
          other.title == this.title &&
          other.folderIconId == this.folderIconId &&
          other.flowLabel == this.flowLabel &&
          other.detailPayloadJson == this.detailPayloadJson &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.syncedAt == this.syncedAt &&
          other.deletedAt == this.deletedAt);
}

class HomeownerSavedEstimateRecordsCompanion
    extends UpdateCompanion<HomeownerSavedEstimateRecord> {
  final Value<String> localId;
  final Value<String> ownerScopeType;
  final Value<String> ownerScopeId;
  final Value<String?> remoteId;
  final Value<String> title;
  final Value<String?> folderIconId;
  final Value<String?> flowLabel;
  final Value<String> detailPayloadJson;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> syncedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const HomeownerSavedEstimateRecordsCompanion({
    this.localId = const Value.absent(),
    this.ownerScopeType = const Value.absent(),
    this.ownerScopeId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.title = const Value.absent(),
    this.folderIconId = const Value.absent(),
    this.flowLabel = const Value.absent(),
    this.detailPayloadJson = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HomeownerSavedEstimateRecordsCompanion.insert({
    required String localId,
    required String ownerScopeType,
    required String ownerScopeId,
    this.remoteId = const Value.absent(),
    required String title,
    this.folderIconId = const Value.absent(),
    this.flowLabel = const Value.absent(),
    required String detailPayloadJson,
    required String syncStatus,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.syncedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       ownerScopeType = Value(ownerScopeType),
       ownerScopeId = Value(ownerScopeId),
       title = Value(title),
       detailPayloadJson = Value(detailPayloadJson),
       syncStatus = Value(syncStatus),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<HomeownerSavedEstimateRecord> custom({
    Expression<String>? localId,
    Expression<String>? ownerScopeType,
    Expression<String>? ownerScopeId,
    Expression<String>? remoteId,
    Expression<String>? title,
    Expression<String>? folderIconId,
    Expression<String>? flowLabel,
    Expression<String>? detailPayloadJson,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? syncedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (ownerScopeType != null) 'owner_scope_type': ownerScopeType,
      if (ownerScopeId != null) 'owner_scope_id': ownerScopeId,
      if (remoteId != null) 'remote_id': remoteId,
      if (title != null) 'title': title,
      if (folderIconId != null) 'folder_icon_id': folderIconId,
      if (flowLabel != null) 'flow_label': flowLabel,
      if (detailPayloadJson != null) 'detail_payload_json': detailPayloadJson,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HomeownerSavedEstimateRecordsCompanion copyWith({
    Value<String>? localId,
    Value<String>? ownerScopeType,
    Value<String>? ownerScopeId,
    Value<String?>? remoteId,
    Value<String>? title,
    Value<String?>? folderIconId,
    Value<String?>? flowLabel,
    Value<String>? detailPayloadJson,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? syncedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return HomeownerSavedEstimateRecordsCompanion(
      localId: localId ?? this.localId,
      ownerScopeType: ownerScopeType ?? this.ownerScopeType,
      ownerScopeId: ownerScopeId ?? this.ownerScopeId,
      remoteId: remoteId ?? this.remoteId,
      title: title ?? this.title,
      folderIconId: folderIconId ?? this.folderIconId,
      flowLabel: flowLabel ?? this.flowLabel,
      detailPayloadJson: detailPayloadJson ?? this.detailPayloadJson,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (ownerScopeType.present) {
      map['owner_scope_type'] = Variable<String>(ownerScopeType.value);
    }
    if (ownerScopeId.present) {
      map['owner_scope_id'] = Variable<String>(ownerScopeId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (folderIconId.present) {
      map['folder_icon_id'] = Variable<String>(folderIconId.value);
    }
    if (flowLabel.present) {
      map['flow_label'] = Variable<String>(flowLabel.value);
    }
    if (detailPayloadJson.present) {
      map['detail_payload_json'] = Variable<String>(detailPayloadJson.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HomeownerSavedEstimateRecordsCompanion(')
          ..write('localId: $localId, ')
          ..write('ownerScopeType: $ownerScopeType, ')
          ..write('ownerScopeId: $ownerScopeId, ')
          ..write('remoteId: $remoteId, ')
          ..write('title: $title, ')
          ..write('folderIconId: $folderIconId, ')
          ..write('flowLabel: $flowLabel, ')
          ..write('detailPayloadJson: $detailPayloadJson, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HomeownerSavedDesignRecordsTable extends HomeownerSavedDesignRecords
    with
        TableInfo<
          $HomeownerSavedDesignRecordsTable,
          HomeownerSavedDesignRecord
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HomeownerSavedDesignRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _designIdMeta = const VerificationMeta(
    'designId',
  );
  @override
  late final GeneratedColumn<String> designId = GeneratedColumn<String>(
    'design_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerScopeTypeMeta = const VerificationMeta(
    'ownerScopeType',
  );
  @override
  late final GeneratedColumn<String> ownerScopeType = GeneratedColumn<String>(
    'owner_scope_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerScopeIdMeta = const VerificationMeta(
    'ownerScopeId',
  );
  @override
  late final GeneratedColumn<String> ownerScopeId = GeneratedColumn<String>(
    'owner_scope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previewImageUrlMeta = const VerificationMeta(
    'previewImageUrl',
  );
  @override
  late final GeneratedColumn<String> previewImageUrl = GeneratedColumn<String>(
    'preview_image_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    designId,
    ownerScopeType,
    ownerScopeId,
    remoteId,
    title,
    previewImageUrl,
    productId,
    syncStatus,
    createdAt,
    updatedAt,
    syncedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'homeowner_saved_design_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<HomeownerSavedDesignRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('design_id')) {
      context.handle(
        _designIdMeta,
        designId.isAcceptableOrUnknown(data['design_id']!, _designIdMeta),
      );
    } else if (isInserting) {
      context.missing(_designIdMeta);
    }
    if (data.containsKey('owner_scope_type')) {
      context.handle(
        _ownerScopeTypeMeta,
        ownerScopeType.isAcceptableOrUnknown(
          data['owner_scope_type']!,
          _ownerScopeTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerScopeTypeMeta);
    }
    if (data.containsKey('owner_scope_id')) {
      context.handle(
        _ownerScopeIdMeta,
        ownerScopeId.isAcceptableOrUnknown(
          data['owner_scope_id']!,
          _ownerScopeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerScopeIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('preview_image_url')) {
      context.handle(
        _previewImageUrlMeta,
        previewImageUrl.isAcceptableOrUnknown(
          data['preview_image_url']!,
          _previewImageUrlMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_previewImageUrlMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    } else if (isInserting) {
      context.missing(_syncStatusMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    designId,
    ownerScopeType,
    ownerScopeId,
  };
  @override
  HomeownerSavedDesignRecord map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HomeownerSavedDesignRecord(
      designId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}design_id'],
      )!,
      ownerScopeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_scope_type'],
      )!,
      ownerScopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_scope_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      previewImageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preview_image_url'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $HomeownerSavedDesignRecordsTable createAlias(String alias) {
    return $HomeownerSavedDesignRecordsTable(attachedDatabase, alias);
  }
}

class HomeownerSavedDesignRecord extends DataClass
    implements Insertable<HomeownerSavedDesignRecord> {
  final String designId;
  final String ownerScopeType;
  final String ownerScopeId;
  final String? remoteId;
  final String title;
  final String previewImageUrl;
  final String? productId;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? syncedAt;
  final DateTime? deletedAt;
  const HomeownerSavedDesignRecord({
    required this.designId,
    required this.ownerScopeType,
    required this.ownerScopeId,
    this.remoteId,
    required this.title,
    required this.previewImageUrl,
    this.productId,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.syncedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['design_id'] = Variable<String>(designId);
    map['owner_scope_type'] = Variable<String>(ownerScopeType);
    map['owner_scope_id'] = Variable<String>(ownerScopeId);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    map['title'] = Variable<String>(title);
    map['preview_image_url'] = Variable<String>(previewImageUrl);
    if (!nullToAbsent || productId != null) {
      map['product_id'] = Variable<String>(productId);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  HomeownerSavedDesignRecordsCompanion toCompanion(bool nullToAbsent) {
    return HomeownerSavedDesignRecordsCompanion(
      designId: Value(designId),
      ownerScopeType: Value(ownerScopeType),
      ownerScopeId: Value(ownerScopeId),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      title: Value(title),
      previewImageUrl: Value(previewImageUrl),
      productId: productId == null && nullToAbsent
          ? const Value.absent()
          : Value(productId),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory HomeownerSavedDesignRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HomeownerSavedDesignRecord(
      designId: serializer.fromJson<String>(json['designId']),
      ownerScopeType: serializer.fromJson<String>(json['ownerScopeType']),
      ownerScopeId: serializer.fromJson<String>(json['ownerScopeId']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      title: serializer.fromJson<String>(json['title']),
      previewImageUrl: serializer.fromJson<String>(json['previewImageUrl']),
      productId: serializer.fromJson<String?>(json['productId']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'designId': serializer.toJson<String>(designId),
      'ownerScopeType': serializer.toJson<String>(ownerScopeType),
      'ownerScopeId': serializer.toJson<String>(ownerScopeId),
      'remoteId': serializer.toJson<String?>(remoteId),
      'title': serializer.toJson<String>(title),
      'previewImageUrl': serializer.toJson<String>(previewImageUrl),
      'productId': serializer.toJson<String?>(productId),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  HomeownerSavedDesignRecord copyWith({
    String? designId,
    String? ownerScopeType,
    String? ownerScopeId,
    Value<String?> remoteId = const Value.absent(),
    String? title,
    String? previewImageUrl,
    Value<String?> productId = const Value.absent(),
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> syncedAt = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => HomeownerSavedDesignRecord(
    designId: designId ?? this.designId,
    ownerScopeType: ownerScopeType ?? this.ownerScopeType,
    ownerScopeId: ownerScopeId ?? this.ownerScopeId,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    title: title ?? this.title,
    previewImageUrl: previewImageUrl ?? this.previewImageUrl,
    productId: productId.present ? productId.value : this.productId,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  HomeownerSavedDesignRecord copyWithCompanion(
    HomeownerSavedDesignRecordsCompanion data,
  ) {
    return HomeownerSavedDesignRecord(
      designId: data.designId.present ? data.designId.value : this.designId,
      ownerScopeType: data.ownerScopeType.present
          ? data.ownerScopeType.value
          : this.ownerScopeType,
      ownerScopeId: data.ownerScopeId.present
          ? data.ownerScopeId.value
          : this.ownerScopeId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      title: data.title.present ? data.title.value : this.title,
      previewImageUrl: data.previewImageUrl.present
          ? data.previewImageUrl.value
          : this.previewImageUrl,
      productId: data.productId.present ? data.productId.value : this.productId,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HomeownerSavedDesignRecord(')
          ..write('designId: $designId, ')
          ..write('ownerScopeType: $ownerScopeType, ')
          ..write('ownerScopeId: $ownerScopeId, ')
          ..write('remoteId: $remoteId, ')
          ..write('title: $title, ')
          ..write('previewImageUrl: $previewImageUrl, ')
          ..write('productId: $productId, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    designId,
    ownerScopeType,
    ownerScopeId,
    remoteId,
    title,
    previewImageUrl,
    productId,
    syncStatus,
    createdAt,
    updatedAt,
    syncedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HomeownerSavedDesignRecord &&
          other.designId == this.designId &&
          other.ownerScopeType == this.ownerScopeType &&
          other.ownerScopeId == this.ownerScopeId &&
          other.remoteId == this.remoteId &&
          other.title == this.title &&
          other.previewImageUrl == this.previewImageUrl &&
          other.productId == this.productId &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.syncedAt == this.syncedAt &&
          other.deletedAt == this.deletedAt);
}

class HomeownerSavedDesignRecordsCompanion
    extends UpdateCompanion<HomeownerSavedDesignRecord> {
  final Value<String> designId;
  final Value<String> ownerScopeType;
  final Value<String> ownerScopeId;
  final Value<String?> remoteId;
  final Value<String> title;
  final Value<String> previewImageUrl;
  final Value<String?> productId;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> syncedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const HomeownerSavedDesignRecordsCompanion({
    this.designId = const Value.absent(),
    this.ownerScopeType = const Value.absent(),
    this.ownerScopeId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.title = const Value.absent(),
    this.previewImageUrl = const Value.absent(),
    this.productId = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HomeownerSavedDesignRecordsCompanion.insert({
    required String designId,
    required String ownerScopeType,
    required String ownerScopeId,
    this.remoteId = const Value.absent(),
    required String title,
    required String previewImageUrl,
    this.productId = const Value.absent(),
    required String syncStatus,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.syncedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : designId = Value(designId),
       ownerScopeType = Value(ownerScopeType),
       ownerScopeId = Value(ownerScopeId),
       title = Value(title),
       previewImageUrl = Value(previewImageUrl),
       syncStatus = Value(syncStatus),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<HomeownerSavedDesignRecord> custom({
    Expression<String>? designId,
    Expression<String>? ownerScopeType,
    Expression<String>? ownerScopeId,
    Expression<String>? remoteId,
    Expression<String>? title,
    Expression<String>? previewImageUrl,
    Expression<String>? productId,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? syncedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (designId != null) 'design_id': designId,
      if (ownerScopeType != null) 'owner_scope_type': ownerScopeType,
      if (ownerScopeId != null) 'owner_scope_id': ownerScopeId,
      if (remoteId != null) 'remote_id': remoteId,
      if (title != null) 'title': title,
      if (previewImageUrl != null) 'preview_image_url': previewImageUrl,
      if (productId != null) 'product_id': productId,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HomeownerSavedDesignRecordsCompanion copyWith({
    Value<String>? designId,
    Value<String>? ownerScopeType,
    Value<String>? ownerScopeId,
    Value<String?>? remoteId,
    Value<String>? title,
    Value<String>? previewImageUrl,
    Value<String?>? productId,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? syncedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return HomeownerSavedDesignRecordsCompanion(
      designId: designId ?? this.designId,
      ownerScopeType: ownerScopeType ?? this.ownerScopeType,
      ownerScopeId: ownerScopeId ?? this.ownerScopeId,
      remoteId: remoteId ?? this.remoteId,
      title: title ?? this.title,
      previewImageUrl: previewImageUrl ?? this.previewImageUrl,
      productId: productId ?? this.productId,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (designId.present) {
      map['design_id'] = Variable<String>(designId.value);
    }
    if (ownerScopeType.present) {
      map['owner_scope_type'] = Variable<String>(ownerScopeType.value);
    }
    if (ownerScopeId.present) {
      map['owner_scope_id'] = Variable<String>(ownerScopeId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (previewImageUrl.present) {
      map['preview_image_url'] = Variable<String>(previewImageUrl.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HomeownerSavedDesignRecordsCompanion(')
          ..write('designId: $designId, ')
          ..write('ownerScopeType: $ownerScopeType, ')
          ..write('ownerScopeId: $ownerScopeId, ')
          ..write('remoteId: $remoteId, ')
          ..write('title: $title, ')
          ..write('previewImageUrl: $previewImageUrl, ')
          ..write('productId: $productId, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HomeownerPurchasedAssetRecordsTable
    extends HomeownerPurchasedAssetRecords
    with
        TableInfo<
          $HomeownerPurchasedAssetRecordsTable,
          HomeownerPurchasedAssetRecord
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HomeownerPurchasedAssetRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerScopeTypeMeta = const VerificationMeta(
    'ownerScopeType',
  );
  @override
  late final GeneratedColumn<String> ownerScopeType = GeneratedColumn<String>(
    'owner_scope_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerScopeIdMeta = const VerificationMeta(
    'ownerScopeId',
  );
  @override
  late final GeneratedColumn<String> ownerScopeId = GeneratedColumn<String>(
    'owner_scope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subtitleMeta = const VerificationMeta(
    'subtitle',
  );
  @override
  late final GeneratedColumn<String> subtitle = GeneratedColumn<String>(
    'subtitle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previewImageUrlMeta = const VerificationMeta(
    'previewImageUrl',
  );
  @override
  late final GeneratedColumn<String> previewImageUrl = GeneratedColumn<String>(
    'preview_image_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _purchasedAtMeta = const VerificationMeta(
    'purchasedAt',
  );
  @override
  late final GeneratedColumn<DateTime> purchasedAt = GeneratedColumn<DateTime>(
    'purchased_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unitPricePkrMeta = const VerificationMeta(
    'unitPricePkr',
  );
  @override
  late final GeneratedColumn<int> unitPricePkr = GeneratedColumn<int>(
    'unit_price_pkr',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paidArchitectureTermsCsvMeta =
      const VerificationMeta('paidArchitectureTermsCsv');
  @override
  late final GeneratedColumn<String> paidArchitectureTermsCsv =
      GeneratedColumn<String>(
        'paid_architecture_terms_csv',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _architectureFullPricePkrMeta =
      const VerificationMeta('architectureFullPricePkr');
  @override
  late final GeneratedColumn<int> architectureFullPricePkr =
      GeneratedColumn<int>(
        'architecture_full_price_pkr',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    productId,
    ownerScopeType,
    ownerScopeId,
    remoteId,
    title,
    subtitle,
    previewImageUrl,
    purchasedAt,
    unitPricePkr,
    categoryId,
    paidArchitectureTermsCsv,
    architectureFullPricePkr,
    syncStatus,
    createdAt,
    updatedAt,
    syncedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'homeowner_purchased_asset_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<HomeownerPurchasedAssetRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('owner_scope_type')) {
      context.handle(
        _ownerScopeTypeMeta,
        ownerScopeType.isAcceptableOrUnknown(
          data['owner_scope_type']!,
          _ownerScopeTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerScopeTypeMeta);
    }
    if (data.containsKey('owner_scope_id')) {
      context.handle(
        _ownerScopeIdMeta,
        ownerScopeId.isAcceptableOrUnknown(
          data['owner_scope_id']!,
          _ownerScopeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerScopeIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('subtitle')) {
      context.handle(
        _subtitleMeta,
        subtitle.isAcceptableOrUnknown(data['subtitle']!, _subtitleMeta),
      );
    } else if (isInserting) {
      context.missing(_subtitleMeta);
    }
    if (data.containsKey('preview_image_url')) {
      context.handle(
        _previewImageUrlMeta,
        previewImageUrl.isAcceptableOrUnknown(
          data['preview_image_url']!,
          _previewImageUrlMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_previewImageUrlMeta);
    }
    if (data.containsKey('purchased_at')) {
      context.handle(
        _purchasedAtMeta,
        purchasedAt.isAcceptableOrUnknown(
          data['purchased_at']!,
          _purchasedAtMeta,
        ),
      );
    }
    if (data.containsKey('unit_price_pkr')) {
      context.handle(
        _unitPricePkrMeta,
        unitPricePkr.isAcceptableOrUnknown(
          data['unit_price_pkr']!,
          _unitPricePkrMeta,
        ),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('paid_architecture_terms_csv')) {
      context.handle(
        _paidArchitectureTermsCsvMeta,
        paidArchitectureTermsCsv.isAcceptableOrUnknown(
          data['paid_architecture_terms_csv']!,
          _paidArchitectureTermsCsvMeta,
        ),
      );
    }
    if (data.containsKey('architecture_full_price_pkr')) {
      context.handle(
        _architectureFullPricePkrMeta,
        architectureFullPricePkr.isAcceptableOrUnknown(
          data['architecture_full_price_pkr']!,
          _architectureFullPricePkrMeta,
        ),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    } else if (isInserting) {
      context.missing(_syncStatusMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    productId,
    ownerScopeType,
    ownerScopeId,
  };
  @override
  HomeownerPurchasedAssetRecord map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HomeownerPurchasedAssetRecord(
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      ownerScopeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_scope_type'],
      )!,
      ownerScopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_scope_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      subtitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtitle'],
      )!,
      previewImageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preview_image_url'],
      )!,
      purchasedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}purchased_at'],
      ),
      unitPricePkr: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_price_pkr'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      paidArchitectureTermsCsv: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paid_architecture_terms_csv'],
      ),
      architectureFullPricePkr: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}architecture_full_price_pkr'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $HomeownerPurchasedAssetRecordsTable createAlias(String alias) {
    return $HomeownerPurchasedAssetRecordsTable(attachedDatabase, alias);
  }
}

class HomeownerPurchasedAssetRecord extends DataClass
    implements Insertable<HomeownerPurchasedAssetRecord> {
  final String productId;
  final String ownerScopeType;
  final String ownerScopeId;
  final String? remoteId;
  final String title;
  final String subtitle;
  final String previewImageUrl;
  final DateTime? purchasedAt;
  final int? unitPricePkr;
  final String? categoryId;
  final String? paidArchitectureTermsCsv;
  final int? architectureFullPricePkr;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? syncedAt;
  final DateTime? deletedAt;
  const HomeownerPurchasedAssetRecord({
    required this.productId,
    required this.ownerScopeType,
    required this.ownerScopeId,
    this.remoteId,
    required this.title,
    required this.subtitle,
    required this.previewImageUrl,
    this.purchasedAt,
    this.unitPricePkr,
    this.categoryId,
    this.paidArchitectureTermsCsv,
    this.architectureFullPricePkr,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.syncedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['product_id'] = Variable<String>(productId);
    map['owner_scope_type'] = Variable<String>(ownerScopeType);
    map['owner_scope_id'] = Variable<String>(ownerScopeId);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    map['title'] = Variable<String>(title);
    map['subtitle'] = Variable<String>(subtitle);
    map['preview_image_url'] = Variable<String>(previewImageUrl);
    if (!nullToAbsent || purchasedAt != null) {
      map['purchased_at'] = Variable<DateTime>(purchasedAt);
    }
    if (!nullToAbsent || unitPricePkr != null) {
      map['unit_price_pkr'] = Variable<int>(unitPricePkr);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || paidArchitectureTermsCsv != null) {
      map['paid_architecture_terms_csv'] = Variable<String>(
        paidArchitectureTermsCsv,
      );
    }
    if (!nullToAbsent || architectureFullPricePkr != null) {
      map['architecture_full_price_pkr'] = Variable<int>(
        architectureFullPricePkr,
      );
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  HomeownerPurchasedAssetRecordsCompanion toCompanion(bool nullToAbsent) {
    return HomeownerPurchasedAssetRecordsCompanion(
      productId: Value(productId),
      ownerScopeType: Value(ownerScopeType),
      ownerScopeId: Value(ownerScopeId),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      title: Value(title),
      subtitle: Value(subtitle),
      previewImageUrl: Value(previewImageUrl),
      purchasedAt: purchasedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(purchasedAt),
      unitPricePkr: unitPricePkr == null && nullToAbsent
          ? const Value.absent()
          : Value(unitPricePkr),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      paidArchitectureTermsCsv: paidArchitectureTermsCsv == null && nullToAbsent
          ? const Value.absent()
          : Value(paidArchitectureTermsCsv),
      architectureFullPricePkr: architectureFullPricePkr == null && nullToAbsent
          ? const Value.absent()
          : Value(architectureFullPricePkr),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory HomeownerPurchasedAssetRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HomeownerPurchasedAssetRecord(
      productId: serializer.fromJson<String>(json['productId']),
      ownerScopeType: serializer.fromJson<String>(json['ownerScopeType']),
      ownerScopeId: serializer.fromJson<String>(json['ownerScopeId']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      title: serializer.fromJson<String>(json['title']),
      subtitle: serializer.fromJson<String>(json['subtitle']),
      previewImageUrl: serializer.fromJson<String>(json['previewImageUrl']),
      purchasedAt: serializer.fromJson<DateTime?>(json['purchasedAt']),
      unitPricePkr: serializer.fromJson<int?>(json['unitPricePkr']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      paidArchitectureTermsCsv: serializer.fromJson<String?>(
        json['paidArchitectureTermsCsv'],
      ),
      architectureFullPricePkr: serializer.fromJson<int?>(
        json['architectureFullPricePkr'],
      ),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'productId': serializer.toJson<String>(productId),
      'ownerScopeType': serializer.toJson<String>(ownerScopeType),
      'ownerScopeId': serializer.toJson<String>(ownerScopeId),
      'remoteId': serializer.toJson<String?>(remoteId),
      'title': serializer.toJson<String>(title),
      'subtitle': serializer.toJson<String>(subtitle),
      'previewImageUrl': serializer.toJson<String>(previewImageUrl),
      'purchasedAt': serializer.toJson<DateTime?>(purchasedAt),
      'unitPricePkr': serializer.toJson<int?>(unitPricePkr),
      'categoryId': serializer.toJson<String?>(categoryId),
      'paidArchitectureTermsCsv': serializer.toJson<String?>(
        paidArchitectureTermsCsv,
      ),
      'architectureFullPricePkr': serializer.toJson<int?>(
        architectureFullPricePkr,
      ),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  HomeownerPurchasedAssetRecord copyWith({
    String? productId,
    String? ownerScopeType,
    String? ownerScopeId,
    Value<String?> remoteId = const Value.absent(),
    String? title,
    String? subtitle,
    String? previewImageUrl,
    Value<DateTime?> purchasedAt = const Value.absent(),
    Value<int?> unitPricePkr = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    Value<String?> paidArchitectureTermsCsv = const Value.absent(),
    Value<int?> architectureFullPricePkr = const Value.absent(),
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> syncedAt = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => HomeownerPurchasedAssetRecord(
    productId: productId ?? this.productId,
    ownerScopeType: ownerScopeType ?? this.ownerScopeType,
    ownerScopeId: ownerScopeId ?? this.ownerScopeId,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    previewImageUrl: previewImageUrl ?? this.previewImageUrl,
    purchasedAt: purchasedAt.present ? purchasedAt.value : this.purchasedAt,
    unitPricePkr: unitPricePkr.present ? unitPricePkr.value : this.unitPricePkr,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    paidArchitectureTermsCsv: paidArchitectureTermsCsv.present
        ? paidArchitectureTermsCsv.value
        : this.paidArchitectureTermsCsv,
    architectureFullPricePkr: architectureFullPricePkr.present
        ? architectureFullPricePkr.value
        : this.architectureFullPricePkr,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  HomeownerPurchasedAssetRecord copyWithCompanion(
    HomeownerPurchasedAssetRecordsCompanion data,
  ) {
    return HomeownerPurchasedAssetRecord(
      productId: data.productId.present ? data.productId.value : this.productId,
      ownerScopeType: data.ownerScopeType.present
          ? data.ownerScopeType.value
          : this.ownerScopeType,
      ownerScopeId: data.ownerScopeId.present
          ? data.ownerScopeId.value
          : this.ownerScopeId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      title: data.title.present ? data.title.value : this.title,
      subtitle: data.subtitle.present ? data.subtitle.value : this.subtitle,
      previewImageUrl: data.previewImageUrl.present
          ? data.previewImageUrl.value
          : this.previewImageUrl,
      purchasedAt: data.purchasedAt.present
          ? data.purchasedAt.value
          : this.purchasedAt,
      unitPricePkr: data.unitPricePkr.present
          ? data.unitPricePkr.value
          : this.unitPricePkr,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      paidArchitectureTermsCsv: data.paidArchitectureTermsCsv.present
          ? data.paidArchitectureTermsCsv.value
          : this.paidArchitectureTermsCsv,
      architectureFullPricePkr: data.architectureFullPricePkr.present
          ? data.architectureFullPricePkr.value
          : this.architectureFullPricePkr,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HomeownerPurchasedAssetRecord(')
          ..write('productId: $productId, ')
          ..write('ownerScopeType: $ownerScopeType, ')
          ..write('ownerScopeId: $ownerScopeId, ')
          ..write('remoteId: $remoteId, ')
          ..write('title: $title, ')
          ..write('subtitle: $subtitle, ')
          ..write('previewImageUrl: $previewImageUrl, ')
          ..write('purchasedAt: $purchasedAt, ')
          ..write('unitPricePkr: $unitPricePkr, ')
          ..write('categoryId: $categoryId, ')
          ..write('paidArchitectureTermsCsv: $paidArchitectureTermsCsv, ')
          ..write('architectureFullPricePkr: $architectureFullPricePkr, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    productId,
    ownerScopeType,
    ownerScopeId,
    remoteId,
    title,
    subtitle,
    previewImageUrl,
    purchasedAt,
    unitPricePkr,
    categoryId,
    paidArchitectureTermsCsv,
    architectureFullPricePkr,
    syncStatus,
    createdAt,
    updatedAt,
    syncedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HomeownerPurchasedAssetRecord &&
          other.productId == this.productId &&
          other.ownerScopeType == this.ownerScopeType &&
          other.ownerScopeId == this.ownerScopeId &&
          other.remoteId == this.remoteId &&
          other.title == this.title &&
          other.subtitle == this.subtitle &&
          other.previewImageUrl == this.previewImageUrl &&
          other.purchasedAt == this.purchasedAt &&
          other.unitPricePkr == this.unitPricePkr &&
          other.categoryId == this.categoryId &&
          other.paidArchitectureTermsCsv == this.paidArchitectureTermsCsv &&
          other.architectureFullPricePkr == this.architectureFullPricePkr &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.syncedAt == this.syncedAt &&
          other.deletedAt == this.deletedAt);
}

class HomeownerPurchasedAssetRecordsCompanion
    extends UpdateCompanion<HomeownerPurchasedAssetRecord> {
  final Value<String> productId;
  final Value<String> ownerScopeType;
  final Value<String> ownerScopeId;
  final Value<String?> remoteId;
  final Value<String> title;
  final Value<String> subtitle;
  final Value<String> previewImageUrl;
  final Value<DateTime?> purchasedAt;
  final Value<int?> unitPricePkr;
  final Value<String?> categoryId;
  final Value<String?> paidArchitectureTermsCsv;
  final Value<int?> architectureFullPricePkr;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> syncedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const HomeownerPurchasedAssetRecordsCompanion({
    this.productId = const Value.absent(),
    this.ownerScopeType = const Value.absent(),
    this.ownerScopeId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.title = const Value.absent(),
    this.subtitle = const Value.absent(),
    this.previewImageUrl = const Value.absent(),
    this.purchasedAt = const Value.absent(),
    this.unitPricePkr = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.paidArchitectureTermsCsv = const Value.absent(),
    this.architectureFullPricePkr = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HomeownerPurchasedAssetRecordsCompanion.insert({
    required String productId,
    required String ownerScopeType,
    required String ownerScopeId,
    this.remoteId = const Value.absent(),
    required String title,
    required String subtitle,
    required String previewImageUrl,
    this.purchasedAt = const Value.absent(),
    this.unitPricePkr = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.paidArchitectureTermsCsv = const Value.absent(),
    this.architectureFullPricePkr = const Value.absent(),
    required String syncStatus,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.syncedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : productId = Value(productId),
       ownerScopeType = Value(ownerScopeType),
       ownerScopeId = Value(ownerScopeId),
       title = Value(title),
       subtitle = Value(subtitle),
       previewImageUrl = Value(previewImageUrl),
       syncStatus = Value(syncStatus),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<HomeownerPurchasedAssetRecord> custom({
    Expression<String>? productId,
    Expression<String>? ownerScopeType,
    Expression<String>? ownerScopeId,
    Expression<String>? remoteId,
    Expression<String>? title,
    Expression<String>? subtitle,
    Expression<String>? previewImageUrl,
    Expression<DateTime>? purchasedAt,
    Expression<int>? unitPricePkr,
    Expression<String>? categoryId,
    Expression<String>? paidArchitectureTermsCsv,
    Expression<int>? architectureFullPricePkr,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? syncedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (productId != null) 'product_id': productId,
      if (ownerScopeType != null) 'owner_scope_type': ownerScopeType,
      if (ownerScopeId != null) 'owner_scope_id': ownerScopeId,
      if (remoteId != null) 'remote_id': remoteId,
      if (title != null) 'title': title,
      if (subtitle != null) 'subtitle': subtitle,
      if (previewImageUrl != null) 'preview_image_url': previewImageUrl,
      if (purchasedAt != null) 'purchased_at': purchasedAt,
      if (unitPricePkr != null) 'unit_price_pkr': unitPricePkr,
      if (categoryId != null) 'category_id': categoryId,
      if (paidArchitectureTermsCsv != null)
        'paid_architecture_terms_csv': paidArchitectureTermsCsv,
      if (architectureFullPricePkr != null)
        'architecture_full_price_pkr': architectureFullPricePkr,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HomeownerPurchasedAssetRecordsCompanion copyWith({
    Value<String>? productId,
    Value<String>? ownerScopeType,
    Value<String>? ownerScopeId,
    Value<String?>? remoteId,
    Value<String>? title,
    Value<String>? subtitle,
    Value<String>? previewImageUrl,
    Value<DateTime?>? purchasedAt,
    Value<int?>? unitPricePkr,
    Value<String?>? categoryId,
    Value<String?>? paidArchitectureTermsCsv,
    Value<int?>? architectureFullPricePkr,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? syncedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return HomeownerPurchasedAssetRecordsCompanion(
      productId: productId ?? this.productId,
      ownerScopeType: ownerScopeType ?? this.ownerScopeType,
      ownerScopeId: ownerScopeId ?? this.ownerScopeId,
      remoteId: remoteId ?? this.remoteId,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      previewImageUrl: previewImageUrl ?? this.previewImageUrl,
      purchasedAt: purchasedAt ?? this.purchasedAt,
      unitPricePkr: unitPricePkr ?? this.unitPricePkr,
      categoryId: categoryId ?? this.categoryId,
      paidArchitectureTermsCsv:
          paidArchitectureTermsCsv ?? this.paidArchitectureTermsCsv,
      architectureFullPricePkr:
          architectureFullPricePkr ?? this.architectureFullPricePkr,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (ownerScopeType.present) {
      map['owner_scope_type'] = Variable<String>(ownerScopeType.value);
    }
    if (ownerScopeId.present) {
      map['owner_scope_id'] = Variable<String>(ownerScopeId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (subtitle.present) {
      map['subtitle'] = Variable<String>(subtitle.value);
    }
    if (previewImageUrl.present) {
      map['preview_image_url'] = Variable<String>(previewImageUrl.value);
    }
    if (purchasedAt.present) {
      map['purchased_at'] = Variable<DateTime>(purchasedAt.value);
    }
    if (unitPricePkr.present) {
      map['unit_price_pkr'] = Variable<int>(unitPricePkr.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (paidArchitectureTermsCsv.present) {
      map['paid_architecture_terms_csv'] = Variable<String>(
        paidArchitectureTermsCsv.value,
      );
    }
    if (architectureFullPricePkr.present) {
      map['architecture_full_price_pkr'] = Variable<int>(
        architectureFullPricePkr.value,
      );
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HomeownerPurchasedAssetRecordsCompanion(')
          ..write('productId: $productId, ')
          ..write('ownerScopeType: $ownerScopeType, ')
          ..write('ownerScopeId: $ownerScopeId, ')
          ..write('remoteId: $remoteId, ')
          ..write('title: $title, ')
          ..write('subtitle: $subtitle, ')
          ..write('previewImageUrl: $previewImageUrl, ')
          ..write('purchasedAt: $purchasedAt, ')
          ..write('unitPricePkr: $unitPricePkr, ')
          ..write('categoryId: $categoryId, ')
          ..write('paidArchitectureTermsCsv: $paidArchitectureTermsCsv, ')
          ..write('architectureFullPricePkr: $architectureFullPricePkr, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HomeownerEstimateDraftRecordsTable extends HomeownerEstimateDraftRecords
    with
        TableInfo<
          $HomeownerEstimateDraftRecordsTable,
          HomeownerEstimateDraftRecord
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HomeownerEstimateDraftRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _draftIdMeta = const VerificationMeta(
    'draftId',
  );
  @override
  late final GeneratedColumn<String> draftId = GeneratedColumn<String>(
    'draft_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerScopeTypeMeta = const VerificationMeta(
    'ownerScopeType',
  );
  @override
  late final GeneratedColumn<String> ownerScopeType = GeneratedColumn<String>(
    'owner_scope_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerScopeIdMeta = const VerificationMeta(
    'ownerScopeId',
  );
  @override
  late final GeneratedColumn<String> ownerScopeId = GeneratedColumn<String>(
    'owner_scope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flowTypeMeta = const VerificationMeta(
    'flowType',
  );
  @override
  late final GeneratedColumn<String> flowType = GeneratedColumn<String>(
    'flow_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _draftKeyMeta = const VerificationMeta(
    'draftKey',
  );
  @override
  late final GeneratedColumn<String> draftKey = GeneratedColumn<String>(
    'draft_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _linkedEstimateLocalIdMeta =
      const VerificationMeta('linkedEstimateLocalId');
  @override
  late final GeneratedColumn<String> linkedEstimateLocalId =
      GeneratedColumn<String>(
        'linked_estimate_local_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    draftId,
    ownerScopeType,
    ownerScopeId,
    flowType,
    draftKey,
    linkedEstimateLocalId,
    payloadJson,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'homeowner_estimate_draft_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<HomeownerEstimateDraftRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('draft_id')) {
      context.handle(
        _draftIdMeta,
        draftId.isAcceptableOrUnknown(data['draft_id']!, _draftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_draftIdMeta);
    }
    if (data.containsKey('owner_scope_type')) {
      context.handle(
        _ownerScopeTypeMeta,
        ownerScopeType.isAcceptableOrUnknown(
          data['owner_scope_type']!,
          _ownerScopeTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerScopeTypeMeta);
    }
    if (data.containsKey('owner_scope_id')) {
      context.handle(
        _ownerScopeIdMeta,
        ownerScopeId.isAcceptableOrUnknown(
          data['owner_scope_id']!,
          _ownerScopeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerScopeIdMeta);
    }
    if (data.containsKey('flow_type')) {
      context.handle(
        _flowTypeMeta,
        flowType.isAcceptableOrUnknown(data['flow_type']!, _flowTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_flowTypeMeta);
    }
    if (data.containsKey('draft_key')) {
      context.handle(
        _draftKeyMeta,
        draftKey.isAcceptableOrUnknown(data['draft_key']!, _draftKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_draftKeyMeta);
    }
    if (data.containsKey('linked_estimate_local_id')) {
      context.handle(
        _linkedEstimateLocalIdMeta,
        linkedEstimateLocalId.isAcceptableOrUnknown(
          data['linked_estimate_local_id']!,
          _linkedEstimateLocalIdMeta,
        ),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    draftId,
    ownerScopeType,
    ownerScopeId,
  };
  @override
  HomeownerEstimateDraftRecord map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HomeownerEstimateDraftRecord(
      draftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_id'],
      )!,
      ownerScopeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_scope_type'],
      )!,
      ownerScopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_scope_id'],
      )!,
      flowType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flow_type'],
      )!,
      draftKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_key'],
      )!,
      linkedEstimateLocalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}linked_estimate_local_id'],
      ),
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $HomeownerEstimateDraftRecordsTable createAlias(String alias) {
    return $HomeownerEstimateDraftRecordsTable(attachedDatabase, alias);
  }
}

class HomeownerEstimateDraftRecord extends DataClass
    implements Insertable<HomeownerEstimateDraftRecord> {
  final String draftId;
  final String ownerScopeType;
  final String ownerScopeId;
  final String flowType;
  final String draftKey;
  final String? linkedEstimateLocalId;
  final String payloadJson;
  final DateTime createdAt;
  final DateTime updatedAt;
  const HomeownerEstimateDraftRecord({
    required this.draftId,
    required this.ownerScopeType,
    required this.ownerScopeId,
    required this.flowType,
    required this.draftKey,
    this.linkedEstimateLocalId,
    required this.payloadJson,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['draft_id'] = Variable<String>(draftId);
    map['owner_scope_type'] = Variable<String>(ownerScopeType);
    map['owner_scope_id'] = Variable<String>(ownerScopeId);
    map['flow_type'] = Variable<String>(flowType);
    map['draft_key'] = Variable<String>(draftKey);
    if (!nullToAbsent || linkedEstimateLocalId != null) {
      map['linked_estimate_local_id'] = Variable<String>(linkedEstimateLocalId);
    }
    map['payload_json'] = Variable<String>(payloadJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  HomeownerEstimateDraftRecordsCompanion toCompanion(bool nullToAbsent) {
    return HomeownerEstimateDraftRecordsCompanion(
      draftId: Value(draftId),
      ownerScopeType: Value(ownerScopeType),
      ownerScopeId: Value(ownerScopeId),
      flowType: Value(flowType),
      draftKey: Value(draftKey),
      linkedEstimateLocalId: linkedEstimateLocalId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedEstimateLocalId),
      payloadJson: Value(payloadJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory HomeownerEstimateDraftRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HomeownerEstimateDraftRecord(
      draftId: serializer.fromJson<String>(json['draftId']),
      ownerScopeType: serializer.fromJson<String>(json['ownerScopeType']),
      ownerScopeId: serializer.fromJson<String>(json['ownerScopeId']),
      flowType: serializer.fromJson<String>(json['flowType']),
      draftKey: serializer.fromJson<String>(json['draftKey']),
      linkedEstimateLocalId: serializer.fromJson<String?>(
        json['linkedEstimateLocalId'],
      ),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'draftId': serializer.toJson<String>(draftId),
      'ownerScopeType': serializer.toJson<String>(ownerScopeType),
      'ownerScopeId': serializer.toJson<String>(ownerScopeId),
      'flowType': serializer.toJson<String>(flowType),
      'draftKey': serializer.toJson<String>(draftKey),
      'linkedEstimateLocalId': serializer.toJson<String?>(
        linkedEstimateLocalId,
      ),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  HomeownerEstimateDraftRecord copyWith({
    String? draftId,
    String? ownerScopeType,
    String? ownerScopeId,
    String? flowType,
    String? draftKey,
    Value<String?> linkedEstimateLocalId = const Value.absent(),
    String? payloadJson,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => HomeownerEstimateDraftRecord(
    draftId: draftId ?? this.draftId,
    ownerScopeType: ownerScopeType ?? this.ownerScopeType,
    ownerScopeId: ownerScopeId ?? this.ownerScopeId,
    flowType: flowType ?? this.flowType,
    draftKey: draftKey ?? this.draftKey,
    linkedEstimateLocalId: linkedEstimateLocalId.present
        ? linkedEstimateLocalId.value
        : this.linkedEstimateLocalId,
    payloadJson: payloadJson ?? this.payloadJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  HomeownerEstimateDraftRecord copyWithCompanion(
    HomeownerEstimateDraftRecordsCompanion data,
  ) {
    return HomeownerEstimateDraftRecord(
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      ownerScopeType: data.ownerScopeType.present
          ? data.ownerScopeType.value
          : this.ownerScopeType,
      ownerScopeId: data.ownerScopeId.present
          ? data.ownerScopeId.value
          : this.ownerScopeId,
      flowType: data.flowType.present ? data.flowType.value : this.flowType,
      draftKey: data.draftKey.present ? data.draftKey.value : this.draftKey,
      linkedEstimateLocalId: data.linkedEstimateLocalId.present
          ? data.linkedEstimateLocalId.value
          : this.linkedEstimateLocalId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HomeownerEstimateDraftRecord(')
          ..write('draftId: $draftId, ')
          ..write('ownerScopeType: $ownerScopeType, ')
          ..write('ownerScopeId: $ownerScopeId, ')
          ..write('flowType: $flowType, ')
          ..write('draftKey: $draftKey, ')
          ..write('linkedEstimateLocalId: $linkedEstimateLocalId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    draftId,
    ownerScopeType,
    ownerScopeId,
    flowType,
    draftKey,
    linkedEstimateLocalId,
    payloadJson,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HomeownerEstimateDraftRecord &&
          other.draftId == this.draftId &&
          other.ownerScopeType == this.ownerScopeType &&
          other.ownerScopeId == this.ownerScopeId &&
          other.flowType == this.flowType &&
          other.draftKey == this.draftKey &&
          other.linkedEstimateLocalId == this.linkedEstimateLocalId &&
          other.payloadJson == this.payloadJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class HomeownerEstimateDraftRecordsCompanion
    extends UpdateCompanion<HomeownerEstimateDraftRecord> {
  final Value<String> draftId;
  final Value<String> ownerScopeType;
  final Value<String> ownerScopeId;
  final Value<String> flowType;
  final Value<String> draftKey;
  final Value<String?> linkedEstimateLocalId;
  final Value<String> payloadJson;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const HomeownerEstimateDraftRecordsCompanion({
    this.draftId = const Value.absent(),
    this.ownerScopeType = const Value.absent(),
    this.ownerScopeId = const Value.absent(),
    this.flowType = const Value.absent(),
    this.draftKey = const Value.absent(),
    this.linkedEstimateLocalId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HomeownerEstimateDraftRecordsCompanion.insert({
    required String draftId,
    required String ownerScopeType,
    required String ownerScopeId,
    required String flowType,
    required String draftKey,
    this.linkedEstimateLocalId = const Value.absent(),
    required String payloadJson,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : draftId = Value(draftId),
       ownerScopeType = Value(ownerScopeType),
       ownerScopeId = Value(ownerScopeId),
       flowType = Value(flowType),
       draftKey = Value(draftKey),
       payloadJson = Value(payloadJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<HomeownerEstimateDraftRecord> custom({
    Expression<String>? draftId,
    Expression<String>? ownerScopeType,
    Expression<String>? ownerScopeId,
    Expression<String>? flowType,
    Expression<String>? draftKey,
    Expression<String>? linkedEstimateLocalId,
    Expression<String>? payloadJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (draftId != null) 'draft_id': draftId,
      if (ownerScopeType != null) 'owner_scope_type': ownerScopeType,
      if (ownerScopeId != null) 'owner_scope_id': ownerScopeId,
      if (flowType != null) 'flow_type': flowType,
      if (draftKey != null) 'draft_key': draftKey,
      if (linkedEstimateLocalId != null)
        'linked_estimate_local_id': linkedEstimateLocalId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HomeownerEstimateDraftRecordsCompanion copyWith({
    Value<String>? draftId,
    Value<String>? ownerScopeType,
    Value<String>? ownerScopeId,
    Value<String>? flowType,
    Value<String>? draftKey,
    Value<String?>? linkedEstimateLocalId,
    Value<String>? payloadJson,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return HomeownerEstimateDraftRecordsCompanion(
      draftId: draftId ?? this.draftId,
      ownerScopeType: ownerScopeType ?? this.ownerScopeType,
      ownerScopeId: ownerScopeId ?? this.ownerScopeId,
      flowType: flowType ?? this.flowType,
      draftKey: draftKey ?? this.draftKey,
      linkedEstimateLocalId:
          linkedEstimateLocalId ?? this.linkedEstimateLocalId,
      payloadJson: payloadJson ?? this.payloadJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (draftId.present) {
      map['draft_id'] = Variable<String>(draftId.value);
    }
    if (ownerScopeType.present) {
      map['owner_scope_type'] = Variable<String>(ownerScopeType.value);
    }
    if (ownerScopeId.present) {
      map['owner_scope_id'] = Variable<String>(ownerScopeId.value);
    }
    if (flowType.present) {
      map['flow_type'] = Variable<String>(flowType.value);
    }
    if (draftKey.present) {
      map['draft_key'] = Variable<String>(draftKey.value);
    }
    if (linkedEstimateLocalId.present) {
      map['linked_estimate_local_id'] = Variable<String>(
        linkedEstimateLocalId.value,
      );
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HomeownerEstimateDraftRecordsCompanion(')
          ..write('draftId: $draftId, ')
          ..write('ownerScopeType: $ownerScopeType, ')
          ..write('ownerScopeId: $ownerScopeId, ')
          ..write('flowType: $flowType, ')
          ..write('draftKey: $draftKey, ')
          ..write('linkedEstimateLocalId: $linkedEstimateLocalId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HomeownerInspirationGalleryRecordsTable
    extends HomeownerInspirationGalleryRecords
    with
        TableInfo<
          $HomeownerInspirationGalleryRecordsTable,
          HomeownerInspirationGalleryRecord
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HomeownerInspirationGalleryRecordsTable(
    this.attachedDatabase, [
    this._alias,
  ]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceCollectionMeta = const VerificationMeta(
    'sourceCollection',
  );
  @override
  late final GeneratedColumn<String> sourceCollection = GeneratedColumn<String>(
    'source_collection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceDocumentIdMeta = const VerificationMeta(
    'sourceDocumentId',
  );
  @override
  late final GeneratedColumn<String> sourceDocumentId = GeneratedColumn<String>(
    'source_document_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tagMeta = const VerificationMeta('tag');
  @override
  late final GeneratedColumn<String> tag = GeneratedColumn<String>(
    'tag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _allTagsJsonMeta = const VerificationMeta(
    'allTagsJson',
  );
  @override
  late final GeneratedColumn<String> allTagsJson = GeneratedColumn<String>(
    'all_tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayTagsJsonMeta = const VerificationMeta(
    'displayTagsJson',
  );
  @override
  late final GeneratedColumn<String> displayTagsJson = GeneratedColumn<String>(
    'display_tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subCategoryMeta = const VerificationMeta(
    'subCategory',
  );
  @override
  late final GeneratedColumn<String> subCategory = GeneratedColumn<String>(
    'sub_category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subCategoryIdMeta = const VerificationMeta(
    'subCategoryId',
  );
  @override
  late final GeneratedColumn<String> subCategoryId = GeneratedColumn<String>(
    'sub_category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heroImageUrlMeta = const VerificationMeta(
    'heroImageUrl',
  );
  @override
  late final GeneratedColumn<String> heroImageUrl = GeneratedColumn<String>(
    'hero_image_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fallbackImageUrlMeta = const VerificationMeta(
    'fallbackImageUrl',
  );
  @override
  late final GeneratedColumn<String> fallbackImageUrl = GeneratedColumn<String>(
    'fallback_image_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _galleryImageUrlsJsonMeta =
      const VerificationMeta('galleryImageUrlsJson');
  @override
  late final GeneratedColumn<String> galleryImageUrlsJson =
      GeneratedColumn<String>(
        'gallery_image_urls_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _architectureImageKindsJsonMeta =
      const VerificationMeta('architectureImageKindsJson');
  @override
  late final GeneratedColumn<String> architectureImageKindsJson =
      GeneratedColumn<String>(
        'architecture_image_kinds_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _architectureLayoutLockedJsonMeta =
      const VerificationMeta('architectureLayoutLockedJson');
  @override
  late final GeneratedColumn<String> architectureLayoutLockedJson =
      GeneratedColumn<String>(
        'architecture_layout_locked_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _aspectRatioMeta = const VerificationMeta(
    'aspectRatio',
  );
  @override
  late final GeneratedColumn<double> aspectRatio = GeneratedColumn<double>(
    'aspect_ratio',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isArchitectureMeta = const VerificationMeta(
    'isArchitecture',
  );
  @override
  late final GeneratedColumn<bool> isArchitecture = GeneratedColumn<bool>(
    'is_architecture',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_architecture" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sourcePayloadJsonMeta = const VerificationMeta(
    'sourcePayloadJson',
  );
  @override
  late final GeneratedColumn<String> sourcePayloadJson =
      GeneratedColumn<String>(
        'source_payload_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _sourceUpdatedAtMeta = const VerificationMeta(
    'sourceUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> sourceUpdatedAt =
      GeneratedColumn<DateTime>(
        'source_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localId,
    sourceCollection,
    sourceDocumentId,
    title,
    tag,
    allTagsJson,
    displayTagsJson,
    description,
    category,
    categoryId,
    subCategory,
    subCategoryId,
    heroImageUrl,
    fallbackImageUrl,
    galleryImageUrlsJson,
    architectureImageKindsJson,
    architectureLayoutLockedJson,
    productId,
    aspectRatio,
    isArchitecture,
    sourcePayloadJson,
    sourceUpdatedAt,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'homeowner_inspiration_gallery_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<HomeownerInspirationGalleryRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('source_collection')) {
      context.handle(
        _sourceCollectionMeta,
        sourceCollection.isAcceptableOrUnknown(
          data['source_collection']!,
          _sourceCollectionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceCollectionMeta);
    }
    if (data.containsKey('source_document_id')) {
      context.handle(
        _sourceDocumentIdMeta,
        sourceDocumentId.isAcceptableOrUnknown(
          data['source_document_id']!,
          _sourceDocumentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceDocumentIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('tag')) {
      context.handle(
        _tagMeta,
        tag.isAcceptableOrUnknown(data['tag']!, _tagMeta),
      );
    } else if (isInserting) {
      context.missing(_tagMeta);
    }
    if (data.containsKey('all_tags_json')) {
      context.handle(
        _allTagsJsonMeta,
        allTagsJson.isAcceptableOrUnknown(
          data['all_tags_json']!,
          _allTagsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_allTagsJsonMeta);
    }
    if (data.containsKey('display_tags_json')) {
      context.handle(
        _displayTagsJsonMeta,
        displayTagsJson.isAcceptableOrUnknown(
          data['display_tags_json']!,
          _displayTagsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayTagsJsonMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('sub_category')) {
      context.handle(
        _subCategoryMeta,
        subCategory.isAcceptableOrUnknown(
          data['sub_category']!,
          _subCategoryMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subCategoryMeta);
    }
    if (data.containsKey('sub_category_id')) {
      context.handle(
        _subCategoryIdMeta,
        subCategoryId.isAcceptableOrUnknown(
          data['sub_category_id']!,
          _subCategoryIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subCategoryIdMeta);
    }
    if (data.containsKey('hero_image_url')) {
      context.handle(
        _heroImageUrlMeta,
        heroImageUrl.isAcceptableOrUnknown(
          data['hero_image_url']!,
          _heroImageUrlMeta,
        ),
      );
    }
    if (data.containsKey('fallback_image_url')) {
      context.handle(
        _fallbackImageUrlMeta,
        fallbackImageUrl.isAcceptableOrUnknown(
          data['fallback_image_url']!,
          _fallbackImageUrlMeta,
        ),
      );
    }
    if (data.containsKey('gallery_image_urls_json')) {
      context.handle(
        _galleryImageUrlsJsonMeta,
        galleryImageUrlsJson.isAcceptableOrUnknown(
          data['gallery_image_urls_json']!,
          _galleryImageUrlsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_galleryImageUrlsJsonMeta);
    }
    if (data.containsKey('architecture_image_kinds_json')) {
      context.handle(
        _architectureImageKindsJsonMeta,
        architectureImageKindsJson.isAcceptableOrUnknown(
          data['architecture_image_kinds_json']!,
          _architectureImageKindsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_architectureImageKindsJsonMeta);
    }
    if (data.containsKey('architecture_layout_locked_json')) {
      context.handle(
        _architectureLayoutLockedJsonMeta,
        architectureLayoutLockedJson.isAcceptableOrUnknown(
          data['architecture_layout_locked_json']!,
          _architectureLayoutLockedJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_architectureLayoutLockedJsonMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    }
    if (data.containsKey('aspect_ratio')) {
      context.handle(
        _aspectRatioMeta,
        aspectRatio.isAcceptableOrUnknown(
          data['aspect_ratio']!,
          _aspectRatioMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_aspectRatioMeta);
    }
    if (data.containsKey('is_architecture')) {
      context.handle(
        _isArchitectureMeta,
        isArchitecture.isAcceptableOrUnknown(
          data['is_architecture']!,
          _isArchitectureMeta,
        ),
      );
    }
    if (data.containsKey('source_payload_json')) {
      context.handle(
        _sourcePayloadJsonMeta,
        sourcePayloadJson.isAcceptableOrUnknown(
          data['source_payload_json']!,
          _sourcePayloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourcePayloadJsonMeta);
    }
    if (data.containsKey('source_updated_at')) {
      context.handle(
        _sourceUpdatedAtMeta,
        sourceUpdatedAt.isAcceptableOrUnknown(
          data['source_updated_at']!,
          _sourceUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localId};
  @override
  HomeownerInspirationGalleryRecord map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HomeownerInspirationGalleryRecord(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      sourceCollection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_collection'],
      )!,
      sourceDocumentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_document_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      tag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag'],
      )!,
      allTagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}all_tags_json'],
      )!,
      displayTagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_tags_json'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      subCategory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sub_category'],
      )!,
      subCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sub_category_id'],
      )!,
      heroImageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hero_image_url'],
      ),
      fallbackImageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fallback_image_url'],
      ),
      galleryImageUrlsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gallery_image_urls_json'],
      )!,
      architectureImageKindsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}architecture_image_kinds_json'],
      )!,
      architectureLayoutLockedJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}architecture_layout_locked_json'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      ),
      aspectRatio: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}aspect_ratio'],
      )!,
      isArchitecture: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_architecture'],
      )!,
      sourcePayloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_payload_json'],
      )!,
      sourceUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}source_updated_at'],
      ),
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $HomeownerInspirationGalleryRecordsTable createAlias(String alias) {
    return $HomeownerInspirationGalleryRecordsTable(attachedDatabase, alias);
  }
}

class HomeownerInspirationGalleryRecord extends DataClass
    implements Insertable<HomeownerInspirationGalleryRecord> {
  final String localId;
  final String sourceCollection;
  final String sourceDocumentId;
  final String title;
  final String tag;
  final String allTagsJson;
  final String displayTagsJson;
  final String description;
  final String category;
  final String categoryId;
  final String subCategory;
  final String subCategoryId;
  final String? heroImageUrl;
  final String? fallbackImageUrl;
  final String galleryImageUrlsJson;
  final String architectureImageKindsJson;
  final String architectureLayoutLockedJson;
  final String? productId;
  final double aspectRatio;
  final bool isArchitecture;
  final String sourcePayloadJson;
  final DateTime? sourceUpdatedAt;
  final DateTime cachedAt;
  const HomeownerInspirationGalleryRecord({
    required this.localId,
    required this.sourceCollection,
    required this.sourceDocumentId,
    required this.title,
    required this.tag,
    required this.allTagsJson,
    required this.displayTagsJson,
    required this.description,
    required this.category,
    required this.categoryId,
    required this.subCategory,
    required this.subCategoryId,
    this.heroImageUrl,
    this.fallbackImageUrl,
    required this.galleryImageUrlsJson,
    required this.architectureImageKindsJson,
    required this.architectureLayoutLockedJson,
    this.productId,
    required this.aspectRatio,
    required this.isArchitecture,
    required this.sourcePayloadJson,
    this.sourceUpdatedAt,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    map['source_collection'] = Variable<String>(sourceCollection);
    map['source_document_id'] = Variable<String>(sourceDocumentId);
    map['title'] = Variable<String>(title);
    map['tag'] = Variable<String>(tag);
    map['all_tags_json'] = Variable<String>(allTagsJson);
    map['display_tags_json'] = Variable<String>(displayTagsJson);
    map['description'] = Variable<String>(description);
    map['category'] = Variable<String>(category);
    map['category_id'] = Variable<String>(categoryId);
    map['sub_category'] = Variable<String>(subCategory);
    map['sub_category_id'] = Variable<String>(subCategoryId);
    if (!nullToAbsent || heroImageUrl != null) {
      map['hero_image_url'] = Variable<String>(heroImageUrl);
    }
    if (!nullToAbsent || fallbackImageUrl != null) {
      map['fallback_image_url'] = Variable<String>(fallbackImageUrl);
    }
    map['gallery_image_urls_json'] = Variable<String>(galleryImageUrlsJson);
    map['architecture_image_kinds_json'] = Variable<String>(
      architectureImageKindsJson,
    );
    map['architecture_layout_locked_json'] = Variable<String>(
      architectureLayoutLockedJson,
    );
    if (!nullToAbsent || productId != null) {
      map['product_id'] = Variable<String>(productId);
    }
    map['aspect_ratio'] = Variable<double>(aspectRatio);
    map['is_architecture'] = Variable<bool>(isArchitecture);
    map['source_payload_json'] = Variable<String>(sourcePayloadJson);
    if (!nullToAbsent || sourceUpdatedAt != null) {
      map['source_updated_at'] = Variable<DateTime>(sourceUpdatedAt);
    }
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  HomeownerInspirationGalleryRecordsCompanion toCompanion(bool nullToAbsent) {
    return HomeownerInspirationGalleryRecordsCompanion(
      localId: Value(localId),
      sourceCollection: Value(sourceCollection),
      sourceDocumentId: Value(sourceDocumentId),
      title: Value(title),
      tag: Value(tag),
      allTagsJson: Value(allTagsJson),
      displayTagsJson: Value(displayTagsJson),
      description: Value(description),
      category: Value(category),
      categoryId: Value(categoryId),
      subCategory: Value(subCategory),
      subCategoryId: Value(subCategoryId),
      heroImageUrl: heroImageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(heroImageUrl),
      fallbackImageUrl: fallbackImageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(fallbackImageUrl),
      galleryImageUrlsJson: Value(galleryImageUrlsJson),
      architectureImageKindsJson: Value(architectureImageKindsJson),
      architectureLayoutLockedJson: Value(architectureLayoutLockedJson),
      productId: productId == null && nullToAbsent
          ? const Value.absent()
          : Value(productId),
      aspectRatio: Value(aspectRatio),
      isArchitecture: Value(isArchitecture),
      sourcePayloadJson: Value(sourcePayloadJson),
      sourceUpdatedAt: sourceUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceUpdatedAt),
      cachedAt: Value(cachedAt),
    );
  }

  factory HomeownerInspirationGalleryRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HomeownerInspirationGalleryRecord(
      localId: serializer.fromJson<String>(json['localId']),
      sourceCollection: serializer.fromJson<String>(json['sourceCollection']),
      sourceDocumentId: serializer.fromJson<String>(json['sourceDocumentId']),
      title: serializer.fromJson<String>(json['title']),
      tag: serializer.fromJson<String>(json['tag']),
      allTagsJson: serializer.fromJson<String>(json['allTagsJson']),
      displayTagsJson: serializer.fromJson<String>(json['displayTagsJson']),
      description: serializer.fromJson<String>(json['description']),
      category: serializer.fromJson<String>(json['category']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      subCategory: serializer.fromJson<String>(json['subCategory']),
      subCategoryId: serializer.fromJson<String>(json['subCategoryId']),
      heroImageUrl: serializer.fromJson<String?>(json['heroImageUrl']),
      fallbackImageUrl: serializer.fromJson<String?>(json['fallbackImageUrl']),
      galleryImageUrlsJson: serializer.fromJson<String>(
        json['galleryImageUrlsJson'],
      ),
      architectureImageKindsJson: serializer.fromJson<String>(
        json['architectureImageKindsJson'],
      ),
      architectureLayoutLockedJson: serializer.fromJson<String>(
        json['architectureLayoutLockedJson'],
      ),
      productId: serializer.fromJson<String?>(json['productId']),
      aspectRatio: serializer.fromJson<double>(json['aspectRatio']),
      isArchitecture: serializer.fromJson<bool>(json['isArchitecture']),
      sourcePayloadJson: serializer.fromJson<String>(json['sourcePayloadJson']),
      sourceUpdatedAt: serializer.fromJson<DateTime?>(json['sourceUpdatedAt']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'sourceCollection': serializer.toJson<String>(sourceCollection),
      'sourceDocumentId': serializer.toJson<String>(sourceDocumentId),
      'title': serializer.toJson<String>(title),
      'tag': serializer.toJson<String>(tag),
      'allTagsJson': serializer.toJson<String>(allTagsJson),
      'displayTagsJson': serializer.toJson<String>(displayTagsJson),
      'description': serializer.toJson<String>(description),
      'category': serializer.toJson<String>(category),
      'categoryId': serializer.toJson<String>(categoryId),
      'subCategory': serializer.toJson<String>(subCategory),
      'subCategoryId': serializer.toJson<String>(subCategoryId),
      'heroImageUrl': serializer.toJson<String?>(heroImageUrl),
      'fallbackImageUrl': serializer.toJson<String?>(fallbackImageUrl),
      'galleryImageUrlsJson': serializer.toJson<String>(galleryImageUrlsJson),
      'architectureImageKindsJson': serializer.toJson<String>(
        architectureImageKindsJson,
      ),
      'architectureLayoutLockedJson': serializer.toJson<String>(
        architectureLayoutLockedJson,
      ),
      'productId': serializer.toJson<String?>(productId),
      'aspectRatio': serializer.toJson<double>(aspectRatio),
      'isArchitecture': serializer.toJson<bool>(isArchitecture),
      'sourcePayloadJson': serializer.toJson<String>(sourcePayloadJson),
      'sourceUpdatedAt': serializer.toJson<DateTime?>(sourceUpdatedAt),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  HomeownerInspirationGalleryRecord copyWith({
    String? localId,
    String? sourceCollection,
    String? sourceDocumentId,
    String? title,
    String? tag,
    String? allTagsJson,
    String? displayTagsJson,
    String? description,
    String? category,
    String? categoryId,
    String? subCategory,
    String? subCategoryId,
    Value<String?> heroImageUrl = const Value.absent(),
    Value<String?> fallbackImageUrl = const Value.absent(),
    String? galleryImageUrlsJson,
    String? architectureImageKindsJson,
    String? architectureLayoutLockedJson,
    Value<String?> productId = const Value.absent(),
    double? aspectRatio,
    bool? isArchitecture,
    String? sourcePayloadJson,
    Value<DateTime?> sourceUpdatedAt = const Value.absent(),
    DateTime? cachedAt,
  }) => HomeownerInspirationGalleryRecord(
    localId: localId ?? this.localId,
    sourceCollection: sourceCollection ?? this.sourceCollection,
    sourceDocumentId: sourceDocumentId ?? this.sourceDocumentId,
    title: title ?? this.title,
    tag: tag ?? this.tag,
    allTagsJson: allTagsJson ?? this.allTagsJson,
    displayTagsJson: displayTagsJson ?? this.displayTagsJson,
    description: description ?? this.description,
    category: category ?? this.category,
    categoryId: categoryId ?? this.categoryId,
    subCategory: subCategory ?? this.subCategory,
    subCategoryId: subCategoryId ?? this.subCategoryId,
    heroImageUrl: heroImageUrl.present ? heroImageUrl.value : this.heroImageUrl,
    fallbackImageUrl: fallbackImageUrl.present
        ? fallbackImageUrl.value
        : this.fallbackImageUrl,
    galleryImageUrlsJson: galleryImageUrlsJson ?? this.galleryImageUrlsJson,
    architectureImageKindsJson:
        architectureImageKindsJson ?? this.architectureImageKindsJson,
    architectureLayoutLockedJson:
        architectureLayoutLockedJson ?? this.architectureLayoutLockedJson,
    productId: productId.present ? productId.value : this.productId,
    aspectRatio: aspectRatio ?? this.aspectRatio,
    isArchitecture: isArchitecture ?? this.isArchitecture,
    sourcePayloadJson: sourcePayloadJson ?? this.sourcePayloadJson,
    sourceUpdatedAt: sourceUpdatedAt.present
        ? sourceUpdatedAt.value
        : this.sourceUpdatedAt,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  HomeownerInspirationGalleryRecord copyWithCompanion(
    HomeownerInspirationGalleryRecordsCompanion data,
  ) {
    return HomeownerInspirationGalleryRecord(
      localId: data.localId.present ? data.localId.value : this.localId,
      sourceCollection: data.sourceCollection.present
          ? data.sourceCollection.value
          : this.sourceCollection,
      sourceDocumentId: data.sourceDocumentId.present
          ? data.sourceDocumentId.value
          : this.sourceDocumentId,
      title: data.title.present ? data.title.value : this.title,
      tag: data.tag.present ? data.tag.value : this.tag,
      allTagsJson: data.allTagsJson.present
          ? data.allTagsJson.value
          : this.allTagsJson,
      displayTagsJson: data.displayTagsJson.present
          ? data.displayTagsJson.value
          : this.displayTagsJson,
      description: data.description.present
          ? data.description.value
          : this.description,
      category: data.category.present ? data.category.value : this.category,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      subCategory: data.subCategory.present
          ? data.subCategory.value
          : this.subCategory,
      subCategoryId: data.subCategoryId.present
          ? data.subCategoryId.value
          : this.subCategoryId,
      heroImageUrl: data.heroImageUrl.present
          ? data.heroImageUrl.value
          : this.heroImageUrl,
      fallbackImageUrl: data.fallbackImageUrl.present
          ? data.fallbackImageUrl.value
          : this.fallbackImageUrl,
      galleryImageUrlsJson: data.galleryImageUrlsJson.present
          ? data.galleryImageUrlsJson.value
          : this.galleryImageUrlsJson,
      architectureImageKindsJson: data.architectureImageKindsJson.present
          ? data.architectureImageKindsJson.value
          : this.architectureImageKindsJson,
      architectureLayoutLockedJson: data.architectureLayoutLockedJson.present
          ? data.architectureLayoutLockedJson.value
          : this.architectureLayoutLockedJson,
      productId: data.productId.present ? data.productId.value : this.productId,
      aspectRatio: data.aspectRatio.present
          ? data.aspectRatio.value
          : this.aspectRatio,
      isArchitecture: data.isArchitecture.present
          ? data.isArchitecture.value
          : this.isArchitecture,
      sourcePayloadJson: data.sourcePayloadJson.present
          ? data.sourcePayloadJson.value
          : this.sourcePayloadJson,
      sourceUpdatedAt: data.sourceUpdatedAt.present
          ? data.sourceUpdatedAt.value
          : this.sourceUpdatedAt,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HomeownerInspirationGalleryRecord(')
          ..write('localId: $localId, ')
          ..write('sourceCollection: $sourceCollection, ')
          ..write('sourceDocumentId: $sourceDocumentId, ')
          ..write('title: $title, ')
          ..write('tag: $tag, ')
          ..write('allTagsJson: $allTagsJson, ')
          ..write('displayTagsJson: $displayTagsJson, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('categoryId: $categoryId, ')
          ..write('subCategory: $subCategory, ')
          ..write('subCategoryId: $subCategoryId, ')
          ..write('heroImageUrl: $heroImageUrl, ')
          ..write('fallbackImageUrl: $fallbackImageUrl, ')
          ..write('galleryImageUrlsJson: $galleryImageUrlsJson, ')
          ..write('architectureImageKindsJson: $architectureImageKindsJson, ')
          ..write(
            'architectureLayoutLockedJson: $architectureLayoutLockedJson, ',
          )
          ..write('productId: $productId, ')
          ..write('aspectRatio: $aspectRatio, ')
          ..write('isArchitecture: $isArchitecture, ')
          ..write('sourcePayloadJson: $sourcePayloadJson, ')
          ..write('sourceUpdatedAt: $sourceUpdatedAt, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    localId,
    sourceCollection,
    sourceDocumentId,
    title,
    tag,
    allTagsJson,
    displayTagsJson,
    description,
    category,
    categoryId,
    subCategory,
    subCategoryId,
    heroImageUrl,
    fallbackImageUrl,
    galleryImageUrlsJson,
    architectureImageKindsJson,
    architectureLayoutLockedJson,
    productId,
    aspectRatio,
    isArchitecture,
    sourcePayloadJson,
    sourceUpdatedAt,
    cachedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HomeownerInspirationGalleryRecord &&
          other.localId == this.localId &&
          other.sourceCollection == this.sourceCollection &&
          other.sourceDocumentId == this.sourceDocumentId &&
          other.title == this.title &&
          other.tag == this.tag &&
          other.allTagsJson == this.allTagsJson &&
          other.displayTagsJson == this.displayTagsJson &&
          other.description == this.description &&
          other.category == this.category &&
          other.categoryId == this.categoryId &&
          other.subCategory == this.subCategory &&
          other.subCategoryId == this.subCategoryId &&
          other.heroImageUrl == this.heroImageUrl &&
          other.fallbackImageUrl == this.fallbackImageUrl &&
          other.galleryImageUrlsJson == this.galleryImageUrlsJson &&
          other.architectureImageKindsJson == this.architectureImageKindsJson &&
          other.architectureLayoutLockedJson ==
              this.architectureLayoutLockedJson &&
          other.productId == this.productId &&
          other.aspectRatio == this.aspectRatio &&
          other.isArchitecture == this.isArchitecture &&
          other.sourcePayloadJson == this.sourcePayloadJson &&
          other.sourceUpdatedAt == this.sourceUpdatedAt &&
          other.cachedAt == this.cachedAt);
}

class HomeownerInspirationGalleryRecordsCompanion
    extends UpdateCompanion<HomeownerInspirationGalleryRecord> {
  final Value<String> localId;
  final Value<String> sourceCollection;
  final Value<String> sourceDocumentId;
  final Value<String> title;
  final Value<String> tag;
  final Value<String> allTagsJson;
  final Value<String> displayTagsJson;
  final Value<String> description;
  final Value<String> category;
  final Value<String> categoryId;
  final Value<String> subCategory;
  final Value<String> subCategoryId;
  final Value<String?> heroImageUrl;
  final Value<String?> fallbackImageUrl;
  final Value<String> galleryImageUrlsJson;
  final Value<String> architectureImageKindsJson;
  final Value<String> architectureLayoutLockedJson;
  final Value<String?> productId;
  final Value<double> aspectRatio;
  final Value<bool> isArchitecture;
  final Value<String> sourcePayloadJson;
  final Value<DateTime?> sourceUpdatedAt;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const HomeownerInspirationGalleryRecordsCompanion({
    this.localId = const Value.absent(),
    this.sourceCollection = const Value.absent(),
    this.sourceDocumentId = const Value.absent(),
    this.title = const Value.absent(),
    this.tag = const Value.absent(),
    this.allTagsJson = const Value.absent(),
    this.displayTagsJson = const Value.absent(),
    this.description = const Value.absent(),
    this.category = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.subCategory = const Value.absent(),
    this.subCategoryId = const Value.absent(),
    this.heroImageUrl = const Value.absent(),
    this.fallbackImageUrl = const Value.absent(),
    this.galleryImageUrlsJson = const Value.absent(),
    this.architectureImageKindsJson = const Value.absent(),
    this.architectureLayoutLockedJson = const Value.absent(),
    this.productId = const Value.absent(),
    this.aspectRatio = const Value.absent(),
    this.isArchitecture = const Value.absent(),
    this.sourcePayloadJson = const Value.absent(),
    this.sourceUpdatedAt = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HomeownerInspirationGalleryRecordsCompanion.insert({
    required String localId,
    required String sourceCollection,
    required String sourceDocumentId,
    required String title,
    required String tag,
    required String allTagsJson,
    required String displayTagsJson,
    required String description,
    required String category,
    required String categoryId,
    required String subCategory,
    required String subCategoryId,
    this.heroImageUrl = const Value.absent(),
    this.fallbackImageUrl = const Value.absent(),
    required String galleryImageUrlsJson,
    required String architectureImageKindsJson,
    required String architectureLayoutLockedJson,
    this.productId = const Value.absent(),
    required double aspectRatio,
    this.isArchitecture = const Value.absent(),
    required String sourcePayloadJson,
    this.sourceUpdatedAt = const Value.absent(),
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       sourceCollection = Value(sourceCollection),
       sourceDocumentId = Value(sourceDocumentId),
       title = Value(title),
       tag = Value(tag),
       allTagsJson = Value(allTagsJson),
       displayTagsJson = Value(displayTagsJson),
       description = Value(description),
       category = Value(category),
       categoryId = Value(categoryId),
       subCategory = Value(subCategory),
       subCategoryId = Value(subCategoryId),
       galleryImageUrlsJson = Value(galleryImageUrlsJson),
       architectureImageKindsJson = Value(architectureImageKindsJson),
       architectureLayoutLockedJson = Value(architectureLayoutLockedJson),
       aspectRatio = Value(aspectRatio),
       sourcePayloadJson = Value(sourcePayloadJson),
       cachedAt = Value(cachedAt);
  static Insertable<HomeownerInspirationGalleryRecord> custom({
    Expression<String>? localId,
    Expression<String>? sourceCollection,
    Expression<String>? sourceDocumentId,
    Expression<String>? title,
    Expression<String>? tag,
    Expression<String>? allTagsJson,
    Expression<String>? displayTagsJson,
    Expression<String>? description,
    Expression<String>? category,
    Expression<String>? categoryId,
    Expression<String>? subCategory,
    Expression<String>? subCategoryId,
    Expression<String>? heroImageUrl,
    Expression<String>? fallbackImageUrl,
    Expression<String>? galleryImageUrlsJson,
    Expression<String>? architectureImageKindsJson,
    Expression<String>? architectureLayoutLockedJson,
    Expression<String>? productId,
    Expression<double>? aspectRatio,
    Expression<bool>? isArchitecture,
    Expression<String>? sourcePayloadJson,
    Expression<DateTime>? sourceUpdatedAt,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (sourceCollection != null) 'source_collection': sourceCollection,
      if (sourceDocumentId != null) 'source_document_id': sourceDocumentId,
      if (title != null) 'title': title,
      if (tag != null) 'tag': tag,
      if (allTagsJson != null) 'all_tags_json': allTagsJson,
      if (displayTagsJson != null) 'display_tags_json': displayTagsJson,
      if (description != null) 'description': description,
      if (category != null) 'category': category,
      if (categoryId != null) 'category_id': categoryId,
      if (subCategory != null) 'sub_category': subCategory,
      if (subCategoryId != null) 'sub_category_id': subCategoryId,
      if (heroImageUrl != null) 'hero_image_url': heroImageUrl,
      if (fallbackImageUrl != null) 'fallback_image_url': fallbackImageUrl,
      if (galleryImageUrlsJson != null)
        'gallery_image_urls_json': galleryImageUrlsJson,
      if (architectureImageKindsJson != null)
        'architecture_image_kinds_json': architectureImageKindsJson,
      if (architectureLayoutLockedJson != null)
        'architecture_layout_locked_json': architectureLayoutLockedJson,
      if (productId != null) 'product_id': productId,
      if (aspectRatio != null) 'aspect_ratio': aspectRatio,
      if (isArchitecture != null) 'is_architecture': isArchitecture,
      if (sourcePayloadJson != null) 'source_payload_json': sourcePayloadJson,
      if (sourceUpdatedAt != null) 'source_updated_at': sourceUpdatedAt,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HomeownerInspirationGalleryRecordsCompanion copyWith({
    Value<String>? localId,
    Value<String>? sourceCollection,
    Value<String>? sourceDocumentId,
    Value<String>? title,
    Value<String>? tag,
    Value<String>? allTagsJson,
    Value<String>? displayTagsJson,
    Value<String>? description,
    Value<String>? category,
    Value<String>? categoryId,
    Value<String>? subCategory,
    Value<String>? subCategoryId,
    Value<String?>? heroImageUrl,
    Value<String?>? fallbackImageUrl,
    Value<String>? galleryImageUrlsJson,
    Value<String>? architectureImageKindsJson,
    Value<String>? architectureLayoutLockedJson,
    Value<String?>? productId,
    Value<double>? aspectRatio,
    Value<bool>? isArchitecture,
    Value<String>? sourcePayloadJson,
    Value<DateTime?>? sourceUpdatedAt,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return HomeownerInspirationGalleryRecordsCompanion(
      localId: localId ?? this.localId,
      sourceCollection: sourceCollection ?? this.sourceCollection,
      sourceDocumentId: sourceDocumentId ?? this.sourceDocumentId,
      title: title ?? this.title,
      tag: tag ?? this.tag,
      allTagsJson: allTagsJson ?? this.allTagsJson,
      displayTagsJson: displayTagsJson ?? this.displayTagsJson,
      description: description ?? this.description,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      subCategory: subCategory ?? this.subCategory,
      subCategoryId: subCategoryId ?? this.subCategoryId,
      heroImageUrl: heroImageUrl ?? this.heroImageUrl,
      fallbackImageUrl: fallbackImageUrl ?? this.fallbackImageUrl,
      galleryImageUrlsJson: galleryImageUrlsJson ?? this.galleryImageUrlsJson,
      architectureImageKindsJson:
          architectureImageKindsJson ?? this.architectureImageKindsJson,
      architectureLayoutLockedJson:
          architectureLayoutLockedJson ?? this.architectureLayoutLockedJson,
      productId: productId ?? this.productId,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      isArchitecture: isArchitecture ?? this.isArchitecture,
      sourcePayloadJson: sourcePayloadJson ?? this.sourcePayloadJson,
      sourceUpdatedAt: sourceUpdatedAt ?? this.sourceUpdatedAt,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (sourceCollection.present) {
      map['source_collection'] = Variable<String>(sourceCollection.value);
    }
    if (sourceDocumentId.present) {
      map['source_document_id'] = Variable<String>(sourceDocumentId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (tag.present) {
      map['tag'] = Variable<String>(tag.value);
    }
    if (allTagsJson.present) {
      map['all_tags_json'] = Variable<String>(allTagsJson.value);
    }
    if (displayTagsJson.present) {
      map['display_tags_json'] = Variable<String>(displayTagsJson.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (subCategory.present) {
      map['sub_category'] = Variable<String>(subCategory.value);
    }
    if (subCategoryId.present) {
      map['sub_category_id'] = Variable<String>(subCategoryId.value);
    }
    if (heroImageUrl.present) {
      map['hero_image_url'] = Variable<String>(heroImageUrl.value);
    }
    if (fallbackImageUrl.present) {
      map['fallback_image_url'] = Variable<String>(fallbackImageUrl.value);
    }
    if (galleryImageUrlsJson.present) {
      map['gallery_image_urls_json'] = Variable<String>(
        galleryImageUrlsJson.value,
      );
    }
    if (architectureImageKindsJson.present) {
      map['architecture_image_kinds_json'] = Variable<String>(
        architectureImageKindsJson.value,
      );
    }
    if (architectureLayoutLockedJson.present) {
      map['architecture_layout_locked_json'] = Variable<String>(
        architectureLayoutLockedJson.value,
      );
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (aspectRatio.present) {
      map['aspect_ratio'] = Variable<double>(aspectRatio.value);
    }
    if (isArchitecture.present) {
      map['is_architecture'] = Variable<bool>(isArchitecture.value);
    }
    if (sourcePayloadJson.present) {
      map['source_payload_json'] = Variable<String>(sourcePayloadJson.value);
    }
    if (sourceUpdatedAt.present) {
      map['source_updated_at'] = Variable<DateTime>(sourceUpdatedAt.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HomeownerInspirationGalleryRecordsCompanion(')
          ..write('localId: $localId, ')
          ..write('sourceCollection: $sourceCollection, ')
          ..write('sourceDocumentId: $sourceDocumentId, ')
          ..write('title: $title, ')
          ..write('tag: $tag, ')
          ..write('allTagsJson: $allTagsJson, ')
          ..write('displayTagsJson: $displayTagsJson, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('categoryId: $categoryId, ')
          ..write('subCategory: $subCategory, ')
          ..write('subCategoryId: $subCategoryId, ')
          ..write('heroImageUrl: $heroImageUrl, ')
          ..write('fallbackImageUrl: $fallbackImageUrl, ')
          ..write('galleryImageUrlsJson: $galleryImageUrlsJson, ')
          ..write('architectureImageKindsJson: $architectureImageKindsJson, ')
          ..write(
            'architectureLayoutLockedJson: $architectureLayoutLockedJson, ',
          )
          ..write('productId: $productId, ')
          ..write('aspectRatio: $aspectRatio, ')
          ..write('isArchitecture: $isArchitecture, ')
          ..write('sourcePayloadJson: $sourcePayloadJson, ')
          ..write('sourceUpdatedAt: $sourceUpdatedAt, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncTaskRecordsTable extends SyncTaskRecords
    with TableInfo<$SyncTaskRecordsTable, SyncTaskRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncTaskRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerScopeTypeMeta = const VerificationMeta(
    'ownerScopeType',
  );
  @override
  late final GeneratedColumn<String> ownerScopeType = GeneratedColumn<String>(
    'owner_scope_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerScopeIdMeta = const VerificationMeta(
    'ownerScopeId',
  );
  @override
  late final GeneratedColumn<String> ownerScopeId = GeneratedColumn<String>(
    'owner_scope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityLocalIdMeta = const VerificationMeta(
    'entityLocalId',
  );
  @override
  late final GeneratedColumn<String> entityLocalId = GeneratedColumn<String>(
    'entity_local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
    'next_retry_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dependencyKeyMeta = const VerificationMeta(
    'dependencyKey',
  );
  @override
  late final GeneratedColumn<String> dependencyKey = GeneratedColumn<String>(
    'dependency_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorCodeMeta = const VerificationMeta(
    'lastErrorCode',
  );
  @override
  late final GeneratedColumn<String> lastErrorCode = GeneratedColumn<String>(
    'last_error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMessageMeta = const VerificationMeta(
    'lastErrorMessage',
  );
  @override
  late final GeneratedColumn<String> lastErrorMessage = GeneratedColumn<String>(
    'last_error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerScopeType,
    ownerScopeId,
    entityType,
    entityLocalId,
    remoteId,
    operation,
    status,
    payloadJson,
    idempotencyKey,
    retryCount,
    nextRetryAt,
    dependencyKey,
    lastErrorCode,
    lastErrorMessage,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_task_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncTaskRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_scope_type')) {
      context.handle(
        _ownerScopeTypeMeta,
        ownerScopeType.isAcceptableOrUnknown(
          data['owner_scope_type']!,
          _ownerScopeTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerScopeTypeMeta);
    }
    if (data.containsKey('owner_scope_id')) {
      context.handle(
        _ownerScopeIdMeta,
        ownerScopeId.isAcceptableOrUnknown(
          data['owner_scope_id']!,
          _ownerScopeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ownerScopeIdMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_local_id')) {
      context.handle(
        _entityLocalIdMeta,
        entityLocalId.isAcceptableOrUnknown(
          data['entity_local_id']!,
          _entityLocalIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_entityLocalIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    }
    if (data.containsKey('dependency_key')) {
      context.handle(
        _dependencyKeyMeta,
        dependencyKey.isAcceptableOrUnknown(
          data['dependency_key']!,
          _dependencyKeyMeta,
        ),
      );
    }
    if (data.containsKey('last_error_code')) {
      context.handle(
        _lastErrorCodeMeta,
        lastErrorCode.isAcceptableOrUnknown(
          data['last_error_code']!,
          _lastErrorCodeMeta,
        ),
      );
    }
    if (data.containsKey('last_error_message')) {
      context.handle(
        _lastErrorMessageMeta,
        lastErrorMessage.isAcceptableOrUnknown(
          data['last_error_message']!,
          _lastErrorMessageMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncTaskRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncTaskRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerScopeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_scope_type'],
      )!,
      ownerScopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_scope_id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityLocalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_local_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      ),
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at'],
      ),
      dependencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dependency_key'],
      ),
      lastErrorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_code'],
      ),
      lastErrorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_message'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SyncTaskRecordsTable createAlias(String alias) {
    return $SyncTaskRecordsTable(attachedDatabase, alias);
  }
}

class SyncTaskRecord extends DataClass implements Insertable<SyncTaskRecord> {
  final String id;
  final String ownerScopeType;
  final String ownerScopeId;
  final String entityType;
  final String entityLocalId;
  final String? remoteId;
  final String operation;
  final String status;
  final String? payloadJson;
  final String idempotencyKey;
  final int retryCount;
  final DateTime? nextRetryAt;
  final String? dependencyKey;
  final String? lastErrorCode;
  final String? lastErrorMessage;
  final DateTime createdAt;
  final DateTime updatedAt;
  const SyncTaskRecord({
    required this.id,
    required this.ownerScopeType,
    required this.ownerScopeId,
    required this.entityType,
    required this.entityLocalId,
    this.remoteId,
    required this.operation,
    required this.status,
    this.payloadJson,
    required this.idempotencyKey,
    required this.retryCount,
    this.nextRetryAt,
    this.dependencyKey,
    this.lastErrorCode,
    this.lastErrorMessage,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_scope_type'] = Variable<String>(ownerScopeType);
    map['owner_scope_id'] = Variable<String>(ownerScopeId);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_local_id'] = Variable<String>(entityLocalId);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    map['operation'] = Variable<String>(operation);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || payloadJson != null) {
      map['payload_json'] = Variable<String>(payloadJson);
    }
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || nextRetryAt != null) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    }
    if (!nullToAbsent || dependencyKey != null) {
      map['dependency_key'] = Variable<String>(dependencyKey);
    }
    if (!nullToAbsent || lastErrorCode != null) {
      map['last_error_code'] = Variable<String>(lastErrorCode);
    }
    if (!nullToAbsent || lastErrorMessage != null) {
      map['last_error_message'] = Variable<String>(lastErrorMessage);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SyncTaskRecordsCompanion toCompanion(bool nullToAbsent) {
    return SyncTaskRecordsCompanion(
      id: Value(id),
      ownerScopeType: Value(ownerScopeType),
      ownerScopeId: Value(ownerScopeId),
      entityType: Value(entityType),
      entityLocalId: Value(entityLocalId),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      operation: Value(operation),
      status: Value(status),
      payloadJson: payloadJson == null && nullToAbsent
          ? const Value.absent()
          : Value(payloadJson),
      idempotencyKey: Value(idempotencyKey),
      retryCount: Value(retryCount),
      nextRetryAt: nextRetryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRetryAt),
      dependencyKey: dependencyKey == null && nullToAbsent
          ? const Value.absent()
          : Value(dependencyKey),
      lastErrorCode: lastErrorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorCode),
      lastErrorMessage: lastErrorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorMessage),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SyncTaskRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncTaskRecord(
      id: serializer.fromJson<String>(json['id']),
      ownerScopeType: serializer.fromJson<String>(json['ownerScopeType']),
      ownerScopeId: serializer.fromJson<String>(json['ownerScopeId']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityLocalId: serializer.fromJson<String>(json['entityLocalId']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      operation: serializer.fromJson<String>(json['operation']),
      status: serializer.fromJson<String>(json['status']),
      payloadJson: serializer.fromJson<String?>(json['payloadJson']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      nextRetryAt: serializer.fromJson<DateTime?>(json['nextRetryAt']),
      dependencyKey: serializer.fromJson<String?>(json['dependencyKey']),
      lastErrorCode: serializer.fromJson<String?>(json['lastErrorCode']),
      lastErrorMessage: serializer.fromJson<String?>(json['lastErrorMessage']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ownerScopeType': serializer.toJson<String>(ownerScopeType),
      'ownerScopeId': serializer.toJson<String>(ownerScopeId),
      'entityType': serializer.toJson<String>(entityType),
      'entityLocalId': serializer.toJson<String>(entityLocalId),
      'remoteId': serializer.toJson<String?>(remoteId),
      'operation': serializer.toJson<String>(operation),
      'status': serializer.toJson<String>(status),
      'payloadJson': serializer.toJson<String?>(payloadJson),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'retryCount': serializer.toJson<int>(retryCount),
      'nextRetryAt': serializer.toJson<DateTime?>(nextRetryAt),
      'dependencyKey': serializer.toJson<String?>(dependencyKey),
      'lastErrorCode': serializer.toJson<String?>(lastErrorCode),
      'lastErrorMessage': serializer.toJson<String?>(lastErrorMessage),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SyncTaskRecord copyWith({
    String? id,
    String? ownerScopeType,
    String? ownerScopeId,
    String? entityType,
    String? entityLocalId,
    Value<String?> remoteId = const Value.absent(),
    String? operation,
    String? status,
    Value<String?> payloadJson = const Value.absent(),
    String? idempotencyKey,
    int? retryCount,
    Value<DateTime?> nextRetryAt = const Value.absent(),
    Value<String?> dependencyKey = const Value.absent(),
    Value<String?> lastErrorCode = const Value.absent(),
    Value<String?> lastErrorMessage = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => SyncTaskRecord(
    id: id ?? this.id,
    ownerScopeType: ownerScopeType ?? this.ownerScopeType,
    ownerScopeId: ownerScopeId ?? this.ownerScopeId,
    entityType: entityType ?? this.entityType,
    entityLocalId: entityLocalId ?? this.entityLocalId,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    operation: operation ?? this.operation,
    status: status ?? this.status,
    payloadJson: payloadJson.present ? payloadJson.value : this.payloadJson,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    retryCount: retryCount ?? this.retryCount,
    nextRetryAt: nextRetryAt.present ? nextRetryAt.value : this.nextRetryAt,
    dependencyKey: dependencyKey.present
        ? dependencyKey.value
        : this.dependencyKey,
    lastErrorCode: lastErrorCode.present
        ? lastErrorCode.value
        : this.lastErrorCode,
    lastErrorMessage: lastErrorMessage.present
        ? lastErrorMessage.value
        : this.lastErrorMessage,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SyncTaskRecord copyWithCompanion(SyncTaskRecordsCompanion data) {
    return SyncTaskRecord(
      id: data.id.present ? data.id.value : this.id,
      ownerScopeType: data.ownerScopeType.present
          ? data.ownerScopeType.value
          : this.ownerScopeType,
      ownerScopeId: data.ownerScopeId.present
          ? data.ownerScopeId.value
          : this.ownerScopeId,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityLocalId: data.entityLocalId.present
          ? data.entityLocalId.value
          : this.entityLocalId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      operation: data.operation.present ? data.operation.value : this.operation,
      status: data.status.present ? data.status.value : this.status,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      dependencyKey: data.dependencyKey.present
          ? data.dependencyKey.value
          : this.dependencyKey,
      lastErrorCode: data.lastErrorCode.present
          ? data.lastErrorCode.value
          : this.lastErrorCode,
      lastErrorMessage: data.lastErrorMessage.present
          ? data.lastErrorMessage.value
          : this.lastErrorMessage,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncTaskRecord(')
          ..write('id: $id, ')
          ..write('ownerScopeType: $ownerScopeType, ')
          ..write('ownerScopeId: $ownerScopeId, ')
          ..write('entityType: $entityType, ')
          ..write('entityLocalId: $entityLocalId, ')
          ..write('remoteId: $remoteId, ')
          ..write('operation: $operation, ')
          ..write('status: $status, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('dependencyKey: $dependencyKey, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('lastErrorMessage: $lastErrorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerScopeType,
    ownerScopeId,
    entityType,
    entityLocalId,
    remoteId,
    operation,
    status,
    payloadJson,
    idempotencyKey,
    retryCount,
    nextRetryAt,
    dependencyKey,
    lastErrorCode,
    lastErrorMessage,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncTaskRecord &&
          other.id == this.id &&
          other.ownerScopeType == this.ownerScopeType &&
          other.ownerScopeId == this.ownerScopeId &&
          other.entityType == this.entityType &&
          other.entityLocalId == this.entityLocalId &&
          other.remoteId == this.remoteId &&
          other.operation == this.operation &&
          other.status == this.status &&
          other.payloadJson == this.payloadJson &&
          other.idempotencyKey == this.idempotencyKey &&
          other.retryCount == this.retryCount &&
          other.nextRetryAt == this.nextRetryAt &&
          other.dependencyKey == this.dependencyKey &&
          other.lastErrorCode == this.lastErrorCode &&
          other.lastErrorMessage == this.lastErrorMessage &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SyncTaskRecordsCompanion extends UpdateCompanion<SyncTaskRecord> {
  final Value<String> id;
  final Value<String> ownerScopeType;
  final Value<String> ownerScopeId;
  final Value<String> entityType;
  final Value<String> entityLocalId;
  final Value<String?> remoteId;
  final Value<String> operation;
  final Value<String> status;
  final Value<String?> payloadJson;
  final Value<String> idempotencyKey;
  final Value<int> retryCount;
  final Value<DateTime?> nextRetryAt;
  final Value<String?> dependencyKey;
  final Value<String?> lastErrorCode;
  final Value<String?> lastErrorMessage;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SyncTaskRecordsCompanion({
    this.id = const Value.absent(),
    this.ownerScopeType = const Value.absent(),
    this.ownerScopeId = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityLocalId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.operation = const Value.absent(),
    this.status = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.dependencyKey = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.lastErrorMessage = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncTaskRecordsCompanion.insert({
    required String id,
    required String ownerScopeType,
    required String ownerScopeId,
    required String entityType,
    required String entityLocalId,
    this.remoteId = const Value.absent(),
    required String operation,
    required String status,
    this.payloadJson = const Value.absent(),
    required String idempotencyKey,
    this.retryCount = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.dependencyKey = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.lastErrorMessage = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerScopeType = Value(ownerScopeType),
       ownerScopeId = Value(ownerScopeId),
       entityType = Value(entityType),
       entityLocalId = Value(entityLocalId),
       operation = Value(operation),
       status = Value(status),
       idempotencyKey = Value(idempotencyKey),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SyncTaskRecord> custom({
    Expression<String>? id,
    Expression<String>? ownerScopeType,
    Expression<String>? ownerScopeId,
    Expression<String>? entityType,
    Expression<String>? entityLocalId,
    Expression<String>? remoteId,
    Expression<String>? operation,
    Expression<String>? status,
    Expression<String>? payloadJson,
    Expression<String>? idempotencyKey,
    Expression<int>? retryCount,
    Expression<DateTime>? nextRetryAt,
    Expression<String>? dependencyKey,
    Expression<String>? lastErrorCode,
    Expression<String>? lastErrorMessage,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerScopeType != null) 'owner_scope_type': ownerScopeType,
      if (ownerScopeId != null) 'owner_scope_id': ownerScopeId,
      if (entityType != null) 'entity_type': entityType,
      if (entityLocalId != null) 'entity_local_id': entityLocalId,
      if (remoteId != null) 'remote_id': remoteId,
      if (operation != null) 'operation': operation,
      if (status != null) 'status': status,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (retryCount != null) 'retry_count': retryCount,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (dependencyKey != null) 'dependency_key': dependencyKey,
      if (lastErrorCode != null) 'last_error_code': lastErrorCode,
      if (lastErrorMessage != null) 'last_error_message': lastErrorMessage,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncTaskRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerScopeType,
    Value<String>? ownerScopeId,
    Value<String>? entityType,
    Value<String>? entityLocalId,
    Value<String?>? remoteId,
    Value<String>? operation,
    Value<String>? status,
    Value<String?>? payloadJson,
    Value<String>? idempotencyKey,
    Value<int>? retryCount,
    Value<DateTime?>? nextRetryAt,
    Value<String?>? dependencyKey,
    Value<String?>? lastErrorCode,
    Value<String?>? lastErrorMessage,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SyncTaskRecordsCompanion(
      id: id ?? this.id,
      ownerScopeType: ownerScopeType ?? this.ownerScopeType,
      ownerScopeId: ownerScopeId ?? this.ownerScopeId,
      entityType: entityType ?? this.entityType,
      entityLocalId: entityLocalId ?? this.entityLocalId,
      remoteId: remoteId ?? this.remoteId,
      operation: operation ?? this.operation,
      status: status ?? this.status,
      payloadJson: payloadJson ?? this.payloadJson,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      retryCount: retryCount ?? this.retryCount,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      dependencyKey: dependencyKey ?? this.dependencyKey,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
      lastErrorMessage: lastErrorMessage ?? this.lastErrorMessage,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerScopeType.present) {
      map['owner_scope_type'] = Variable<String>(ownerScopeType.value);
    }
    if (ownerScopeId.present) {
      map['owner_scope_id'] = Variable<String>(ownerScopeId.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityLocalId.present) {
      map['entity_local_id'] = Variable<String>(entityLocalId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (dependencyKey.present) {
      map['dependency_key'] = Variable<String>(dependencyKey.value);
    }
    if (lastErrorCode.present) {
      map['last_error_code'] = Variable<String>(lastErrorCode.value);
    }
    if (lastErrorMessage.present) {
      map['last_error_message'] = Variable<String>(lastErrorMessage.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncTaskRecordsCompanion(')
          ..write('id: $id, ')
          ..write('ownerScopeType: $ownerScopeType, ')
          ..write('ownerScopeId: $ownerScopeId, ')
          ..write('entityType: $entityType, ')
          ..write('entityLocalId: $entityLocalId, ')
          ..write('remoteId: $remoteId, ')
          ..write('operation: $operation, ')
          ..write('status: $status, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('dependencyKey: $dependencyKey, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('lastErrorMessage: $lastErrorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $HomeownerSavedEstimateRecordsTable homeownerSavedEstimateRecords =
      $HomeownerSavedEstimateRecordsTable(this);
  late final $HomeownerSavedDesignRecordsTable homeownerSavedDesignRecords =
      $HomeownerSavedDesignRecordsTable(this);
  late final $HomeownerPurchasedAssetRecordsTable
  homeownerPurchasedAssetRecords = $HomeownerPurchasedAssetRecordsTable(this);
  late final $HomeownerEstimateDraftRecordsTable homeownerEstimateDraftRecords =
      $HomeownerEstimateDraftRecordsTable(this);
  late final $HomeownerInspirationGalleryRecordsTable
  homeownerInspirationGalleryRecords = $HomeownerInspirationGalleryRecordsTable(
    this,
  );
  late final $SyncTaskRecordsTable syncTaskRecords = $SyncTaskRecordsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    homeownerSavedEstimateRecords,
    homeownerSavedDesignRecords,
    homeownerPurchasedAssetRecords,
    homeownerEstimateDraftRecords,
    homeownerInspirationGalleryRecords,
    syncTaskRecords,
  ];
}

typedef $$HomeownerSavedEstimateRecordsTableCreateCompanionBuilder =
    HomeownerSavedEstimateRecordsCompanion Function({
      required String localId,
      required String ownerScopeType,
      required String ownerScopeId,
      Value<String?> remoteId,
      required String title,
      Value<String?> folderIconId,
      Value<String?> flowLabel,
      required String detailPayloadJson,
      required String syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> syncedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$HomeownerSavedEstimateRecordsTableUpdateCompanionBuilder =
    HomeownerSavedEstimateRecordsCompanion Function({
      Value<String> localId,
      Value<String> ownerScopeType,
      Value<String> ownerScopeId,
      Value<String?> remoteId,
      Value<String> title,
      Value<String?> folderIconId,
      Value<String?> flowLabel,
      Value<String> detailPayloadJson,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> syncedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$HomeownerSavedEstimateRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $HomeownerSavedEstimateRecordsTable> {
  $$HomeownerSavedEstimateRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folderIconId => $composableBuilder(
    column: $table.folderIconId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flowLabel => $composableBuilder(
    column: $table.flowLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detailPayloadJson => $composableBuilder(
    column: $table.detailPayloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HomeownerSavedEstimateRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $HomeownerSavedEstimateRecordsTable> {
  $$HomeownerSavedEstimateRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folderIconId => $composableBuilder(
    column: $table.folderIconId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flowLabel => $composableBuilder(
    column: $table.flowLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detailPayloadJson => $composableBuilder(
    column: $table.detailPayloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HomeownerSavedEstimateRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HomeownerSavedEstimateRecordsTable> {
  $$HomeownerSavedEstimateRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get folderIconId => $composableBuilder(
    column: $table.folderIconId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get flowLabel =>
      $composableBuilder(column: $table.flowLabel, builder: (column) => column);

  GeneratedColumn<String> get detailPayloadJson => $composableBuilder(
    column: $table.detailPayloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$HomeownerSavedEstimateRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HomeownerSavedEstimateRecordsTable,
          HomeownerSavedEstimateRecord,
          $$HomeownerSavedEstimateRecordsTableFilterComposer,
          $$HomeownerSavedEstimateRecordsTableOrderingComposer,
          $$HomeownerSavedEstimateRecordsTableAnnotationComposer,
          $$HomeownerSavedEstimateRecordsTableCreateCompanionBuilder,
          $$HomeownerSavedEstimateRecordsTableUpdateCompanionBuilder,
          (
            HomeownerSavedEstimateRecord,
            BaseReferences<
              _$AppDatabase,
              $HomeownerSavedEstimateRecordsTable,
              HomeownerSavedEstimateRecord
            >,
          ),
          HomeownerSavedEstimateRecord,
          PrefetchHooks Function()
        > {
  $$HomeownerSavedEstimateRecordsTableTableManager(
    _$AppDatabase db,
    $HomeownerSavedEstimateRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HomeownerSavedEstimateRecordsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$HomeownerSavedEstimateRecordsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$HomeownerSavedEstimateRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<String> ownerScopeType = const Value.absent(),
                Value<String> ownerScopeId = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> folderIconId = const Value.absent(),
                Value<String?> flowLabel = const Value.absent(),
                Value<String> detailPayloadJson = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HomeownerSavedEstimateRecordsCompanion(
                localId: localId,
                ownerScopeType: ownerScopeType,
                ownerScopeId: ownerScopeId,
                remoteId: remoteId,
                title: title,
                folderIconId: folderIconId,
                flowLabel: flowLabel,
                detailPayloadJson: detailPayloadJson,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncedAt: syncedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                required String ownerScopeType,
                required String ownerScopeId,
                Value<String?> remoteId = const Value.absent(),
                required String title,
                Value<String?> folderIconId = const Value.absent(),
                Value<String?> flowLabel = const Value.absent(),
                required String detailPayloadJson,
                required String syncStatus,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HomeownerSavedEstimateRecordsCompanion.insert(
                localId: localId,
                ownerScopeType: ownerScopeType,
                ownerScopeId: ownerScopeId,
                remoteId: remoteId,
                title: title,
                folderIconId: folderIconId,
                flowLabel: flowLabel,
                detailPayloadJson: detailPayloadJson,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncedAt: syncedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HomeownerSavedEstimateRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HomeownerSavedEstimateRecordsTable,
      HomeownerSavedEstimateRecord,
      $$HomeownerSavedEstimateRecordsTableFilterComposer,
      $$HomeownerSavedEstimateRecordsTableOrderingComposer,
      $$HomeownerSavedEstimateRecordsTableAnnotationComposer,
      $$HomeownerSavedEstimateRecordsTableCreateCompanionBuilder,
      $$HomeownerSavedEstimateRecordsTableUpdateCompanionBuilder,
      (
        HomeownerSavedEstimateRecord,
        BaseReferences<
          _$AppDatabase,
          $HomeownerSavedEstimateRecordsTable,
          HomeownerSavedEstimateRecord
        >,
      ),
      HomeownerSavedEstimateRecord,
      PrefetchHooks Function()
    >;
typedef $$HomeownerSavedDesignRecordsTableCreateCompanionBuilder =
    HomeownerSavedDesignRecordsCompanion Function({
      required String designId,
      required String ownerScopeType,
      required String ownerScopeId,
      Value<String?> remoteId,
      required String title,
      required String previewImageUrl,
      Value<String?> productId,
      required String syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> syncedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$HomeownerSavedDesignRecordsTableUpdateCompanionBuilder =
    HomeownerSavedDesignRecordsCompanion Function({
      Value<String> designId,
      Value<String> ownerScopeType,
      Value<String> ownerScopeId,
      Value<String?> remoteId,
      Value<String> title,
      Value<String> previewImageUrl,
      Value<String?> productId,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> syncedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$HomeownerSavedDesignRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $HomeownerSavedDesignRecordsTable> {
  $$HomeownerSavedDesignRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get designId => $composableBuilder(
    column: $table.designId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previewImageUrl => $composableBuilder(
    column: $table.previewImageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HomeownerSavedDesignRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $HomeownerSavedDesignRecordsTable> {
  $$HomeownerSavedDesignRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get designId => $composableBuilder(
    column: $table.designId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previewImageUrl => $composableBuilder(
    column: $table.previewImageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HomeownerSavedDesignRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HomeownerSavedDesignRecordsTable> {
  $$HomeownerSavedDesignRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get designId =>
      $composableBuilder(column: $table.designId, builder: (column) => column);

  GeneratedColumn<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get previewImageUrl => $composableBuilder(
    column: $table.previewImageUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$HomeownerSavedDesignRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HomeownerSavedDesignRecordsTable,
          HomeownerSavedDesignRecord,
          $$HomeownerSavedDesignRecordsTableFilterComposer,
          $$HomeownerSavedDesignRecordsTableOrderingComposer,
          $$HomeownerSavedDesignRecordsTableAnnotationComposer,
          $$HomeownerSavedDesignRecordsTableCreateCompanionBuilder,
          $$HomeownerSavedDesignRecordsTableUpdateCompanionBuilder,
          (
            HomeownerSavedDesignRecord,
            BaseReferences<
              _$AppDatabase,
              $HomeownerSavedDesignRecordsTable,
              HomeownerSavedDesignRecord
            >,
          ),
          HomeownerSavedDesignRecord,
          PrefetchHooks Function()
        > {
  $$HomeownerSavedDesignRecordsTableTableManager(
    _$AppDatabase db,
    $HomeownerSavedDesignRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HomeownerSavedDesignRecordsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$HomeownerSavedDesignRecordsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$HomeownerSavedDesignRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> designId = const Value.absent(),
                Value<String> ownerScopeType = const Value.absent(),
                Value<String> ownerScopeId = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> previewImageUrl = const Value.absent(),
                Value<String?> productId = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HomeownerSavedDesignRecordsCompanion(
                designId: designId,
                ownerScopeType: ownerScopeType,
                ownerScopeId: ownerScopeId,
                remoteId: remoteId,
                title: title,
                previewImageUrl: previewImageUrl,
                productId: productId,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncedAt: syncedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String designId,
                required String ownerScopeType,
                required String ownerScopeId,
                Value<String?> remoteId = const Value.absent(),
                required String title,
                required String previewImageUrl,
                Value<String?> productId = const Value.absent(),
                required String syncStatus,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HomeownerSavedDesignRecordsCompanion.insert(
                designId: designId,
                ownerScopeType: ownerScopeType,
                ownerScopeId: ownerScopeId,
                remoteId: remoteId,
                title: title,
                previewImageUrl: previewImageUrl,
                productId: productId,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncedAt: syncedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HomeownerSavedDesignRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HomeownerSavedDesignRecordsTable,
      HomeownerSavedDesignRecord,
      $$HomeownerSavedDesignRecordsTableFilterComposer,
      $$HomeownerSavedDesignRecordsTableOrderingComposer,
      $$HomeownerSavedDesignRecordsTableAnnotationComposer,
      $$HomeownerSavedDesignRecordsTableCreateCompanionBuilder,
      $$HomeownerSavedDesignRecordsTableUpdateCompanionBuilder,
      (
        HomeownerSavedDesignRecord,
        BaseReferences<
          _$AppDatabase,
          $HomeownerSavedDesignRecordsTable,
          HomeownerSavedDesignRecord
        >,
      ),
      HomeownerSavedDesignRecord,
      PrefetchHooks Function()
    >;
typedef $$HomeownerPurchasedAssetRecordsTableCreateCompanionBuilder =
    HomeownerPurchasedAssetRecordsCompanion Function({
      required String productId,
      required String ownerScopeType,
      required String ownerScopeId,
      Value<String?> remoteId,
      required String title,
      required String subtitle,
      required String previewImageUrl,
      Value<DateTime?> purchasedAt,
      Value<int?> unitPricePkr,
      Value<String?> categoryId,
      Value<String?> paidArchitectureTermsCsv,
      Value<int?> architectureFullPricePkr,
      required String syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> syncedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$HomeownerPurchasedAssetRecordsTableUpdateCompanionBuilder =
    HomeownerPurchasedAssetRecordsCompanion Function({
      Value<String> productId,
      Value<String> ownerScopeType,
      Value<String> ownerScopeId,
      Value<String?> remoteId,
      Value<String> title,
      Value<String> subtitle,
      Value<String> previewImageUrl,
      Value<DateTime?> purchasedAt,
      Value<int?> unitPricePkr,
      Value<String?> categoryId,
      Value<String?> paidArchitectureTermsCsv,
      Value<int?> architectureFullPricePkr,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> syncedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$HomeownerPurchasedAssetRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $HomeownerPurchasedAssetRecordsTable> {
  $$HomeownerPurchasedAssetRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previewImageUrl => $composableBuilder(
    column: $table.previewImageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get purchasedAt => $composableBuilder(
    column: $table.purchasedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitPricePkr => $composableBuilder(
    column: $table.unitPricePkr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paidArchitectureTermsCsv => $composableBuilder(
    column: $table.paidArchitectureTermsCsv,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get architectureFullPricePkr => $composableBuilder(
    column: $table.architectureFullPricePkr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HomeownerPurchasedAssetRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $HomeownerPurchasedAssetRecordsTable> {
  $$HomeownerPurchasedAssetRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previewImageUrl => $composableBuilder(
    column: $table.previewImageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get purchasedAt => $composableBuilder(
    column: $table.purchasedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitPricePkr => $composableBuilder(
    column: $table.unitPricePkr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paidArchitectureTermsCsv => $composableBuilder(
    column: $table.paidArchitectureTermsCsv,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get architectureFullPricePkr => $composableBuilder(
    column: $table.architectureFullPricePkr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HomeownerPurchasedAssetRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HomeownerPurchasedAssetRecordsTable> {
  $$HomeownerPurchasedAssetRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get subtitle =>
      $composableBuilder(column: $table.subtitle, builder: (column) => column);

  GeneratedColumn<String> get previewImageUrl => $composableBuilder(
    column: $table.previewImageUrl,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get purchasedAt => $composableBuilder(
    column: $table.purchasedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unitPricePkr => $composableBuilder(
    column: $table.unitPricePkr,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paidArchitectureTermsCsv => $composableBuilder(
    column: $table.paidArchitectureTermsCsv,
    builder: (column) => column,
  );

  GeneratedColumn<int> get architectureFullPricePkr => $composableBuilder(
    column: $table.architectureFullPricePkr,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$HomeownerPurchasedAssetRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HomeownerPurchasedAssetRecordsTable,
          HomeownerPurchasedAssetRecord,
          $$HomeownerPurchasedAssetRecordsTableFilterComposer,
          $$HomeownerPurchasedAssetRecordsTableOrderingComposer,
          $$HomeownerPurchasedAssetRecordsTableAnnotationComposer,
          $$HomeownerPurchasedAssetRecordsTableCreateCompanionBuilder,
          $$HomeownerPurchasedAssetRecordsTableUpdateCompanionBuilder,
          (
            HomeownerPurchasedAssetRecord,
            BaseReferences<
              _$AppDatabase,
              $HomeownerPurchasedAssetRecordsTable,
              HomeownerPurchasedAssetRecord
            >,
          ),
          HomeownerPurchasedAssetRecord,
          PrefetchHooks Function()
        > {
  $$HomeownerPurchasedAssetRecordsTableTableManager(
    _$AppDatabase db,
    $HomeownerPurchasedAssetRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HomeownerPurchasedAssetRecordsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$HomeownerPurchasedAssetRecordsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$HomeownerPurchasedAssetRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> productId = const Value.absent(),
                Value<String> ownerScopeType = const Value.absent(),
                Value<String> ownerScopeId = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> subtitle = const Value.absent(),
                Value<String> previewImageUrl = const Value.absent(),
                Value<DateTime?> purchasedAt = const Value.absent(),
                Value<int?> unitPricePkr = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> paidArchitectureTermsCsv = const Value.absent(),
                Value<int?> architectureFullPricePkr = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HomeownerPurchasedAssetRecordsCompanion(
                productId: productId,
                ownerScopeType: ownerScopeType,
                ownerScopeId: ownerScopeId,
                remoteId: remoteId,
                title: title,
                subtitle: subtitle,
                previewImageUrl: previewImageUrl,
                purchasedAt: purchasedAt,
                unitPricePkr: unitPricePkr,
                categoryId: categoryId,
                paidArchitectureTermsCsv: paidArchitectureTermsCsv,
                architectureFullPricePkr: architectureFullPricePkr,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncedAt: syncedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String productId,
                required String ownerScopeType,
                required String ownerScopeId,
                Value<String?> remoteId = const Value.absent(),
                required String title,
                required String subtitle,
                required String previewImageUrl,
                Value<DateTime?> purchasedAt = const Value.absent(),
                Value<int?> unitPricePkr = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> paidArchitectureTermsCsv = const Value.absent(),
                Value<int?> architectureFullPricePkr = const Value.absent(),
                required String syncStatus,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HomeownerPurchasedAssetRecordsCompanion.insert(
                productId: productId,
                ownerScopeType: ownerScopeType,
                ownerScopeId: ownerScopeId,
                remoteId: remoteId,
                title: title,
                subtitle: subtitle,
                previewImageUrl: previewImageUrl,
                purchasedAt: purchasedAt,
                unitPricePkr: unitPricePkr,
                categoryId: categoryId,
                paidArchitectureTermsCsv: paidArchitectureTermsCsv,
                architectureFullPricePkr: architectureFullPricePkr,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncedAt: syncedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HomeownerPurchasedAssetRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HomeownerPurchasedAssetRecordsTable,
      HomeownerPurchasedAssetRecord,
      $$HomeownerPurchasedAssetRecordsTableFilterComposer,
      $$HomeownerPurchasedAssetRecordsTableOrderingComposer,
      $$HomeownerPurchasedAssetRecordsTableAnnotationComposer,
      $$HomeownerPurchasedAssetRecordsTableCreateCompanionBuilder,
      $$HomeownerPurchasedAssetRecordsTableUpdateCompanionBuilder,
      (
        HomeownerPurchasedAssetRecord,
        BaseReferences<
          _$AppDatabase,
          $HomeownerPurchasedAssetRecordsTable,
          HomeownerPurchasedAssetRecord
        >,
      ),
      HomeownerPurchasedAssetRecord,
      PrefetchHooks Function()
    >;
typedef $$HomeownerEstimateDraftRecordsTableCreateCompanionBuilder =
    HomeownerEstimateDraftRecordsCompanion Function({
      required String draftId,
      required String ownerScopeType,
      required String ownerScopeId,
      required String flowType,
      required String draftKey,
      Value<String?> linkedEstimateLocalId,
      required String payloadJson,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$HomeownerEstimateDraftRecordsTableUpdateCompanionBuilder =
    HomeownerEstimateDraftRecordsCompanion Function({
      Value<String> draftId,
      Value<String> ownerScopeType,
      Value<String> ownerScopeId,
      Value<String> flowType,
      Value<String> draftKey,
      Value<String?> linkedEstimateLocalId,
      Value<String> payloadJson,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$HomeownerEstimateDraftRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $HomeownerEstimateDraftRecordsTable> {
  $$HomeownerEstimateDraftRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flowType => $composableBuilder(
    column: $table.flowType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get draftKey => $composableBuilder(
    column: $table.draftKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get linkedEstimateLocalId => $composableBuilder(
    column: $table.linkedEstimateLocalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HomeownerEstimateDraftRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $HomeownerEstimateDraftRecordsTable> {
  $$HomeownerEstimateDraftRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flowType => $composableBuilder(
    column: $table.flowType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get draftKey => $composableBuilder(
    column: $table.draftKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get linkedEstimateLocalId => $composableBuilder(
    column: $table.linkedEstimateLocalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HomeownerEstimateDraftRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HomeownerEstimateDraftRecordsTable> {
  $$HomeownerEstimateDraftRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get draftId =>
      $composableBuilder(column: $table.draftId, builder: (column) => column);

  GeneratedColumn<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get flowType =>
      $composableBuilder(column: $table.flowType, builder: (column) => column);

  GeneratedColumn<String> get draftKey =>
      $composableBuilder(column: $table.draftKey, builder: (column) => column);

  GeneratedColumn<String> get linkedEstimateLocalId => $composableBuilder(
    column: $table.linkedEstimateLocalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$HomeownerEstimateDraftRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HomeownerEstimateDraftRecordsTable,
          HomeownerEstimateDraftRecord,
          $$HomeownerEstimateDraftRecordsTableFilterComposer,
          $$HomeownerEstimateDraftRecordsTableOrderingComposer,
          $$HomeownerEstimateDraftRecordsTableAnnotationComposer,
          $$HomeownerEstimateDraftRecordsTableCreateCompanionBuilder,
          $$HomeownerEstimateDraftRecordsTableUpdateCompanionBuilder,
          (
            HomeownerEstimateDraftRecord,
            BaseReferences<
              _$AppDatabase,
              $HomeownerEstimateDraftRecordsTable,
              HomeownerEstimateDraftRecord
            >,
          ),
          HomeownerEstimateDraftRecord,
          PrefetchHooks Function()
        > {
  $$HomeownerEstimateDraftRecordsTableTableManager(
    _$AppDatabase db,
    $HomeownerEstimateDraftRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HomeownerEstimateDraftRecordsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$HomeownerEstimateDraftRecordsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$HomeownerEstimateDraftRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> draftId = const Value.absent(),
                Value<String> ownerScopeType = const Value.absent(),
                Value<String> ownerScopeId = const Value.absent(),
                Value<String> flowType = const Value.absent(),
                Value<String> draftKey = const Value.absent(),
                Value<String?> linkedEstimateLocalId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HomeownerEstimateDraftRecordsCompanion(
                draftId: draftId,
                ownerScopeType: ownerScopeType,
                ownerScopeId: ownerScopeId,
                flowType: flowType,
                draftKey: draftKey,
                linkedEstimateLocalId: linkedEstimateLocalId,
                payloadJson: payloadJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String draftId,
                required String ownerScopeType,
                required String ownerScopeId,
                required String flowType,
                required String draftKey,
                Value<String?> linkedEstimateLocalId = const Value.absent(),
                required String payloadJson,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => HomeownerEstimateDraftRecordsCompanion.insert(
                draftId: draftId,
                ownerScopeType: ownerScopeType,
                ownerScopeId: ownerScopeId,
                flowType: flowType,
                draftKey: draftKey,
                linkedEstimateLocalId: linkedEstimateLocalId,
                payloadJson: payloadJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HomeownerEstimateDraftRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HomeownerEstimateDraftRecordsTable,
      HomeownerEstimateDraftRecord,
      $$HomeownerEstimateDraftRecordsTableFilterComposer,
      $$HomeownerEstimateDraftRecordsTableOrderingComposer,
      $$HomeownerEstimateDraftRecordsTableAnnotationComposer,
      $$HomeownerEstimateDraftRecordsTableCreateCompanionBuilder,
      $$HomeownerEstimateDraftRecordsTableUpdateCompanionBuilder,
      (
        HomeownerEstimateDraftRecord,
        BaseReferences<
          _$AppDatabase,
          $HomeownerEstimateDraftRecordsTable,
          HomeownerEstimateDraftRecord
        >,
      ),
      HomeownerEstimateDraftRecord,
      PrefetchHooks Function()
    >;
typedef $$HomeownerInspirationGalleryRecordsTableCreateCompanionBuilder =
    HomeownerInspirationGalleryRecordsCompanion Function({
      required String localId,
      required String sourceCollection,
      required String sourceDocumentId,
      required String title,
      required String tag,
      required String allTagsJson,
      required String displayTagsJson,
      required String description,
      required String category,
      required String categoryId,
      required String subCategory,
      required String subCategoryId,
      Value<String?> heroImageUrl,
      Value<String?> fallbackImageUrl,
      required String galleryImageUrlsJson,
      required String architectureImageKindsJson,
      required String architectureLayoutLockedJson,
      Value<String?> productId,
      required double aspectRatio,
      Value<bool> isArchitecture,
      required String sourcePayloadJson,
      Value<DateTime?> sourceUpdatedAt,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$HomeownerInspirationGalleryRecordsTableUpdateCompanionBuilder =
    HomeownerInspirationGalleryRecordsCompanion Function({
      Value<String> localId,
      Value<String> sourceCollection,
      Value<String> sourceDocumentId,
      Value<String> title,
      Value<String> tag,
      Value<String> allTagsJson,
      Value<String> displayTagsJson,
      Value<String> description,
      Value<String> category,
      Value<String> categoryId,
      Value<String> subCategory,
      Value<String> subCategoryId,
      Value<String?> heroImageUrl,
      Value<String?> fallbackImageUrl,
      Value<String> galleryImageUrlsJson,
      Value<String> architectureImageKindsJson,
      Value<String> architectureLayoutLockedJson,
      Value<String?> productId,
      Value<double> aspectRatio,
      Value<bool> isArchitecture,
      Value<String> sourcePayloadJson,
      Value<DateTime?> sourceUpdatedAt,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$HomeownerInspirationGalleryRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $HomeownerInspirationGalleryRecordsTable> {
  $$HomeownerInspirationGalleryRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceCollection => $composableBuilder(
    column: $table.sourceCollection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceDocumentId => $composableBuilder(
    column: $table.sourceDocumentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get allTagsJson => $composableBuilder(
    column: $table.allTagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayTagsJson => $composableBuilder(
    column: $table.displayTagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subCategory => $composableBuilder(
    column: $table.subCategory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subCategoryId => $composableBuilder(
    column: $table.subCategoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get heroImageUrl => $composableBuilder(
    column: $table.heroImageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fallbackImageUrl => $composableBuilder(
    column: $table.fallbackImageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get galleryImageUrlsJson => $composableBuilder(
    column: $table.galleryImageUrlsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get architectureImageKindsJson => $composableBuilder(
    column: $table.architectureImageKindsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get architectureLayoutLockedJson => $composableBuilder(
    column: $table.architectureLayoutLockedJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get aspectRatio => $composableBuilder(
    column: $table.aspectRatio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchitecture => $composableBuilder(
    column: $table.isArchitecture,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourcePayloadJson => $composableBuilder(
    column: $table.sourcePayloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get sourceUpdatedAt => $composableBuilder(
    column: $table.sourceUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HomeownerInspirationGalleryRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $HomeownerInspirationGalleryRecordsTable> {
  $$HomeownerInspirationGalleryRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceCollection => $composableBuilder(
    column: $table.sourceCollection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceDocumentId => $composableBuilder(
    column: $table.sourceDocumentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get allTagsJson => $composableBuilder(
    column: $table.allTagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayTagsJson => $composableBuilder(
    column: $table.displayTagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subCategory => $composableBuilder(
    column: $table.subCategory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subCategoryId => $composableBuilder(
    column: $table.subCategoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get heroImageUrl => $composableBuilder(
    column: $table.heroImageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fallbackImageUrl => $composableBuilder(
    column: $table.fallbackImageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get galleryImageUrlsJson => $composableBuilder(
    column: $table.galleryImageUrlsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get architectureImageKindsJson => $composableBuilder(
    column: $table.architectureImageKindsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get architectureLayoutLockedJson =>
      $composableBuilder(
        column: $table.architectureLayoutLockedJson,
        builder: (column) => ColumnOrderings(column),
      );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get aspectRatio => $composableBuilder(
    column: $table.aspectRatio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchitecture => $composableBuilder(
    column: $table.isArchitecture,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourcePayloadJson => $composableBuilder(
    column: $table.sourcePayloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get sourceUpdatedAt => $composableBuilder(
    column: $table.sourceUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HomeownerInspirationGalleryRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HomeownerInspirationGalleryRecordsTable> {
  $$HomeownerInspirationGalleryRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<String> get sourceCollection => $composableBuilder(
    column: $table.sourceCollection,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceDocumentId => $composableBuilder(
    column: $table.sourceDocumentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get tag =>
      $composableBuilder(column: $table.tag, builder: (column) => column);

  GeneratedColumn<String> get allTagsJson => $composableBuilder(
    column: $table.allTagsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayTagsJson => $composableBuilder(
    column: $table.displayTagsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subCategory => $composableBuilder(
    column: $table.subCategory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subCategoryId => $composableBuilder(
    column: $table.subCategoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get heroImageUrl => $composableBuilder(
    column: $table.heroImageUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fallbackImageUrl => $composableBuilder(
    column: $table.fallbackImageUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get galleryImageUrlsJson => $composableBuilder(
    column: $table.galleryImageUrlsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get architectureImageKindsJson => $composableBuilder(
    column: $table.architectureImageKindsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get architectureLayoutLockedJson =>
      $composableBuilder(
        column: $table.architectureLayoutLockedJson,
        builder: (column) => column,
      );

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<double> get aspectRatio => $composableBuilder(
    column: $table.aspectRatio,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchitecture => $composableBuilder(
    column: $table.isArchitecture,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourcePayloadJson => $composableBuilder(
    column: $table.sourcePayloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get sourceUpdatedAt => $composableBuilder(
    column: $table.sourceUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$HomeownerInspirationGalleryRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HomeownerInspirationGalleryRecordsTable,
          HomeownerInspirationGalleryRecord,
          $$HomeownerInspirationGalleryRecordsTableFilterComposer,
          $$HomeownerInspirationGalleryRecordsTableOrderingComposer,
          $$HomeownerInspirationGalleryRecordsTableAnnotationComposer,
          $$HomeownerInspirationGalleryRecordsTableCreateCompanionBuilder,
          $$HomeownerInspirationGalleryRecordsTableUpdateCompanionBuilder,
          (
            HomeownerInspirationGalleryRecord,
            BaseReferences<
              _$AppDatabase,
              $HomeownerInspirationGalleryRecordsTable,
              HomeownerInspirationGalleryRecord
            >,
          ),
          HomeownerInspirationGalleryRecord,
          PrefetchHooks Function()
        > {
  $$HomeownerInspirationGalleryRecordsTableTableManager(
    _$AppDatabase db,
    $HomeownerInspirationGalleryRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HomeownerInspirationGalleryRecordsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$HomeownerInspirationGalleryRecordsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$HomeownerInspirationGalleryRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<String> sourceCollection = const Value.absent(),
                Value<String> sourceDocumentId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> tag = const Value.absent(),
                Value<String> allTagsJson = const Value.absent(),
                Value<String> displayTagsJson = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<String> subCategory = const Value.absent(),
                Value<String> subCategoryId = const Value.absent(),
                Value<String?> heroImageUrl = const Value.absent(),
                Value<String?> fallbackImageUrl = const Value.absent(),
                Value<String> galleryImageUrlsJson = const Value.absent(),
                Value<String> architectureImageKindsJson = const Value.absent(),
                Value<String> architectureLayoutLockedJson =
                    const Value.absent(),
                Value<String?> productId = const Value.absent(),
                Value<double> aspectRatio = const Value.absent(),
                Value<bool> isArchitecture = const Value.absent(),
                Value<String> sourcePayloadJson = const Value.absent(),
                Value<DateTime?> sourceUpdatedAt = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HomeownerInspirationGalleryRecordsCompanion(
                localId: localId,
                sourceCollection: sourceCollection,
                sourceDocumentId: sourceDocumentId,
                title: title,
                tag: tag,
                allTagsJson: allTagsJson,
                displayTagsJson: displayTagsJson,
                description: description,
                category: category,
                categoryId: categoryId,
                subCategory: subCategory,
                subCategoryId: subCategoryId,
                heroImageUrl: heroImageUrl,
                fallbackImageUrl: fallbackImageUrl,
                galleryImageUrlsJson: galleryImageUrlsJson,
                architectureImageKindsJson: architectureImageKindsJson,
                architectureLayoutLockedJson: architectureLayoutLockedJson,
                productId: productId,
                aspectRatio: aspectRatio,
                isArchitecture: isArchitecture,
                sourcePayloadJson: sourcePayloadJson,
                sourceUpdatedAt: sourceUpdatedAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                required String sourceCollection,
                required String sourceDocumentId,
                required String title,
                required String tag,
                required String allTagsJson,
                required String displayTagsJson,
                required String description,
                required String category,
                required String categoryId,
                required String subCategory,
                required String subCategoryId,
                Value<String?> heroImageUrl = const Value.absent(),
                Value<String?> fallbackImageUrl = const Value.absent(),
                required String galleryImageUrlsJson,
                required String architectureImageKindsJson,
                required String architectureLayoutLockedJson,
                Value<String?> productId = const Value.absent(),
                required double aspectRatio,
                Value<bool> isArchitecture = const Value.absent(),
                required String sourcePayloadJson,
                Value<DateTime?> sourceUpdatedAt = const Value.absent(),
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => HomeownerInspirationGalleryRecordsCompanion.insert(
                localId: localId,
                sourceCollection: sourceCollection,
                sourceDocumentId: sourceDocumentId,
                title: title,
                tag: tag,
                allTagsJson: allTagsJson,
                displayTagsJson: displayTagsJson,
                description: description,
                category: category,
                categoryId: categoryId,
                subCategory: subCategory,
                subCategoryId: subCategoryId,
                heroImageUrl: heroImageUrl,
                fallbackImageUrl: fallbackImageUrl,
                galleryImageUrlsJson: galleryImageUrlsJson,
                architectureImageKindsJson: architectureImageKindsJson,
                architectureLayoutLockedJson: architectureLayoutLockedJson,
                productId: productId,
                aspectRatio: aspectRatio,
                isArchitecture: isArchitecture,
                sourcePayloadJson: sourcePayloadJson,
                sourceUpdatedAt: sourceUpdatedAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HomeownerInspirationGalleryRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HomeownerInspirationGalleryRecordsTable,
      HomeownerInspirationGalleryRecord,
      $$HomeownerInspirationGalleryRecordsTableFilterComposer,
      $$HomeownerInspirationGalleryRecordsTableOrderingComposer,
      $$HomeownerInspirationGalleryRecordsTableAnnotationComposer,
      $$HomeownerInspirationGalleryRecordsTableCreateCompanionBuilder,
      $$HomeownerInspirationGalleryRecordsTableUpdateCompanionBuilder,
      (
        HomeownerInspirationGalleryRecord,
        BaseReferences<
          _$AppDatabase,
          $HomeownerInspirationGalleryRecordsTable,
          HomeownerInspirationGalleryRecord
        >,
      ),
      HomeownerInspirationGalleryRecord,
      PrefetchHooks Function()
    >;
typedef $$SyncTaskRecordsTableCreateCompanionBuilder =
    SyncTaskRecordsCompanion Function({
      required String id,
      required String ownerScopeType,
      required String ownerScopeId,
      required String entityType,
      required String entityLocalId,
      Value<String?> remoteId,
      required String operation,
      required String status,
      Value<String?> payloadJson,
      required String idempotencyKey,
      Value<int> retryCount,
      Value<DateTime?> nextRetryAt,
      Value<String?> dependencyKey,
      Value<String?> lastErrorCode,
      Value<String?> lastErrorMessage,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SyncTaskRecordsTableUpdateCompanionBuilder =
    SyncTaskRecordsCompanion Function({
      Value<String> id,
      Value<String> ownerScopeType,
      Value<String> ownerScopeId,
      Value<String> entityType,
      Value<String> entityLocalId,
      Value<String?> remoteId,
      Value<String> operation,
      Value<String> status,
      Value<String?> payloadJson,
      Value<String> idempotencyKey,
      Value<int> retryCount,
      Value<DateTime?> nextRetryAt,
      Value<String?> dependencyKey,
      Value<String?> lastErrorCode,
      Value<String?> lastErrorMessage,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$SyncTaskRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncTaskRecordsTable> {
  $$SyncTaskRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityLocalId => $composableBuilder(
    column: $table.entityLocalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dependencyKey => $composableBuilder(
    column: $table.dependencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncTaskRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncTaskRecordsTable> {
  $$SyncTaskRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityLocalId => $composableBuilder(
    column: $table.entityLocalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dependencyKey => $composableBuilder(
    column: $table.dependencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncTaskRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncTaskRecordsTable> {
  $$SyncTaskRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerScopeType => $composableBuilder(
    column: $table.ownerScopeType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerScopeId => $composableBuilder(
    column: $table.ownerScopeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityLocalId => $composableBuilder(
    column: $table.entityLocalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dependencyKey => $composableBuilder(
    column: $table.dependencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SyncTaskRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncTaskRecordsTable,
          SyncTaskRecord,
          $$SyncTaskRecordsTableFilterComposer,
          $$SyncTaskRecordsTableOrderingComposer,
          $$SyncTaskRecordsTableAnnotationComposer,
          $$SyncTaskRecordsTableCreateCompanionBuilder,
          $$SyncTaskRecordsTableUpdateCompanionBuilder,
          (
            SyncTaskRecord,
            BaseReferences<
              _$AppDatabase,
              $SyncTaskRecordsTable,
              SyncTaskRecord
            >,
          ),
          SyncTaskRecord,
          PrefetchHooks Function()
        > {
  $$SyncTaskRecordsTableTableManager(
    _$AppDatabase db,
    $SyncTaskRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncTaskRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncTaskRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncTaskRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerScopeType = const Value.absent(),
                Value<String> ownerScopeId = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityLocalId = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> payloadJson = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<String?> dependencyKey = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<String?> lastErrorMessage = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncTaskRecordsCompanion(
                id: id,
                ownerScopeType: ownerScopeType,
                ownerScopeId: ownerScopeId,
                entityType: entityType,
                entityLocalId: entityLocalId,
                remoteId: remoteId,
                operation: operation,
                status: status,
                payloadJson: payloadJson,
                idempotencyKey: idempotencyKey,
                retryCount: retryCount,
                nextRetryAt: nextRetryAt,
                dependencyKey: dependencyKey,
                lastErrorCode: lastErrorCode,
                lastErrorMessage: lastErrorMessage,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerScopeType,
                required String ownerScopeId,
                required String entityType,
                required String entityLocalId,
                Value<String?> remoteId = const Value.absent(),
                required String operation,
                required String status,
                Value<String?> payloadJson = const Value.absent(),
                required String idempotencyKey,
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<String?> dependencyKey = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<String?> lastErrorMessage = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncTaskRecordsCompanion.insert(
                id: id,
                ownerScopeType: ownerScopeType,
                ownerScopeId: ownerScopeId,
                entityType: entityType,
                entityLocalId: entityLocalId,
                remoteId: remoteId,
                operation: operation,
                status: status,
                payloadJson: payloadJson,
                idempotencyKey: idempotencyKey,
                retryCount: retryCount,
                nextRetryAt: nextRetryAt,
                dependencyKey: dependencyKey,
                lastErrorCode: lastErrorCode,
                lastErrorMessage: lastErrorMessage,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncTaskRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncTaskRecordsTable,
      SyncTaskRecord,
      $$SyncTaskRecordsTableFilterComposer,
      $$SyncTaskRecordsTableOrderingComposer,
      $$SyncTaskRecordsTableAnnotationComposer,
      $$SyncTaskRecordsTableCreateCompanionBuilder,
      $$SyncTaskRecordsTableUpdateCompanionBuilder,
      (
        SyncTaskRecord,
        BaseReferences<_$AppDatabase, $SyncTaskRecordsTable, SyncTaskRecord>,
      ),
      SyncTaskRecord,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$HomeownerSavedEstimateRecordsTableTableManager
  get homeownerSavedEstimateRecords =>
      $$HomeownerSavedEstimateRecordsTableTableManager(
        _db,
        _db.homeownerSavedEstimateRecords,
      );
  $$HomeownerSavedDesignRecordsTableTableManager
  get homeownerSavedDesignRecords =>
      $$HomeownerSavedDesignRecordsTableTableManager(
        _db,
        _db.homeownerSavedDesignRecords,
      );
  $$HomeownerPurchasedAssetRecordsTableTableManager
  get homeownerPurchasedAssetRecords =>
      $$HomeownerPurchasedAssetRecordsTableTableManager(
        _db,
        _db.homeownerPurchasedAssetRecords,
      );
  $$HomeownerEstimateDraftRecordsTableTableManager
  get homeownerEstimateDraftRecords =>
      $$HomeownerEstimateDraftRecordsTableTableManager(
        _db,
        _db.homeownerEstimateDraftRecords,
      );
  $$HomeownerInspirationGalleryRecordsTableTableManager
  get homeownerInspirationGalleryRecords =>
      $$HomeownerInspirationGalleryRecordsTableTableManager(
        _db,
        _db.homeownerInspirationGalleryRecords,
      );
  $$SyncTaskRecordsTableTableManager get syncTaskRecords =>
      $$SyncTaskRecordsTableTableManager(_db, _db.syncTaskRecords);
}
