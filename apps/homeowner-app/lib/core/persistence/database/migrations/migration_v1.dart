import 'package:drift/drift.dart';

class MigrationV1 {
  const MigrationV1._();

  static Future<void> onCreate(Migrator migrator) async {
    await migrator.createAll();
  }

  static Future<void> onUpgrade({
    required Migrator migrator,
    required int from,
    required int to,
  }) async {
    if (from == to) {
      return;
    }

    if (from < 2) {
      await migrator.database.customStatement('''
        CREATE TABLE IF NOT EXISTS homeowner_saved_estimate_records (
          local_id TEXT NOT NULL,
          owner_scope_type TEXT NOT NULL,
          owner_scope_id TEXT NOT NULL,
          remote_id TEXT NULL,
          title TEXT NOT NULL,
          folder_icon_id TEXT NULL,
          flow_label TEXT NULL,
          detail_payload_json TEXT NOT NULL,
          sync_status TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          synced_at INTEGER NULL,
          deleted_at INTEGER NULL,
          PRIMARY KEY (local_id, owner_scope_type, owner_scope_id)
        )
        ''');
      await migrator.database.customStatement('''
        CREATE TABLE IF NOT EXISTS homeowner_estimate_draft_records (
          draft_id TEXT NOT NULL,
          owner_scope_type TEXT NOT NULL,
          owner_scope_id TEXT NOT NULL,
          flow_type TEXT NOT NULL,
          draft_key TEXT NOT NULL,
          linked_estimate_local_id TEXT NULL,
          payload_json TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          PRIMARY KEY (draft_id, owner_scope_type, owner_scope_id)
        )
        ''');
    }

    if (from < 3) {
      await migrator.database.customStatement('''
        CREATE TABLE IF NOT EXISTS homeowner_saved_design_records (
          design_id TEXT NOT NULL,
          owner_scope_type TEXT NOT NULL,
          owner_scope_id TEXT NOT NULL,
          remote_id TEXT NULL,
          title TEXT NOT NULL,
          preview_image_url TEXT NOT NULL,
          product_id TEXT NULL,
          sync_status TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          synced_at INTEGER NULL,
          deleted_at INTEGER NULL,
          PRIMARY KEY (design_id, owner_scope_type, owner_scope_id)
        )
        ''');
      await migrator.database.customStatement('''
        CREATE TABLE IF NOT EXISTS homeowner_purchased_asset_records (
          product_id TEXT NOT NULL,
          owner_scope_type TEXT NOT NULL,
          owner_scope_id TEXT NOT NULL,
          remote_id TEXT NULL,
          title TEXT NOT NULL,
          subtitle TEXT NOT NULL,
          preview_image_url TEXT NOT NULL,
          purchased_at INTEGER NULL,
          unit_price_pkr INTEGER NULL,
          category_id TEXT NULL,
          paid_architecture_terms_csv TEXT NULL,
          architecture_full_price_pkr INTEGER NULL,
          sync_status TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          synced_at INTEGER NULL,
          deleted_at INTEGER NULL,
          PRIMARY KEY (product_id, owner_scope_type, owner_scope_id)
        )
        ''');
    }

    if (from < 4) {
      await migrator.database.customStatement('''
        CREATE TABLE IF NOT EXISTS homeowner_inspiration_gallery_records (
          local_id TEXT NOT NULL PRIMARY KEY,
          source_collection TEXT NOT NULL,
          source_document_id TEXT NOT NULL,
          title TEXT NOT NULL,
          tag TEXT NOT NULL,
          all_tags_json TEXT NOT NULL,
          display_tags_json TEXT NOT NULL,
          description TEXT NOT NULL,
          category TEXT NOT NULL,
          category_id TEXT NOT NULL,
          sub_category TEXT NOT NULL,
          sub_category_id TEXT NOT NULL,
          hero_image_url TEXT NULL,
          fallback_image_url TEXT NULL,
          gallery_image_urls_json TEXT NOT NULL,
          architecture_image_kinds_json TEXT NOT NULL,
          architecture_layout_locked_json TEXT NOT NULL,
          product_id TEXT NULL,
          aspect_ratio REAL NOT NULL,
          is_architecture INTEGER NOT NULL DEFAULT 0,
          source_payload_json TEXT NOT NULL,
          source_updated_at INTEGER NULL,
          cached_at INTEGER NOT NULL
        )
        ''');
    }
  }
}
