# Homeowner Final Migration Agent Prompts

Use these prompts after the initial migration waves when the goal is to finish the homeowner clean-architecture migration and delete the legacy folder structure safely.

Every prompt assumes the agent must read:

- `AGENTS.md`
- `agent-rules-skills/MASTER_RULES.md`
- `agent-rules-skills/getestimates-master-rules/references/change-log-rules.md`
- `agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md`
- `agent-rules-skills/architecture/ARCHITECTURE.md`
- `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-migration-plan.md`
- `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-audit-2026-07-06.md`
- `apps/homeowner-app/docs/architecture/homeowner-final-migration-and-legacy-deletion-plan.md`
- `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`

## Prompt 1 - Finish Auth And Remove Legacy Auth Pages

```md
Complete the homeowner auth migration so the app can remove the remaining legacy auth presentation and business-flow ownership.

Scope:
- `apps/homeowner-app/lib/features/auth/**`
- legacy auth pages under `apps/homeowner-app/lib/presentation/pages/auth/**`
- business-owned auth helpers under `apps/homeowner-app/lib/core/auth/**`
- compatibility adapter `apps/homeowner-app/lib/data/repositories/authentication_repository.dart` only if still needed during cutover

Do not edit:
- estimate features
- bid project features
- shared Firebase rules, indexes, or backend contracts

Required outcomes:
- move remaining guest-auth sheet orchestration behind feature Cubits and use cases
- move business-owned auth support types out of `core/auth`
- reduce or remove legacy auth pages from `lib/presentation/pages/auth`
- keep the app running with temporary adapters only where absolutely necessary
- update the coordination file and changelogs

Do not delete legacy files until import searches and targeted analyzer checks are clean.
```

## Prompt 2 - Finish Communication And Account Features

```md
Complete the migration of homeowner profile, notifications, messaging, and projects so their remaining legacy role pages can be removed.

Scope:
- `apps/homeowner-app/lib/features/profile/**`
- `apps/homeowner-app/lib/features/notifications/**`
- `apps/homeowner-app/lib/features/messaging/**`
- `apps/homeowner-app/lib/features/projects/**`
- matching legacy role pages and business-owned helpers under `apps/homeowner-app/lib/presentation/pages/roles/**` and `apps/homeowner-app/lib/core/home_owner/**`

Do not edit:
- auth internals except through stable contracts
- estimate features
- Firebase rules, indexes, or backend contracts

Required outcomes:
- move remaining role pages into feature-owned presentation folders
- keep Firebase/data access inside feature repositories and data layers
- remove or reduce business-owned helpers from `core/home_owner`
- prepare the legacy role pages for deletion with compatibility checks
- update coordination and changelogs
```

## Prompt 3 - Finish Inspiration, AI Chat, And Space Designer

```md
Complete the migration of homeowner inspiration gallery, AI chat, and space designer flows to their final feature-owned clean-architecture structure.

Scope:
- `apps/homeowner-app/lib/features/inspiration_gallery/**`
- `apps/homeowner-app/lib/features/ai_chat/**`
- `apps/homeowner-app/lib/features/space_designer/**`
- matching legacy pages under `apps/homeowner-app/lib/presentation/pages/roles/**`
- matching business-owned helpers under `apps/homeowner-app/lib/core/home_owner/**` and feature-specific service wrappers when applicable

Do not edit:
- auth lane internals
- shell router ownership unless explicitly coordinated
- shared Firebase contracts unless separately approved

Required outcomes:
- move pages and state to feature-owned presentation folders
- move repositories and business helpers into feature-owned data/domain/application layers
- leave only technical SDK/client infrastructure in `core/`
- prepare the old legacy pages and helpers for deletion
- update coordination and changelogs
```

## Prompt 4 - Finish Estimate And Checkout Migration

```md
Complete the homeowner estimate and checkout migration so the app can delete the remaining legacy estimate role pages and old `lib/data/services` estimate helpers.

Scope:
- `apps/homeowner-app/lib/features/estimates/**`
- `apps/homeowner-app/lib/features/checkout/**`
- matching legacy estimate and checkout pages under `apps/homeowner-app/lib/presentation/pages/roles/**`
- matching estimate and checkout helpers under `apps/homeowner-app/lib/data/services/**` and `apps/homeowner-app/lib/core/home_owner/**`

Do not edit:
- auth internals
- unrelated router ownership unless coordinated
- shared Firebase contracts unless separately approved

Required outcomes:
- split the estimate domain into feature-owned estimate sub-slices aligned with `ARCHITECTURE.md`
- move pricing, preview, saved-estimate, checkout, and PDF responsibilities to feature-owned layers
- reduce reliance on `lib/data/services/` and `core/home_owner/`
- prepare estimate and checkout legacy pages for deletion
- update coordination and changelogs
```

## Prompt 5 - Legacy Deletion And Final Cleanup

```md
Perform the final homeowner clean-architecture cleanup and delete the legacy folder structure only after all migration gates in `apps/homeowner-app/docs/architecture/homeowner-final-migration-and-legacy-deletion-plan.md` are satisfied.

Scope:
- `apps/homeowner-app/lib/presentation/**`
- `apps/homeowner-app/lib/data/**`
- `apps/homeowner-app/lib/screens/**`
- business-owned leftovers under `apps/homeowner-app/lib/core/auth/**`
- business-owned leftovers under `apps/homeowner-app/lib/core/home_owner/**`

Do not edit:
- shared Firebase contracts unless separately approved
- unrelated apps

Required outcomes:
- verify there are no live imports to legacy folders
- verify router targets and feature imports are already cut over
- delete legacy folders in safe order only when allowed
- remove temporary compatibility adapters
- run targeted analyzer checks and any broader verification needed
- update coordination and changelogs with the deletion status

If the deletion gates are not yet met, do not force deletion. Update the docs with exactly what still blocks removal.
```
