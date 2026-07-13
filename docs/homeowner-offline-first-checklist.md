# Homeowner Offline-First Implementation Checklist

Last updated: `2026-07-11`

This checklist turns `docs/homeowner-offline-first-master-plan.md` into an execution tracker for the homeowner app.

Use this checklist as the live status source of truth for:

- offline-first foundation work
- homeowner estimates and draft migration
- saved designs migration
- purchased assets migration
- inspiration gallery local-first migration
- final cutover, verification, and cleanup

## Source Of Truth Inputs

- Master plan: [homeowner-offline-first-master-plan.md](./homeowner-offline-first-master-plan.md)
- Target architecture: [ARCHITECTURE.md](../agent-rules-skills/architecture/ARCHITECTURE.md)
- Repo Flutter rules: [flutter-architecture-rules.md](../agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md)
- Homeowner Firebase app contract: [backend/firebase/apps/homeowner-app.md](../backend/firebase/apps/homeowner-app.md)
- Agent dispatcher: [homeowner-offline-first-agent-prompts/DISPATCHER.md](./homeowner-offline-first-agent-prompts/DISPATCHER.md)

## Completion Model

Overall implementation completion: **18%**

Phase status:

- Phase 1 - Foundation: `completed`
- Phase 2 - Saved Estimates + Drafts: `implemented, awaiting manual verification`
- Phase 3 - Saved Designs: `implemented, awaiting manual verification`
- Phase 4 - Purchased Assets: `implemented, awaiting manual verification`
- Phase 5 - Inspiration Gallery: `implemented, awaiting manual verification`
- Phase 6 - Runtime Cutover: `implemented, awaiting manual verification`
- Phase 7 - Cleanup + Final Verification: `implemented, awaiting manual verification`

Update the percentage only after the verification gate for a completed phase is green in the current worktree.

## Non-Negotiable Rules

- Keep the homeowner app on feature-based clean architecture.
- Do not put Firebase access in widgets for migrated features.
- Do not treat Firestore listeners as the runtime source of truth after a feature is cut over.
- Do not use Hive for data that requires relational queries, joins, search, sort, or transactional sync writes.
- Do not use Drift for trivial preferences that stay lightweight and non-relational.
- Do not change root Firestore rules, indexes, or shared backend contracts from this checklist unless a true shared contract change is required.
- If a shared backend contract changes, update root backend files first and document that separately.

## Phase 1 - Foundation

### Scope

- Add homeowner-app dependencies for Drift and Hive.
- Add database shell and migrations.
- Add sync core shell.
- Add owner-scope model for user and guest data separation.

### Checklist

- [x] `pubspec.yaml` includes Drift runtime, Drift codegen, Hive, and required build tooling.
- [x] `core/persistence/database/app_database.dart` exists.
- [x] Database bootstrap is wired into homeowner app startup/DI safely.
- [ ] Shared sync types exist:
  - [x] `EntitySyncStatus`
  - [x] `SyncTaskStatus`
  - [x] `SyncOperation`
- [x] `core/sync/` contains queue, scheduler, retry/backoff, and handler-dispatch scaffolding.
- [x] User-scoped owner strategy is defined for local rows and sync tasks.
- [x] Guest scope strategy is defined for device-only drafts and estimates.
- [x] No migrated presentation layer depends directly on new Drift internals; repositories or datasources own persistence access.

### Verification Gate

- [x] `flutter analyze` passes in `apps/homeowner-app`
- [x] homeowner app boots with database initialization enabled
- [x] database migrations run on clean install
- [x] sync queue can be instantiated and enqueue a test task without crashing

## Phase 2 - Saved Estimates And Drafts

### Scope

- Migrate saved estimates and in-progress calculator drafts to Drift.
- Unify guest-local and signed-in estimates under one local-first model.

### Checklist

- [x] Canonical local saved-estimate model exists.
- [x] Canonical local estimate-draft model exists.
- [ ] Drift tables exist for:
  - [x] saved estimates
  - [x] estimate drafts
  - [x] estimate reopen/detail payload support
  - [x] sync queue links where needed
- [x] Local datasource exists for estimates.
- [x] Repository contract exposes local-first watch/refresh/save/delete behavior.
- [x] `SavedEstimatesStore` is either migrated behind the repository or retired from being the source of truth.
- [x] Signed-in estimate list no longer depends on raw Firestore streams as the runtime source.
- [ ] Guest/device-only estimates survive app restart.
- [ ] Drafts survive app restart.
- [x] Estimate save/delete/update mutations enqueue sync tasks transactionally.
- [x] Firestore `saved_estimates` remains the sync target, not the live UI source.

### Verification Gate

- [ ] cold-start offline shows previously saved guest estimates
- [ ] cold-start offline shows previously synced homeowner estimates
- [ ] restart restores in-progress drafts for each supported estimate flow
- [ ] offline create/update/delete estimate reconciles after reconnect
- [x] detail reopen works from local persisted payloads
- [x] `flutter analyze` passes

## Phase 3 - Saved Designs

### Scope

- Replace Firestore-string-backed runtime wishlist state with a Drift-backed local-first implementation.

### Checklist

- [x] Canonical local saved-design model exists.
- [x] Drift table exists for saved designs.
- [x] Local datasource exists for saved designs.
- [x] Repository contract exposes local-first watch/refresh/toggle behavior.
- [x] `DesignWishlist` is migrated behind a repository or retired as runtime truth.
- [x] Heart/unheart writes update local state first.
- [x] Toggle sync compaction keeps only the latest intended state for reconciliation.
- [x] Saved design details can reopen offline from cached metadata.
- [x] Firestore `users/{uid}.savedDesignStrings` is used only for sync/refresh after cutover.

### Verification Gate

- [ ] saved designs survive restart
- [ ] offline heart/unheart works
- [ ] reconnect sync matches final local intent
- [x] local search on saved designs works
- [x] `flutter analyze` passes

## Phase 4 - Purchased Assets

### Scope

- Move purchased assets and ownership metadata to Drift-backed local-first storage.

### Checklist

- [x] Canonical local purchased-asset model exists.
- [x] Drift table exists for purchased assets.
- [x] Architecture payment-term metadata is stored locally.
- [x] Local datasource exists for purchased assets.
- [x] Repository contract exposes local-first read plus refresh behavior.
- [x] `PurchasedAssetsStore` is migrated behind the repository or retired as runtime truth.
- [x] Product-detail ownership checks read local repository state after cutover.
- [x] Firestore `users/{uid}.purchasedAssetStrings` becomes refresh/sync source only.
- [x] Checkout success updates local asset state safely before remote reconciliation completes.

### Verification Gate

- [ ] My Assets survives restart
- [ ] My Assets opens offline after prior sync
- [ ] ownership checks work offline
- [x] architecture remaining-payment labels work from local state
- [ ] reconnect refresh preserves server-authoritative entitlements
- [x] `flutter analyze` passes

## Phase 5 - Inspiration Gallery

### Scope

- Move the gallery from session-cache-only behavior to a Drift-backed local-first browse and search model.

### Checklist

- [x] Canonical local inspiration-gallery item model exists.
- [x] Drift table exists for gallery catalog items.
- [ ] Gallery metadata stored locally includes:
  - [x] category and subcategory
  - [x] hero/fallback image URLs
  - [x] gallery image URLs
  - [x] aspect ratio
  - [x] tags
  - [x] description
  - [x] linked product id
- [x] Local datasource exists for gallery items.
- [x] Repository contract exposes local-first watch/search/filter/refresh behavior.
- [x] `InspirationRepository` is reduced to compatibility acceleration only or retired from source-of-truth status.
- [x] Gallery page reads from local persisted rows after cutover.
- [x] Gallery filters and search work from local rows.
- [x] Gallery detail page can open offline when metadata is cached.
- [x] Staleness policy is implemented and documented in code.

### Verification Gate

- [ ] cold-start offline can show cached gallery rows
- [ ] local category and subcategory filtering works
- [x] local text search works
- [x] product details can open from cached gallery metadata
- [ ] reconnect refresh updates local rows without blanking the UI
- [x] `flutter analyze` passes

## Phase 6 - Runtime Cutover

### Scope

- Remove direct runtime dependence on Firestore listeners for fully migrated homeowner features.

### Checklist

- [x] estimates runtime UI reads local repository streams only
- [x] designs runtime UI reads local repository streams only
- [x] assets runtime UI reads local repository streams only
- [x] gallery runtime UI reads local repository streams only
- [x] support readers or dashboard helpers are updated where needed
- [x] compatibility adapters remain only where a feature has not fully cut over
- [x] no duplicate permanent source of truth remains for completed features

### Verification Gate

- [ ] disabling network does not blank already-cached migrated features
- [ ] app restart still restores migrated feature data
- [ ] no cut-over feature screen depends on raw Firestore snapshot listeners as primary truth
- [x] `flutter analyze` passes

## Phase 7 - Cleanup And Final Verification

### Scope

- Clean up legacy in-memory-only stores and narrow SharedPreferences usage.
- Finish cross-user isolation, migration cleanup, and final verification.

### Checklist

- [x] in-memory-only business stores are retired or converted into compatibility wrappers
- [x] SharedPreferences is narrowed to allowed lightweight flags
- [x] Hive-only lightweight boxes are documented and scoped correctly
- [x] logout clears user-scoped local business data and pending sensitive sync rows
- [x] guest-scoped rows remain isolated from signed-in rows
- [ ] migration paths from legacy local/remote shapes are documented in code where needed
- [x] changelogs are updated with the implementation outcome

### Final Verification Gate

- [ ] signed-out guest flow works after restart
- [ ] sign out then sign in as another user does not leak local data
- [ ] Firestore unavailable but local DB populated still works for migrated surfaces
- [ ] stale gallery cache later refreshes successfully
- [ ] retry after transient timeout or permission-safe transient failure works
- [x] `flutter analyze` passes
- [x] targeted tests for migrated repositories/datasources/sync handlers pass
- [ ] manual weak-network smoke test completed

## Agent Execution Notes

Use the prompt pack in `docs/homeowner-offline-first-agent-prompts/`.

Rules for agent execution:

- one agent thread per prompt
- agents do not interrupt one another directly
- agents communicate only through dispatcher-owned handoff notes
- if a dependency lane is not complete, the waiting lane records `waiting` instead of freelancing into another scope
- lane ownership beats speed; avoid cross-lane edits unless the dispatcher explicitly lists a shared touchpoint

## Progress Log Template

Use this block when updating the dispatcher or reporting checklist progress:

```md
## Handoff

- Agent:
- Lane:
- Status:
- Completed:
- Remaining:
- Files changed:
- Verification:
- Waiting on:
- Next dispatcher action:
```
