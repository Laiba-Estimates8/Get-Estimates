# Homeowner Migration Prompt Pack

Use these prompts to run parallel chats against the homeowner migration plan without overlapping work.

Every prompt assumes the agent must first read:

- `AGENTS.md`
- `agent-rules-skills/MASTER_RULES.md`
- `agent-rules-skills/getestimates-master-rules/references/change-log-rules.md`
- `agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md`
- `agent-rules-skills/architecture/ARCHITECTURE.md`
- `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-migration-plan.md`
- `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`

## Prompt 1 - Auth Lane

```md
Migrate the homeowner auth flow to the clean architecture target described in `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-migration-plan.md`.

Your lane is Auth only.

Scope:
- `apps/homeowner-app/lib/features/auth/**`
- temporary auth adapters only if needed in `apps/homeowner-app/lib/app/**`

Do not edit:
- estimate features
- bid project features
- generic shared widget extraction unless auth-specific
- Firebase rules, indexes, or shared backend contracts

Required outcomes:
- move homeowner auth UI state to Bloc or Cubit driven MVVM
- define or complete auth domain contracts, use cases, and repository implementation boundaries
- reduce business logic in `lib/core/auth`, `lib/presentation/pages/auth`, and `lib/data/repositories/authentication_repository.dart`
- keep the app running with compatibility adapters if needed

Before editing, claim Lane A in `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`.
Update homeowner and repo-wide changelogs before finishing.
```

## Prompt 2 - Shared UI Lane

```md
Extract reusable homeowner UI and app-level helpers into `apps/homeowner-app/lib/shared/**` following `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-migration-plan.md`.

Your lane is Shared UI only.

Scope:
- `apps/homeowner-app/lib/shared/**`
- reusable widget moves from `apps/homeowner-app/lib/presentation/widgets/**`

Do not edit:
- feature business logic
- route logic
- auth orchestration
- Firebase or backend contracts

Required outcomes:
- create a clean `shared/` baseline
- move only truly reusable widgets and helpers
- leave feature-specific widgets inside features or note them for the right lane
- update imports safely without broad unrelated rewrites

Before editing, claim Lane B in `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`.
Update homeowner and repo-wide changelogs before finishing.
```

## Prompt 3 - Shell And Navigation Lane

```md
Align the homeowner app shell, routing, and navigation structure to the clean architecture plan in `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-migration-plan.md`.

Your lane is Shell and Navigation only.

Scope:
- `apps/homeowner-app/lib/app/**`
- `apps/homeowner-app/lib/features/shell/**`
- shell-specific widgets currently living in `apps/homeowner-app/lib/presentation/widgets/**`

Do not edit:
- auth internals beyond stable integration points
- estimate business rules
- bid project domain logic
- Firebase rules, indexes, or shared backend contracts

Required outcomes:
- keep app-wide bootstrap, router, theme, and navigation in the correct layers
- create feature ownership for shell behavior
- reduce shell-specific logic inside legacy presentation folders
- use compatibility adapters where necessary to keep routing stable

Before editing, claim Lane C in `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`.
Update homeowner and repo-wide changelogs before finishing.
```

## Prompt 4 - Bid Projects And Communication Lane

```md
Migrate homeowner bid projects, messaging, notifications, and profile-adjacent flows toward feature-based clean architecture using `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-migration-plan.md`.

Your lane is Bid Projects and Communication only.

Scope:
- `apps/homeowner-app/lib/features/bid_projects/**`
- new `apps/homeowner-app/lib/features/messaging/**`
- new `apps/homeowner-app/lib/features/notifications/**`
- new `apps/homeowner-app/lib/features/profile/**`

Do not edit:
- estimate calculators
- auth internals
- shared shell ownership
- Firebase rules, indexes, or shared backend contracts unless separately approved

Required outcomes:
- move role-page logic into feature ownership
- keep backend access inside repositories and datasources
- use Bloc or Cubit for presentation state
- reduce homeowner messaging and notification business helpers under `lib/core/home_owner`

Before editing, claim Lane D in `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`.
Update homeowner and repo-wide changelogs before finishing.
```

## Prompt 5 - Estimates And Remaining Feature Lane

```md
Migrate the remaining homeowner business surfaces to feature-based clean architecture using `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-migration-plan.md`, with special focus on estimates.

Your lane is Estimates and Remaining Features only.

Scope:
- `apps/homeowner-app/lib/features/estimates/**`
- new `apps/homeowner-app/lib/features/checkout/**`
- new `apps/homeowner-app/lib/features/projects/**`
- new `apps/homeowner-app/lib/features/space_designer/**`
- new `apps/homeowner-app/lib/features/inspiration_gallery/**`
- new `apps/homeowner-app/lib/features/ai_chat/**`

Do not edit:
- auth files
- app shell files unless coordinated with the shell lane
- shared backend contracts unless a separate root-level migration is approved

Required outcomes:
- split homeowner estimate flows into clear feature slices like the fabricator app direction
- move repositories and datasources behind feature ownership
- move feature-specific UI out of legacy role pages over time
- keep technical-only clients in `core/` and business orchestration in features

Before editing, claim Lane E in `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`.
Update homeowner and repo-wide changelogs before finishing.
```
