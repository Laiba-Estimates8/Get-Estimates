# Homeowner Final Migration And Legacy Deletion Audit

This document records the current completion state of the homeowner legacy
deletion program and distinguishes it from the remaining architecture-hardening
work required by
[ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md).

## Legacy Deletion Status

The homeowner legacy deletion program remains complete.

The old homeowner legacy layers are still absent from the active app:

- `apps/homeowner-app/lib/presentation/`
- `apps/homeowner-app/lib/data/`
- `apps/homeowner-app/lib/screens/`
- business-owned leftovers formerly under `apps/homeowner-app/lib/core/auth/`
- business-owned leftovers formerly under
  `apps/homeowner-app/lib/core/home_owner/`

## Re-Verified On 2026-07-07

Current gate status:

- router cutover gate: green
- legacy import-search gate: green
- legacy filesystem deletion gate: green
- analyzer gate: green

Verification used in this refresh:

- `flutter analyze` -> `No issues found!`
- legacy folder count checks
- legacy import-search checks

## Important Correction

Legacy deletion is complete, but the homeowner migration should not currently
be described as fully architecture-complete.

`ARCHITECTURE.md` requires `core/**` to be technical-only and forbids
`core/** -> features/**` dependencies.

That rule was previously violated by core imports surfaced by:

- `rg "package:app/features/" apps/homeowner-app/lib/core`

The latest Lane D recheck on `2026-07-07` returned zero matches for that search.
Current blocking files:

- None found by the latest core-boundary search

## What This Means

The hard legacy-deletion gates are green, so no legacy folders need to be
restored and no deletion blocker remains.

The only remaining migration work is strict post-deletion architecture
hardening:

- clear the repeatable verification script warning set for feature
  presentation/backend ownership
- complete the scoped cleanup lanes K-N or document exact accepted exceptions
- keep analyzer and the legacy-deletion gates green while the final ownership
  cleanup lands

## Next Required Work

The remaining work is no longer another legacy-deletion lane. It is the strict
ownership cleanup needed after Lane J's audit:

- clear the strict presentation/backend warning set from
  `verify-homeowner-architecture.ps1 -Strict`
- finish the scoped feature cleanup lanes K-N and re-run final verification
- keep all checklist import gates and `flutter analyze` green while doing so

## Final Audit Status On 2026-07-07

`Lane J - Final Verification And Completion Audit` re-ran the deletion-era
checks, the homeowner checklist commands, and `flutter analyze`.

The latest re-run on `2026-07-07` confirmed there is no legacy-deletion
regression: the remaining non-green state is still limited to strict
presentation-boundary findings from
`apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict`.

Legacy deletion remains passed, but strict architecture completion is still
blocked. The current remaining blockers are the feature presentation files
reported by `apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict`.

Those blockers currently span:

- auth and onboarding
- bid projects, projects, messaging, and profile
- estimates and checkout
- inspiration, shell, and space designer

## Conclusion

The homeowner legacy deletion audit remains passed.

The homeowner migration is now in post-deletion architecture-hardening rather
than legacy cleanup, and it should stay below 100% completion until the strict
feature presentation-boundary blockers above are resolved or explicitly
accepted.
