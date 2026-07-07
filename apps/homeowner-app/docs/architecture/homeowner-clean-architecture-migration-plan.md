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

Final architecture completion still needs a dedicated Lane E audit after the
active implementation handoffs are reconciled.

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

`Lane E - Final Verification And Merge Audit` is still required.

The legacy deletion lanes are green, and the latest core-boundary search is
green, but final architecture completion should not be claimed until
implementation handoffs are reconciled and Lane E re-runs the final checks:

- `Lane B - Shared/App Rehoming Support` is still marked `In progress`
- `Lane C - Messaging And Notification Ownership Follow-Through` is still marked `In progress`
- `Lane D - AI Chat And Estimate Assistant Ownership` has handed off as passed
- Lane E must re-read the latest handoffs before marking the migration
  architecture-complete

Final checks for Lane E:

- `rg "package:app/features/" apps/homeowner-app/lib/core`
- `flutter analyze`

## Latest Lane E Re-Audit On 2026-07-07

Lane E re-read the rule stack and coordination record again and did not run the
final completion gates. The audit remains blocked because active implementation
claims are still open and there is no completed handoff showing that Lanes A-D
are all green.

Current blockers from that earlier audit:

- Lane A has not passed the core-boundary cleanup gate yet
- Lane B has no completed handoff
- Lane C has no completed handoff
- Lane D is still in progress on the AI chat and estimate-assistant ownership
  files that overlap the remaining core-boundary cleanup area

Lane D has since handed off cleanly and removed the AI assistant blocker from
`core/**`.

## Next Execution Prompt

Use this prompt only if Lane E finds the core-boundary gate has regressed:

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
has one architecture-hardening lane left before it fully matches the strict
`ARCHITECTURE.md` rule set.
