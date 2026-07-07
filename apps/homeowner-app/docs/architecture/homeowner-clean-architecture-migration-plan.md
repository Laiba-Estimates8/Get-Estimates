# Homeowner App Clean Architecture Migration Plan

This document is the current source-of-truth plan for the homeowner app
migration against
[ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md).

## Current Status

The homeowner app has completed the legacy-folder migration, router cutover,
and final legacy deletion.

The app is also analyzer-clean as of `2026-07-07`:

- `flutter analyze` in `apps/homeowner-app` -> `No issues found!`

The latest Lane D recheck also cleared the strict `core/** -> features/**`
import gate:

- `rg "package:app/features/" apps/homeowner-app/lib/core` -> `0` matches

The final Lane J audit has now run, and architecture completion remains blocked
until the remaining strict presentation-boundary blockers are cleared.

The latest Lane J re-run on `2026-07-07` confirmed that this is still the only
remaining non-green gate: legacy imports, router, `core/**`, `shared/**`, and
full app analysis all remain green in the same worktree.

## What Is Complete

The following migration goals are already complete:

- feature-first ownership under `lib/features/`
- reusable app-level ownership under `lib/shared/`
- router and startup ownership under `lib/app/`
- deletion of legacy `lib/presentation/`
- deletion of legacy `lib/data/`
- deletion of legacy `lib/screens/`
- deletion of business-owned `lib/core/auth/`
- deletion of business-owned `lib/core/home_owner/`

## Verified Legacy Deletion Gates On 2026-07-07

Filesystem counts:

- `lib/presentation/`: `0`
- `lib/data/`: `0`
- `lib/core/auth/`: `0`
- `lib/core/home_owner/`: `0`
- `lib/screens/`: `0`

Legacy import counts under homeowner `lib/` and `test/`:

- `package:app/presentation/`: `0`
- `package:app/data/`: `0`
- `package:app/screens/`: `0`
- `package:app/core/home_owner/`: `0`
- `package:app/core/auth/`: `0`

These deletion gates remain green.

## Remaining Architecture Checkpoint

`ARCHITECTURE.md` requires:

- `core/` is technical infrastructure only
- `core must not depend on features`

The previous remaining blocker was:

- `rg "package:app/features/" apps/homeowner-app/lib/core` returned matches

The latest Lane D check on `2026-07-07` returned zero matches. Current blocking
imports:

- None found by the latest core-boundary search

## Final Audit Status On 2026-07-07

`Lane J - Final Verification And Completion Audit` re-ran the homeowner
checklist commands and `flutter analyze`.

Those command gates are green, but final architecture completion is still
blocked by the strict ownership issues surfaced by
`apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict`.

The app/shared backend-owner exceptions that previously blocked completion have
already been re-homed. The remaining blockers now sit in feature presentation
layers across:

- auth and onboarding
- bid projects, projects, messaging, and profile
- estimates and checkout
- inspiration, shell, and space designer

Because of those blockers, the homeowner app should not yet be marked 100%
aligned with `ARCHITECTURE.md`.

## Next Execution Prompt

Use this prompt only if the core-boundary gate regresses again:

```md
Lane A - Core Boundary Cleanup

Fix every homeowner `core -> features` import so `core/**` is technical-only
again per `ARCHITECTURE.md`.

Start with:
- the files returned by `rg "package:app/features/" apps/homeowner-app/lib/core`

Rules:
- keep `core/**` technical only
- move business-owned logic back to `features/**`, `shared/**`, or `app/**`
- do not recreate legacy `presentation/`, `data/`, or `screens/`
- keep backend access inside feature repositories/datasources
- do not change shared Firebase contracts

Expected outcome:
- `rg "package:app/features/" apps/homeowner-app/lib/core` returns zero
- `flutter analyze` stays clean

Suggested migration direction:
- move auth-intent cross-feature value ownership out of `features/auth` and
  into a shared or app-level owner
- move gallery-specific warmup orchestration out of `core/images`
- move homeowner notification navigation and messaging bootstrap out of
  `core/services/notification_service.dart`
- keep AI estimate assistant ownership in
  `features/ai_chat/data/services/home_owner_ai_estimate_assistant.dart`
```

## Recommended Execution Order

1. Remove shared value-model leakage from `core/storage/`
2. Split gallery/business warmup ownership away from `core/images/`
3. Re-home feature navigation/bootstrap behavior out of
   `core/services/notification_service.dart`
4. Keep AI estimate assistant behavior in the feature-owned AI chat service
5. Re-run boundary verification and analyzer

## Success Gates

The migration can be honestly treated as fully architecture-complete only when
all of these are true at the same time:

1. legacy folder deletion gates stay green
2. router imports stay clean
3. `rg "package:app/features/" apps/homeowner-app/lib/core` returns zero
4. `flutter analyze` returns `No issues found!`
5. `apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict`
   finishes clean
6. app/shared backend ownership exceptions stay green
7. the scoped strict-boundary cleanup lanes K-N have either passed or
   documented exact accepted exceptions

## Final Target Structure

```text
apps/homeowner-app/lib/
├── app/
├── core/
├── shared/
└── features/
    ├── auth/
    ├── shell/
    ├── profile/
    ├── notifications/
    ├── messaging/
    ├── projects/
    ├── bid_projects/
    ├── checkout/
    ├── inspiration_gallery/
    ├── ai_chat/
    ├── space_designer/
    └── estimates/
        ├── aluminum_panels/
        ├── ceilings/
        ├── main_gate/
        ├── preview/
        ├── safety_grills/
        ├── saved_estimates/
        ├── shared/
        ├── wardrobe_panels/
        └── windows/
```

## Honest Conclusion

The homeowner app is complete from a legacy-deletion perspective, but it still
has strict feature presentation-boundary hardening left before it fully matches
the `ARCHITECTURE.md` rule set.
