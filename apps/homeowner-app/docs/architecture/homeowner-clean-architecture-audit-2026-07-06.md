# Homeowner Clean Architecture Audit

Audit date: `2026-07-06`

This document records the true current migration status of `apps/homeowner-app`
against [ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md)
and the repo Flutter rules.

## Verdict

The homeowner legacy migration is complete, but the strict architecture audit
is not yet complete.

The app now resolves through canonical `app/**`, `features/**`, `shared/**`, and
technical `core/**` ownership only for the legacy-folder cutover, but the
remaining ownership blockers documented in the checklist still prevent an
honest 100% `ARCHITECTURE.md` completion claim.

## Current Measured State

Current filesystem counts:

- `lib/presentation/`: `0` files
- `lib/data/`: `0` files
- `lib/core/auth/`: `0` files
- `lib/core/home_owner/`: `0` files
- `lib/screens/`: `0` files

Current legacy-import counts under homeowner `lib/`:

- files importing `package:app/presentation/`: `0`
- files importing `package:app/data/`: `0`
- files importing `package:app/screens/`: `0`

Current legacy-import counts under homeowner `lib/` and `test/`:

- files importing `package:app/core/home_owner/`: `0`
- files importing `package:app/core/auth/`: `0`

Current router status:

- `apps/homeowner-app/lib/app/router/app_router.dart` has `0` imports from
  `presentation/pages/**`
- `apps/homeowner-app/lib/app/router/app_router.dart` has `0` imports from
  `screens/**`

## What Is Now Aligned

- `lib/app/` remains the app/bootstrap and router surface
- `lib/features/` owns homeowner business and presentation slices
- `lib/shared/` owns reusable homeowner UI, models, and app-level helpers
- `lib/core/` remains the technical-only foundation surface
- the former legacy folders `lib/presentation/`, `lib/data/`, and `lib/screens/`
  are no longer part of the homeowner runtime structure

## Final Lane Status

The legacy deletion and cleanup lanes are green:

- router and startup cutover: passed
- shell and home-surface ownership cutover: passed
- presentation widget cleanup: passed
- data and core classification: passed
- final deletion and legacy verification: passed

The strict post-deletion architecture audit is still blocked by the remaining
checklist issues:

- direct backend reads still exist in `app/**` and `shared/**`
- the repeatable architecture verification script still reports
  presentation-layer backend/infrastructure warnings

## Remaining Migration Blockers

The current strict architecture blockers are:

- `apps/homeowner-app/lib/app/notifications/homeowner_notification_navigation.dart`
- `apps/homeowner-app/lib/app/startup/splash_page.dart`
- `apps/homeowner-app/lib/shared/data/inspiration/active_inspiration_firestore_source.dart`
- the feature presentation warning set currently surfaced by
  `apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1`

## Verification Used For This Refresh

Re-verified during this documentation update:

- filesystem counts for `lib/presentation/`, `lib/data/`, `lib/core/auth/`,
  `lib/core/home_owner/`, and `lib/screens/`
- import searches for:
  - `package:app/presentation/`
  - `package:app/data/`
  - `package:app/screens/`
  - `package:app/core/home_owner/`
  - `package:app/core/auth/`
- router import search for:
  - `package:app/presentation/pages/`
  - `package:app/screens/`
- `flutter analyze` in `apps/homeowner-app`

Current analyzer result:

- `No issues found!`

## Honest Caveat

This documentation refresh re-ran filesystem, import-search, router, analyzer,
and repeatable verification-script gates.

It did not re-run homeowner manual QA journeys during this documentation-only
session, so future feature work should still run normal journey QA when behavior
changes.

## Conclusion

The homeowner legacy migration is no longer in progress.

The deletion gates are green, but the strict architecture completion audit
remains open until the documented backend/presentation ownership blockers are
resolved or explicitly accepted.
