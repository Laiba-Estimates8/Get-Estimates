# Homeowner App Clean Architecture Migration Plan

Last updated: 2026-07-07

This document is the source-of-truth migration plan for `apps/homeowner-app`
against
[ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md).

## Current Status

The homeowner clean-architecture migration gates are now complete.

Verified on 2026-07-07:

- `flutter analyze` in `apps/homeowner-app` returned `No issues found!`
- `powershell -ExecutionPolicy Bypass -File apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict -SkipAnalyze` passed
- legacy folder deletion gates passed
- router legacy import gate passed
- `core/** -> features/**` gate passed
- `shared/** -> features/**` gate passed
- feature domain/application boundary gate passed
- feature data-to-presentation boundary gate passed
- feature presentation-to-Firebase/core-infrastructure gate passed

## Completed Migration Scope

The following migration goals are complete:

- feature-first ownership under `lib/features/`
- reusable app-level ownership under `lib/shared/`
- router and startup ownership under `lib/app/`
- deletion of legacy `lib/presentation/`
- deletion of legacy `lib/data/`
- deletion of legacy `lib/screens/`
- deletion of business-owned `lib/core/auth/`
- deletion of business-owned `lib/core/home_owner/`
- strict boundary verification through a repeatable PowerShell script
- full app analyzer cleanliness

## Verified Legacy Deletion Gates

Filesystem state:

- `apps/homeowner-app/lib/presentation/`: deleted
- `apps/homeowner-app/lib/data/`: deleted
- `apps/homeowner-app/lib/screens/`: deleted
- `apps/homeowner-app/lib/core/auth/`: deleted
- `apps/homeowner-app/lib/core/home_owner/`: deleted

Legacy import state:

- `package:app/presentation/`: zero
- `package:app/data/`: zero
- `package:app/screens/`: zero
- `package:app/core/home_owner/`: zero
- `package:app/core/auth/`: zero

## Final Verification Command

Run from the repo root:

```powershell
powershell -ExecutionPolicy Bypass -File apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict
```

This should finish cleanly and run `flutter analyze`.

## Post-Migration Plan

The migration is complete, but architecture hardening should continue in small,
safe passes:

1. Reduce presentation-owned concrete repository/data construction through
   feature accessors, Cubit factories, or app-level composition.
2. Audit and reduce low-risk `features/**/presentation/** ->
   features/**/data/**` imports.
3. Improve offline-first and resume behavior for OTP, saved estimates, bids,
   projects, chat, and notifications.
4. Add focused tests for migrated Cubits, use cases, repositories, mappers, and
   notification/deep-link flows.
5. Keep `verify-homeowner-architecture.ps1 -Strict` and `flutter analyze` green
   after every hardening pass.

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

## Conclusion

The homeowner app is complete for the defined clean-architecture migration
gates. Future work should be tracked as post-migration hardening rather than as
legacy migration completion work.
