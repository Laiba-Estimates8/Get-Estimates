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

## Prompt 1 - Final Auth Cleanup And Legacy Auth Page Removal

```md
Complete the final homeowner auth cleanup so the app can remove the remaining legacy auth presentation and compatibility ownership.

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
- keep the existing feature-owned auth repository, use cases, Cubits, guest sheet flow, and support models as the canonical path
- move router targets and live imports away from `lib/presentation/pages/auth`
- remove or reduce the remaining legacy auth pages from `lib/presentation/pages/auth`
- retire compatibility code only where the cutover is proven clean
- leave `core/auth` with only clearly-justified leftover technical or temporary utility files
- update the coordination file and changelogs

Do not delete legacy files until import searches and targeted analyzer checks are clean.
```

## Prompt 2 - Remove Communication And Account Wrappers

```md
Complete the final cleanup of homeowner profile, notifications, messaging, and projects so their wrapper role pages and leftover business-owned helpers can be removed safely.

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
- keep the current feature-owned pages and repositories as the canonical owners
- remove remaining wrapper role pages only after router/import cutover is ready
- remove or reduce leftover business-owned helpers from `core/home_owner`
- verify that no live route or import still depends on the deleted wrapper paths
- update coordination and changelogs
```

## Prompt 3 - Remove Inspiration, AI Chat, And Space Designer Wrappers

```md
Complete the final cleanup of homeowner inspiration gallery, AI chat, and space designer now that their feature-owned destinations exist.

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
- keep the existing feature-owned pages and helpers as the canonical owners
- remove remaining wrapper pages and compatibility exports only after import searches are clean
- leave only technical SDK/client infrastructure in `core/`
- reduce copied legacy inline page state where it still blocks clean ownership
- update coordination and changelogs
```

## Prompt 4 - Final Estimate And Checkout Cleanup

```md
Complete the final estimate and checkout cleanup so the app can delete the remaining legacy estimate role-page wrappers and old compatibility helpers.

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
- keep the current feature-owned estimate and checkout slices as the canonical owners
- finish direct-import cleanup so wrappers under legacy role pages can be deleted
- reduce or remove remaining estimate and checkout reliance on `lib/data/services/` and `core/home_owner/`
- classify pricing, preview, saved-estimate, checkout, and PDF responsibilities into final feature-owned or technical-only homes
- update coordination and changelogs
```

## Prompt 5 - Router Cutover, Legacy Deletion, And Final Cleanup

```md
Perform the final homeowner clean-architecture cleanup and delete the legacy folder structure only after all migration gates in `apps/homeowner-app/docs/architecture/homeowner-final-migration-and-legacy-deletion-plan.md` are satisfied.

Scope:
- `apps/homeowner-app/lib/app/router/**`
- `apps/homeowner-app/lib/presentation/**`
- `apps/homeowner-app/lib/data/**`
- `apps/homeowner-app/lib/screens/**`
- business-owned leftovers under `apps/homeowner-app/lib/core/auth/**`
- business-owned leftovers under `apps/homeowner-app/lib/core/home_owner/**`

Do not edit:
- shared Firebase contracts unless separately approved
- unrelated apps

Required outcomes:
- verify router targets are already cut over from legacy auth, onboarding, role, and debug pages
- verify there are no live imports to legacy folders
- verify canonical feature/shared/core imports are already in place
- delete legacy folders in safe order only when allowed
- remove temporary compatibility adapters
- run targeted analyzer checks and any broader verification needed
- update coordination and changelogs with the deletion status

If the deletion gates are not yet met, do not force deletion. Update the docs with exactly what still blocks removal.
```
