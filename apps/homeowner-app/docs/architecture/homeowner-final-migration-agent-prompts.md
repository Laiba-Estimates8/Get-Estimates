# Homeowner Final Migration Agent Prompts

Use these five prompts for the final homeowner migration wave.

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

Every agent must claim its lane in `homeowner-clean-architecture-coordination.md` before editing anything.

## Prompt 1 - Router And Startup Final Cutover

```md
Complete the final homeowner router and startup cutover so no route registration depends on legacy onboarding, help, placeholder, fabricator, or debug page ownership.

Scope:
- `apps/homeowner-app/lib/app/router/**`
- feature-owned replacements for onboarding/help/placeholder/fabricator pages if missing
- `apps/homeowner-app/lib/main.dart` only if startup cleanup truly requires it
- matching legacy page files under `apps/homeowner-app/lib/presentation/pages/**` only for safe wrapper reduction or deletion

Do not edit:
- bid-project pricing widgets
- estimate feature widget cleanup
- shared Firebase rules, indexes, or backend contracts

Required outcomes:
- remove all legacy `presentation/pages/**` and `screens/**` imports from `app_router.dart`
- create canonical feature-owned route targets where needed
- keep route behavior stable during the cutover
- delete or reduce legacy route-owner pages only after targeted analyzer checks are clean
- update the coordination file and changelogs

Success gate:
- `rg "package:app/presentation/pages/|package:app/screens/" apps/homeowner-app/lib/app/router/app_router.dart` returns zero
```

## Prompt 2 - Shell And Home Surface Final Ownership

```md
Complete the final homeowner shell and home-surface migration so the shell no longer depends on legacy home-interface ownership.

Scope:
- `apps/homeowner-app/lib/features/shell/**`
- legacy shell/home files still acting as canonical owners
- shell-facing helpers in `apps/homeowner-app/lib/core/home_owner/**` when they clearly belong to shell or home-surface ownership

Do not edit:
- app router ownership except through stable imports already coordinated with Prompt 1
- bid-project pricing widgets
- shared Firebase rules, indexes, or backend contracts

Required outcomes:
- move home-surface ownership behind feature-owned shell pages/widgets
- remove `HomeOwnerMainShell` dependencies on legacy home-interface and floating-cart paths
- reduce shell-owned business behavior in `core/home_owner`
- keep the app running with temporary adapters only where absolutely necessary
- update the coordination file and changelogs

Success gate:
- the shell imports canonical feature/shared/core paths only
```

## Prompt 3 - Legacy Presentation Widget Import Elimination

```md
Complete the final homeowner widget cutover so feature pages stop importing legacy `presentation/widgets/**`.

Scope:
- remaining reusable widgets under `apps/homeowner-app/lib/presentation/widgets/**`
- final destinations under `apps/homeowner-app/lib/shared/**`, `apps/homeowner-app/lib/features/**`, and `apps/homeowner-app/lib/features/shell/**`
- remaining feature pages that still import those legacy widgets

Do not edit:
- router startup ownership
- auth business logic
- shared Firebase rules, indexes, or backend contracts

Required outcomes:
- replace all live `package:app/presentation/` imports with canonical `shared/**`, `features/**`, or technical `core/**` imports
- move reusable widgets into `shared/` only when they are truly shared
- move feature-specific widgets into the owning feature instead of `shared/`
- remove compatibility wrappers only after import searches and targeted analyzer checks are clean
- update the coordination file and changelogs

Success gate:
- `rg "package:app/presentation/" apps/homeowner-app/lib` returns zero
```

## Prompt 4 - Legacy Data And Core Classification Finalization

```md
Complete the final homeowner data/core classification so the app can remove the last legacy data layer and business-owned core leftovers.

Scope:
- `apps/homeowner-app/lib/data/**`
- business-owned files under `apps/homeowner-app/lib/core/auth/**`
- business-owned files under `apps/homeowner-app/lib/core/home_owner/**`
- final canonical destinations under `apps/homeowner-app/lib/features/**`, `apps/homeowner-app/lib/shared/**`, or technical `apps/homeowner-app/lib/core/**`

Do not edit:
- unrelated router ownership
- shared Firebase rules, indexes, or backend contracts
- broad widget cleanup except where required for a moved owner

Required outcomes:
- remove all live `package:app/data/` imports
- classify remaining `core/auth` and `core/home_owner` files into final owners
- leave `core/` technical only
- empty or delete `lib/data/` when safe
- update the coordination file and changelogs

Success gates:
- `rg "package:app/data/" apps/homeowner-app/lib` returns zero
- `core/auth/` and `core/home_owner/` no longer own feature business logic
```

## Prompt 5 - Final Delete, Verification, And Completion Audit

```md
Perform the final homeowner legacy deletion and completion audit only after Prompts 1 to 4 have cleared their success gates.

Scope:
- `apps/homeowner-app/lib/presentation/**`
- `apps/homeowner-app/lib/data/**`
- any remaining legacy `screens` dependency
- business-owned leftovers under `apps/homeowner-app/lib/core/auth/**`
- business-owned leftovers under `apps/homeowner-app/lib/core/home_owner/**`
- final verification in `apps/homeowner-app/lib/app/router/**`

Do not edit:
- unrelated apps
- shared Firebase rules, indexes, or backend contracts

Required outcomes:
- verify router imports are already clean
- verify `presentation`, `data`, and `screens` import searches are already clean
- delete remaining legacy files and folders in safe order
- run targeted analyzer checks and broader homeowner verification as practical
- update the coordination file, migration docs, and changelogs with the true final status

Hard rule:
- if any gate from Prompts 1 to 4 is still red, do not force deletion; update the docs with the exact remaining blocker instead
```
