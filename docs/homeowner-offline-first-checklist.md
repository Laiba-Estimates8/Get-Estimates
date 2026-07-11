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

Overall implementation completion: **0%**

Phase status:

- Phase 1 - Foundation: `not started`
- Phase 2 - Saved Estimates + Drafts: `not started`
- Phase 3 - Saved Designs: `not started`
- Phase 4 - Purchased Assets: `not started`
- Phase 5 - Inspiration Gallery: `not started`
- Phase 6 - Runtime Cutover: `not started`
- Phase 7 - Cleanup + Final Verification: `not started`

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

- [ ] `pubspec.yaml` includes Drift runtime, Drift codegen, Hive, and required build tooling.
- [ ] `core/persistence/database/app_database.dart` exists.
- [ ] Database bootstrap is wired into homeowner app startup/DI safely.
- [ ] Shared sync types exist:
  - [ ] `EntitySyncStatus`
  - [ ] `SyncTaskStatus`
  - [ ] `SyncOperation`
- [ ] `core/sync/` contains queue, scheduler, retry/backoff, and handler-dispatch scaffolding.
- [ ] User-scoped owner strategy is defined for local rows and sync tasks.
- [ ] Guest scope strategy is defined for device-only drafts and estimates.
- [ ] No migrated presentation layer depends directly on new Drift internals; repositories or datasources own persistence access.

### Verification Gate

- [ ] `flutter analyze` passes in `apps/homeowner-app`
- [ ] homeowner app boots with database initialization enabled
- [ ] database migrations run on clean install
- [ ] sync queue can be instantiated and enqueue a test task without crashing

## Phase 2 - Saved Estimates And Drafts

### Scope

- Migrate saved estimates and in-progress calculator drafts to Drift.
- Unify guest-local and signed-in estimates under one local-first model.

### Checklist

- [ ] Canonical local saved-estimate model exists.
- [ ] Canonical local estimate-draft model exists.
- [ ] Drift tables exist for:
  - [ ] saved estimates
  - [ ] estimate drafts
  - [ ] estimate reopen/detail payload support
  - [ ] sync queue links where needed
- [ ] Local datasource exists for estimates.
- [ ] Repository contract exposes local-first watch/refresh/save/delete behavior.
- [ ] `SavedEstimatesStore` is either migrated behind the repository or retired from being the source of truth.
- [ ] Signed-in estimate list no longer depends on raw Firestore streams as the runtime source.
- [ ] Guest/device-only estimates survive app restart.
- [ ] Drafts survive app restart.
- [ ] Estimate save/delete/update mutations enqueue sync tasks transactionally.
- [ ] Firestore `saved_estimates` remains the sync target, not the live UI source.

### Verification Gate

- [ ] cold-start offline shows previously saved guest estimates
- [ ] cold-start offline shows previously synced homeowner estimates
- [ ] restart restores in-progress drafts for each supported estimate flow
- [ ] offline create/update/delete estimate reconciles after reconnect
- [ ] detail reopen works from local persisted payloads
- [ ] `flutter analyze` passes

## Phase 3 - Saved Designs

### Scope

- Replace Firestore-string-backed runtime wishlist state with a Drift-backed local-first implementation.

### Checklist

- [ ] Canonical local saved-design model exists.
- [ ] Drift table exists for saved designs.
- [ ] Local datasource exists for saved designs.
- [ ] Repository contract exposes local-first watch/refresh/toggle behavior.
- [ ] `DesignWishlist` is migrated behind a repository or retired as runtime truth.
- [ ] Heart/unheart writes update local state first.
- [ ] Toggle sync compaction keeps only the latest intended state for reconciliation.
- [ ] Saved design details can reopen offline from cached metadata.
- [ ] Firestore `users/{uid}.savedDesignStrings` is used only for sync/refresh after cutover.

### Verification Gate

- [ ] saved designs survive restart
- [ ] offline heart/unheart works
- [ ] reconnect sync matches final local intent
- [ ] local search on saved designs works
- [ ] `flutter analyze` passes

## Phase 4 - Purchased Assets

### Scope

- Move purchased assets and ownership metadata to Drift-backed local-first storage.

### Checklist

- [ ] Canonical local purchased-asset model exists.
- [ ] Drift table exists for purchased assets.
- [ ] Architecture payment-term metadata is stored locally.
- [ ] Local datasource exists for purchased assets.
- [ ] Repository contract exposes local-first read plus refresh behavior.
- [ ] `PurchasedAssetsStore` is migrated behind the repository or retired as runtime truth.
- [ ] Product-detail ownership checks read local repository state after cutover.
- [ ] Firestore `users/{uid}.purchasedAssetStrings` becomes refresh/sync source only.
- [ ] Checkout success updates local asset state safely before remote reconciliation completes.

### Verification Gate

- [ ] My Assets survives restart
- [ ] My Assets opens offline after prior sync
- [ ] ownership checks work offline
- [ ] architecture remaining-payment labels work from local state
- [ ] reconnect refresh preserves server-authoritative entitlements
- [ ] `flutter analyze` passes

## Phase 5 - Inspiration Gallery

### Scope

- Move the gallery from session-cache-only behavior to a Drift-backed local-first browse and search model.

### Checklist

- [ ] Canonical local inspiration-gallery item model exists.
- [ ] Drift table exists for gallery catalog items.
- [ ] Gallery metadata stored locally includes:
  - [ ] category and subcategory
  - [ ] hero/fallback image URLs
  - [ ] gallery image URLs
  - [ ] aspect ratio
  - [ ] tags
  - [ ] description
  - [ ] linked product id
- [ ] Local datasource exists for gallery items.
- [ ] Repository contract exposes local-first watch/search/filter/refresh behavior.
- [ ] `InspirationRepository` is reduced to compatibility acceleration only or retired from source-of-truth status.
- [ ] Gallery page reads from local persisted rows after cutover.
- [ ] Gallery filters and search work from local rows.
- [ ] Gallery detail page can open offline when metadata is cached.
- [ ] Staleness policy is implemented and documented in code.

### Verification Gate

- [ ] cold-start offline can show cached gallery rows
- [ ] local category and subcategory filtering works
- [ ] local text search works
- [ ] product details can open from cached gallery metadata
- [ ] reconnect refresh updates local rows without blanking the UI
- [ ] `flutter analyze` passes

## Phase 6 - Runtime Cutover

### Scope

- Remove direct runtime dependence on Firestore listeners for fully migrated homeowner features.

### Checklist

- [ ] estimates runtime UI reads local repository streams only
- [ ] designs runtime UI reads local repository streams only
- [ ] assets runtime UI reads local repository streams only
- [ ] gallery runtime UI reads local repository streams only
- [ ] support readers or dashboard helpers are updated where needed
- [ ] compatibility adapters remain only where a feature has not fully cut over
- [ ] no duplicate permanent source of truth remains for completed features

### Verification Gate

- [ ] disabling network does not blank already-cached migrated features
- [ ] app restart still restores migrated feature data
- [ ] no cut-over feature screen depends on raw Firestore snapshot listeners as primary truth
- [ ] `flutter analyze` passes

## Phase 7 - Cleanup And Final Verification

### Scope

- Clean up legacy in-memory-only stores and narrow SharedPreferences usage.
- Finish cross-user isolation, migration cleanup, and final verification.

### Checklist

- [ ] in-memory-only business stores are retired or converted into compatibility wrappers
- [ ] SharedPreferences is narrowed to allowed lightweight flags
- [ ] Hive-only lightweight boxes are documented and scoped correctly
- [ ] logout clears user-scoped local business data and pending sensitive sync rows
- [ ] guest-scoped rows remain isolated from signed-in rows
- [ ] migration paths from legacy local/remote shapes are documented in code where needed
- [ ] changelogs are updated with the implementation outcome

### Final Verification Gate

- [ ] signed-out guest flow works after restart
- [ ] sign out then sign in as another user does not leak local data
- [ ] Firestore unavailable but local DB populated still works for migrated surfaces
- [ ] stale gallery cache later refreshes successfully
- [ ] retry after transient timeout or permission-safe transient failure works
- [ ] `flutter analyze` passes
- [ ] targeted tests for migrated repositories/datasources/sync handlers pass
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
