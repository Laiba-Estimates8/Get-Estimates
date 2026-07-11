import 'package:drift/drift.dart';

class HomeownerSavedEstimateRecords extends Table {
  TextColumn get localId => text()();

  TextColumn get ownerScopeType => text()();

  TextColumn get ownerScopeId => text()();

  TextColumn get remoteId => text().nullable()();

  TextColumn get title => text()();

  TextColumn get folderIconId => text().nullable()();

  TextColumn get flowLabel => text().nullable()();

  TextColumn get detailPayloadJson => text()();

  TextColumn get syncStatus => text()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  DateTimeColumn get syncedAt => dateTime().nullable()();

  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {localId, ownerScopeType, ownerScopeId};
}

class HomeownerSavedDesignRecords extends Table {
  TextColumn get designId => text()();

  TextColumn get ownerScopeType => text()();

  TextColumn get ownerScopeId => text()();

  TextColumn get remoteId => text().nullable()();

  TextColumn get title => text()();

  TextColumn get previewImageUrl => text()();

  TextColumn get productId => text().nullable()();

  TextColumn get syncStatus => text()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  DateTimeColumn get syncedAt => dateTime().nullable()();

  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {designId, ownerScopeType, ownerScopeId};
}

class HomeownerPurchasedAssetRecords extends Table {
  TextColumn get productId => text()();

  TextColumn get ownerScopeType => text()();

  TextColumn get ownerScopeId => text()();

  TextColumn get remoteId => text().nullable()();

  TextColumn get title => text()();

  TextColumn get subtitle => text()();

  TextColumn get previewImageUrl => text()();

  DateTimeColumn get purchasedAt => dateTime().nullable()();

  IntColumn get unitPricePkr => integer().nullable()();

  TextColumn get categoryId => text().nullable()();

  TextColumn get paidArchitectureTermsCsv => text().nullable()();

  IntColumn get architectureFullPricePkr => integer().nullable()();

  TextColumn get syncStatus => text()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  DateTimeColumn get syncedAt => dateTime().nullable()();

  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {productId, ownerScopeType, ownerScopeId};
}

class HomeownerEstimateDraftRecords extends Table {
  TextColumn get draftId => text()();

  TextColumn get ownerScopeType => text()();

  TextColumn get ownerScopeId => text()();

  TextColumn get flowType => text()();

  TextColumn get draftKey => text()();

  TextColumn get linkedEstimateLocalId => text().nullable()();

  TextColumn get payloadJson => text()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {draftId, ownerScopeType, ownerScopeId};
}

class HomeownerInspirationGalleryRecords extends Table {
  TextColumn get localId => text()();

  TextColumn get sourceCollection => text()();

  TextColumn get sourceDocumentId => text()();

  TextColumn get title => text()();

  TextColumn get tag => text()();

  TextColumn get allTagsJson => text()();

  TextColumn get displayTagsJson => text()();

  TextColumn get description => text()();

  TextColumn get category => text()();

  TextColumn get categoryId => text()();

  TextColumn get subCategory => text()();

  TextColumn get subCategoryId => text()();

  TextColumn get heroImageUrl => text().nullable()();

  TextColumn get fallbackImageUrl => text().nullable()();

  TextColumn get galleryImageUrlsJson => text()();

  TextColumn get architectureImageKindsJson => text()();

  TextColumn get architectureLayoutLockedJson => text()();

  TextColumn get productId => text().nullable()();

  RealColumn get aspectRatio => real()();

  BoolColumn get isArchitecture => boolean().withDefault(const Constant(false))();

  TextColumn get sourcePayloadJson => text()();

  DateTimeColumn get sourceUpdatedAt => dateTime().nullable()();

  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {localId};
}

class SyncTaskRecords extends Table {
  TextColumn get id => text()();

  TextColumn get ownerScopeType => text()();

  TextColumn get ownerScopeId => text()();

  TextColumn get entityType => text()();

  TextColumn get entityLocalId => text()();

  TextColumn get remoteId => text().nullable()();

  TextColumn get operation => text()();

  TextColumn get status => text()();

  TextColumn get payloadJson => text().nullable()();

  TextColumn get idempotencyKey => text()();

  IntColumn get retryCount => integer().withDefault(const Constant(0))();

  DateTimeColumn get nextRetryAt => dateTime().nullable()();

  TextColumn get dependencyKey => text().nullable()();

  TextColumn get lastErrorCode => text().nullable()();

  TextColumn get lastErrorMessage => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
