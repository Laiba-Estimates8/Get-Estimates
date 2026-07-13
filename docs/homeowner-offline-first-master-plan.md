# Homeowner Offline-First Master Plan

## Summary
This document defines the implementation master plan for making the homeowner app offline first across the following journeys:

- My Estimates
- My Designs
- My Assets
- Inspiration Gallery
- Estimate drafts across homeowner calculator flows

This plan follows:

- `agent-rules-skills/architecture/ARCHITECTURE.md`
- `agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md`
- the shared Firebase ownership rules that keep Firestore schema, rules, indexes, and storage policy authoritative at the repo root

The goal is not to bolt caching onto remote-first screens. The goal is to move homeowner business data to a true local-first architecture where the UI reads local state immediately, remote refresh only updates local state, and mutations write locally first and synchronize later through a dedicated sync system.

## Goals

- Make core homeowner browse-and-return flows usable with poor or no connectivity.
- Preserve data between app restarts instead of relying on only in-memory state.
- Reduce Firestore listener dependence in runtime UI flows once local persistence is in place.
- Support user-scoped local data separation and safe logout behavior.
- Keep the migration incremental and feature-based instead of forcing a big-bang rewrite.

## Scope And Defaults

- Scope is homeowner app only.
- The document lives in `docs/` because it is an app implementation architecture plan, not a shared backend contract document.
- The plan covers both saved records and in-progress estimate drafts.
- Storage strategy is locked as hybrid:
  - Drift for authoritative homeowner offline business data
  - Hive for lightweight non-relational local boxes
  - SharedPreferences retained only for small compatibility flags until intentionally migrated or retired

## Current-State Analysis

### 1. My Estimates

Current implementation findings:

- Device-local saved estimates are currently held in `SavedEstimatesStore` at `apps/homeowner-app/lib/features/estimates/shared/data/stores/saved_estimates_store.dart`.
- That store is in-memory only:
  - `ValueNotifier<List<SavedEstimateEntry>>`
  - no Drift, Hive, or disk persistence
  - data is lost on app restart
- Signed-in synced saved estimates come from Firestore `saved_estimates` via:
  - `SavedEstimateCloudService`
  - `HomeownerDashboardSupport.watchSavedEstimates`
  - `HomeownerDashboardSupport.fetchSavedEstimates`
- `HomeOwnerEstimatesPage` currently branches:
  - guest or signed-out users read the in-memory `SavedEstimatesStore`
  - signed-in users read Firestore streams and one-shot fetches through `SavedEstimateCloudService`
- `SavedEstimatesRepositoryImpl` currently wraps the in-memory store only and is not yet an offline-first repository.

Implications:

- guest/device-only estimates are not durable
- signed-in estimate history is remote-first
- the UI source of truth differs by auth state
- estimate details reopen payloads are loosely reconstructed from entry fields instead of coming from one canonical persisted record

### 2. Estimate Drafts

Current implementation findings:

- There is no shared offline-first draft system for homeowner estimate builders.
- Estimate flows exist across:
  - windows
  - main gate
  - ceilings
  - safety grills / railings
  - wardrobe panels
  - aluminum panels
- Draft-like behavior today is mostly route-argument based or page-state based, not durable local persistence.
- Saved estimate writes go through Firestore save services, but in-progress drafts are not represented by a unified local domain contract.

Implications:

- interrupted estimate work is fragile
- there is no resumable draft lane for offline-first flows
- each calculator would need bespoke rescue logic if migrated without a shared design

### 3. My Designs

Current implementation findings:

- `DesignWishlist` at `apps/homeowner-app/lib/features/inspiration_gallery/data/stores/design_wishlist_store.dart` is the current runtime source.
- Saved designs are stored in Firestore on `users/{uid}.savedDesignStrings`.
- Runtime state is a `ValueNotifier<Map<String, SavedDesignMeta>>`.
- Firestore snapshot listeners are treated as the live source of truth.
- There is no authoritative device database for wishlist rows.

Implications:

- saved designs are not truly offline first
- signed-in wishlist use depends on Firestore availability after startup
- local search and reopen rely on memory hydrated from Firestore, not durable local records

### 4. My Assets

Current implementation findings:

- `PurchasedAssetsStore` at `apps/homeowner-app/lib/features/checkout/data/stores/user_purchased_assets_store.dart` is the current runtime source.
- Purchased assets are persisted remotely on `users/{uid}.purchasedAssetStrings`.
- Runtime state is a `ValueNotifier<Map<String, PurchasedAssetMeta>>`.
- Firestore snapshot listeners are treated as the runtime source of truth.
- Asset ownership checks in product-detail and checkout-adjacent flows depend on this in-memory synchronized store.

Implications:

- entitlement metadata is not backed by a durable local business database
- offline browsing of owned assets is limited by whether the Firestore-backed store was hydrated in the current session
- ownership logic and payment-term state need a stronger local contract before deeper offline behavior can be trusted

### 5. Inspiration Gallery

Current implementation findings:

- The gallery currently fetches Firestore data through `fetchActiveInspirationDocumentSet()` and related remote support.
- `InspirationRepository` in `inspiration_gallery_session_repository.dart` is only an in-memory session cache with a short TTL.
- The gallery has useful optimizations already:
  - in-memory session reuse
  - image warmup and decode sizing
  - stable aspect-ratio handling
- The current repository is not a durable offline database:
  - data is not persisted across app restarts
  - gallery availability still depends on remote fetch success after cold start

Implications:

- the gallery is session-cached, not offline first
- filters, search, and details metadata are not backed by a local queryable database
- gallery details can only partially survive disconnected cold starts

### 6. Existing Local Persistence Today

Current implementation findings:

- `SharedPreferences` via `LocalStorageService` stores onboarding, login/session hints, pending phone auth, theme mode, and related flags.
- `CartStore` persists cart data in `SharedPreferences`.
- some checkout and message support logic also uses `SharedPreferences`.
- there is no `drift` dependency in `apps/homeowner-app/pubspec.yaml`
- there is no `hive` dependency in `apps/homeowner-app/pubspec.yaml`

Implications:

- current local storage is fragmented and optimized for light flags rather than authoritative business data
- homeowner business records are not yet modeled for relational offline-first querying

## Target Storage Strategy

## Drift As Authoritative Business Storage

Drift will be the primary offline database for homeowner business data and sync state.

Drift owns:

- saved estimates
- estimate drafts for each calculator flow
- saved designs
- purchased assets
- inspiration gallery catalog and searchable cache
- sync queue
- sync metadata such as:
  - stale markers
  - tombstones
  - dependency links
  - retry state
  - reconciliation metadata

Why Drift:

- relational and query-friendly
- supports local-first streams
- supports transactions required for offline-first mutation + queue writes
- appropriate for search, sorting, ownership scoping, and multi-feature joins

## Hive As Lightweight Auxiliary Storage

Hive will only be used for non-relational or small-volume local boxes.

Hive owns:

- onboarding and theme/session hints where migration from current lightweight storage is beneficial
- temporary UI preferences
- last-opened tabs
- recent searches
- local-only presentation metadata
- lightweight sync cursors when relational querying is not needed
- small cached blobs that do not benefit from Drift tables

## SharedPreferences Role

SharedPreferences remains only for compatibility and trivial flags during migration.

Allowed retained uses:

- migration flags
- emergency fallback bootstrap flags
- very small app boot preferences that are intentionally not promoted to Hive

Not allowed long-term uses:

- saved estimates
- estimate drafts
- saved designs
- purchased assets
- gallery catalog
- sync queue

## Target Offline-First Architecture

## Core Principles

- UI reads local data first and only from local streams.
- Remote refresh updates local storage only.
- Local mutations happen first.
- Every syncable write also creates or updates sync-queue state in the same transaction.
- Remote writes are processed by a generic sync engine plus feature-specific handlers.
- All local business tables are user-scoped.
- Logout clears user-scoped homeowner business data and sensitive pending sync work.

## Required Core Additions

Add the following architecture building blocks:

- `core/persistence/database/app_database.dart`
- Drift table definitions and migrations
- `core/sync/` package for:
  - queue
  - scheduler
  - retry/backoff
  - task state
  - conflict resolution entry points
  - handler dispatch
- shared sync enums and value types
- feature local datasources that wrap Drift
- repository contract updates toward local-first behavior

## Required Runtime Flow

### Read Path

1. UI subscribes to a local repository stream.
2. Repository reads from Drift immediately.
3. Repository may trigger background refresh if cache is stale or refresh is requested.
4. Remote datasource fetches fresh data.
5. Fresh remote data is mapped and upserted into Drift.
6. UI updates through the local stream.

### Write Path

1. User creates, edits, deletes, saves, or toggles a feature item.
2. Repository maps that action into a local model update.
3. Repository writes the local row and matching sync-queue task in one transaction.
4. UI updates immediately from local state.
5. Sync engine later pushes the queued mutation.
6. On success, local sync state is updated and remote reconciliation metadata is written back locally.

## User Scope And Data Isolation

Every Drift business table row must include an owner scope.

Required owner strategy:

- `ownerScopeType`: `guest` or `user`
- `ownerScopeId`:
  - signed-in homeowner UID when user-scoped
  - generated device-local guest scope id when guest-scoped

Rules:

- all sync queue tasks carry the same owner scope
- signed-in homeowner data must never appear for another user after logout/login switch
- guest drafts and guest estimates remain isolated until an explicit migration-to-user flow is implemented

## Logout Rules

Logout must:

- clear user-scoped homeowner Drift rows for the signed-out UID
- clear pending sensitive sync tasks for that UID
- preserve guest-scoped drafts only if explicitly allowed by product policy
- preserve neutral app preferences only when they are not user-sensitive

## Planned Interfaces And Types

## Shared Sync Types

Define distinct concepts:

- `EntitySyncStatus`
  - synced
  - pendingCreate
  - pendingUpdate
  - pendingDelete
  - failed
- `SyncTaskStatus`
  - pending
  - running
  - completed
  - failed
  - blocked
  - cancelled
- `SyncOperation`
  - create
  - update
  - delete

These must not be merged into one enum.

## Repository Contract Direction

Feature repositories should move toward contracts shaped like:

- `watch...()` for local streams
- `refresh...()` for remote-to-local refresh
- `saveOfflineFirst(...)`
- `deleteOfflineFirst(...)`
- `toggleOfflineFirst(...)`
- `syncPending...()` only where a feature explicitly needs it

Repositories must not expose raw Firestore snapshots to presentation once migrated.

## Required Local Models

The implementation must define canonical local models for:

- saved estimate summary
- saved estimate draft payload
- saved design
- purchased asset
- inspiration gallery item
- sync queue task

## Feature-Specific Target Design

## 1. My Estimates

### Target Outcome

My Estimates becomes a true local-first feature for both guest and signed-in homeowners.

### Local Drift Ownership

Create Drift tables for:

- estimate summaries
- estimate draft payloads
- estimate detail reopen payloads
- sync queue entries

Suggested split:

- `homeowner_saved_estimates`
- `homeowner_estimate_drafts`
- `sync_tasks`

### What Must Be Stored Locally

Saved estimate summary must cover:

- local id
- remote doc id if synced
- owner scope
- design id
- title
- folder icon id
- flow kind / flow label
- preview image reference
- linked product id
- inspiration design id
- product description snapshot
- pricing snapshot needed for reopen
- created/updated timestamps
- entity sync status

Draft payload storage must cover:

- one canonical draft row per estimate work item
- raw payload JSON for flow-specific dimensions and options
- resumable form state for:
  - windows
  - main gate
  - ceilings
  - safety grills / railings
  - wardrobe panels
  - aluminum panels

### Read And Write Behavior

- Estimates tab reads only Drift rows.
- Saving an estimate writes local rows first.
- Guest estimates remain available offline after restart.
- Signed-in estimates reconcile with Firestore `saved_estimates`.
- Delete and update operations must queue sync tasks when remote-synced rows are affected.

### Sync Contract

Remote source:

- Firestore collection `saved_estimates`

Identity strategy:

- stable local UUID for local row
- remote Firestore doc id stored separately
- keep current deterministic remote shape compatibility where needed for migration

Conflict strategy:

- client wins for unsynced local edits
- after a sync succeeds, the server-confirmed row updates local reconciliation fields
- if the server has newer remote-only changes, merge into local using updated timestamps and explicit conflict resolution rules

### Special Requirement

The signed-in and guest estimate lists must stop being two different runtime sources. They should be one local model filtered by owner scope and sync state.

## 2. My Designs

### Target Outcome

Saved design heart state becomes device-durable and usable offline.

### Local Drift Ownership

Create a `homeowner_saved_designs` table.

Store:

- local id
- owner scope
- design id
- linked product id
- title
- preview image url
- cached navigation payload fields needed for details
- updated timestamp
- entity sync status

### Runtime Source Change

- Replace `savedDesignStrings` as the runtime UI source.
- Firestore becomes a sync target and refresh source only.
- `DesignWishlist` is migrated into a repository + local datasource model.

### Sync Contract

Remote source:

- `users/{uid}.savedDesignStrings`

Conflict strategy:

- latest user intent wins
- queued toggle operations should compact so only the latest desired saved/unsaved state is synchronized

### Required Local Capabilities

- offline saved-design grid
- local search
- offline reopen of saved design details using cached metadata
- background refresh that rehydrates missing remote changes into local rows

## 3. My Assets

### Target Outcome

Purchased assets and entitlement metadata become locally durable and available offline.

### Local Drift Ownership

Create a `homeowner_purchased_assets` table.

Store:

- local id
- owner scope
- product id
- title
- subtitle
- preview image url
- category id
- purchased timestamp
- unit price snapshot
- architecture payment term state
- architecture full price snapshot
- entitlement/ownership metadata
- last remote refresh timestamp

### Runtime Source Change

- Replace runtime dependence on `purchasedAssetStrings`.
- `PurchasedAssetsStore` becomes a compatibility wrapper or is retired after repository migration.
- Product-detail ownership checks should read from local repository state.

### Sync Contract

Remote source:

- `users/{uid}.purchasedAssetStrings`

Conflict strategy:

- server wins for entitlement truth
- local state updates immediately after refresh and checkout reconciliation
- local temporary optimistic writes may exist after checkout, but remote confirmed ownership is authoritative

### Required Local Capabilities

- offline My Assets browsing
- offline asset ownership checks
- offline architecture term display
- refresh after login, checkout success, reconnect, and app resume when stale

## 4. Inspiration Gallery

### Target Outcome

The gallery becomes cold-start browsable from local data and stays searchable/filterable without requiring immediate Firestore success.

### Local Drift Ownership

Create a `homeowner_inspiration_gallery_items` table.

Store:

- local id
- remote source type
- source document id
- linked product id
- title
- category / categoryId
- subcategory / subCategoryId
- hero image url
- fallback image url
- gallery image urls
- aspect ratio
- all tags
- user-visible tags
- description
- target app visibility metadata
- stale timestamp
- content version / updated timestamp

Optional supporting tables:

- gallery filter state
- recent searches
- gallery image metadata cache if split storage becomes useful

### Runtime Source Change

- Replace session-only `InspirationRepository` as the main source of truth.
- Drift becomes the searchable local gallery index.
- Current in-memory repository can remain as a thin accelerator during transition, but not as the authoritative data source.

### Sync Contract

Remote sources:

- `inspiration_gallery`
- `products` where homeowner gallery draws merged product-backed browse items

Conflict strategy:

- server wins for catalog truth
- local cache remains readable when stale
- refresh only updates local rows and refresh metadata

### Required Local Capabilities

- offline category/subcategory browsing
- offline filter application
- local text search
- offline product-detail open when enough metadata is cached
- background refresh policies:
  - app start if stale
  - pull to refresh
  - reconnect after stale/offline session
  - app resume when cache age crosses threshold

## Remote Contract And Sync Design

## Sync Queue Requirements

Every syncable feature mutation writes to one generic sync queue with:

- task id
- owner scope
- entity type
- entity local id
- remote id if known
- operation
- payload reference or payload snapshot
- idempotency key
- task status
- retry count
- next retry time
- dependency metadata
- last error code/message

### Queue Rules

- local row write and queue task write must be in the same transaction
- queue compaction must collapse redundant toggles and repeated updates
- delete tasks must suppress stale older updates for the same entity
- dependent child tasks must block until required parent sync succeeds

## Idempotency Format

Use user-scoped keys for signed-in rows:

- `${uid}:${entityType}:${localId}`

Use guest-scoped keys for local-only draft work where needed:

- `guest:${guestScopeId}:${entityType}:${localId}`

## Tombstone Strategy

- local deletes for syncable rows should use soft-delete or tombstone state until remote confirmation
- hard local delete is allowed only after successful reconciliation or for never-synced local-only rows

## Refresh Triggers

Repositories should refresh when:

- screen first opens and cache is stale
- pull-to-refresh occurs
- app resumes and data is stale
- connectivity returns for pending sync or stale cache
- login/session restore completes
- relevant checkout or save flows complete

## Rollout Plan

## Phase 1 - Foundation

Scope:

- add dependencies
- add Drift database shell
- add sync engine shell
- add owner-scope model

Expected changes:

- `pubspec.yaml`
- `core/persistence/database/`
- `core/sync/`
- shared sync enums/value types
- app bootstrap and DI

Backward compatibility:

- existing Firestore flows remain active
- no user-facing behavior should change yet

Verification gate:

- database boots cleanly
- migrations run
- sync engine can enqueue/dequeue test tasks

## Phase 2 - Saved Estimates And Drafts

Scope:

- migrate saved estimates and calculator drafts to Drift

Expected changes:

- estimates local datasource layer
- estimates repository contracts and implementations
- estimates pages/cubits to read local streams
- sync handler for `saved_estimates`

Backward compatibility:

- existing Firestore save path may temporarily coexist while local-first contract is being introduced

Verification gate:

- guest estimates survive restart
- signed-in estimates survive restart
- offline draft resume works
- reconnect sync works for create/update/delete

## Phase 3 - Saved Designs

Scope:

- migrate wishlist to Drift + sync queue

Expected changes:

- wishlist local datasource
- wishlist repository
- gallery/details/save state readers

Backward compatibility:

- temporary Firestore hydration into Drift is allowed during rollout

Verification gate:

- heart/unheart works offline
- reconnect reconciliation matches latest local intent

## Phase 4 - Purchased Assets

Scope:

- migrate purchased assets and ownership metadata to Drift

Expected changes:

- local asset datasource
- repository layer
- asset ownership consumers

Backward compatibility:

- Firestore user-document refresh remains authoritative during migration

Verification gate:

- My Assets works offline after prior sync
- entitlement-driven UI reads local ownership correctly

## Phase 5 - Inspiration Gallery

Scope:

- add local gallery index and repository refresh pipeline

Expected changes:

- gallery local datasource
- gallery repository
- gallery page and details page readers

Backward compatibility:

- existing session cache may coexist briefly while Drift becomes the main source

Verification gate:

- cached gallery opens offline after cold start
- local search/filter works from Drift

## Phase 6 - Remove Direct Runtime Firestore Dependence

Scope:

- retire direct widget/runtime dependence on Firestore listeners where local-first repositories now exist

Expected changes:

- presentation layers
- support readers
- legacy stores/listeners

Backward compatibility:

- keep migration adapters only where still needed for not-yet-migrated surfaces

Verification gate:

- target features function with local DB as the runtime source of truth

## Phase 7 - Cleanup And Narrow SharedPreferences

Scope:

- retire or shrink in-memory-only stores
- reduce SharedPreferences to small compatibility flags
- formalize Hive-only lightweight boxes

Verification gate:

- no target feature depends on memory-only business state
- logout/login user isolation is verified

## Testing And Verification Scenarios

The implementation lane derived from this document must cover:

- cold start offline with previously cached estimates, designs, assets, and gallery
- create estimate offline, then reconnect and sync
- update estimate offline, then reconnect and sync
- delete estimate offline, then reconnect and sync
- resume in-progress drafts after app restart
- toggle saved design offline, then reconnect and verify reconciliation
- open My Assets offline and confirm entitlement-driven UI still works
- browse cached gallery offline with category/subcategory filters and detail open
- sign out and sign in as another user without local data leakage
- first install with no cache
- Firestore unavailable while local DB is populated
- retry after timeout or transient remote failure
- stale gallery cache with later successful refresh
- migration from current SharedPreferences and Firestore-string-backed stores into Drift/Hive

## Non-Negotiable Implementation Rules

- Do not place Firebase access in widgets for migrated features.
- Do not let presentation own sync logic.
- Do not keep dual permanent sources of truth after a feature migration completes.
- Do not use Hive where relational querying or transactional sync writes are required.
- Do not use Drift for trivial theme/onboarding/session flags that do not need relational behavior.
- Do not change shared backend schema, rules, or indexes from this lane unless a true shared contract change becomes necessary, and if that happens update root backend files first.

## Immediate Next Step

The first implementation slice after this document should be:

1. Add Drift and Hive dependencies.
2. Add the homeowner app database shell and sync core.
3. Migrate saved estimates plus estimate drafts first, because they currently have the largest offline durability gap and the clearest split between guest-local and signed-in remote behavior.
