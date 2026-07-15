# Estimates And Drafts Audit

Date: 2026-07-14
Audit Number: 2026-07-14-02-03
Feature Group: Estimate calculators, drafts, saved estimates, and saved projects
Scope: `apps/homeowner-app/lib/features/estimates`

## Summary

The estimates feature group is one of the app's core value surfaces. It includes multi-step calculators, preview flows, PDFs, saved estimate history, draft recovery, marketplace entry points, and shared pricing dependencies. It is also one of the best candidates for full offline-first behavior because users expect their in-progress work to survive connectivity gaps and app restarts.

## Key Files Reviewed

- `features/estimates/shared/data/repositories/saved_estimates_repository_impl.dart`
- `features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart`
- `features/estimates/shared/data/local_models/homeowner_saved_estimate_local_model.dart`
- `features/estimates/shared/data/local_models/homeowner_estimate_draft_local_model.dart`
- `features/estimates/shared/data/sync/saved_estimate_sync_handler.dart`
- `features/estimates/shared/data/services/saved_estimate_cloud_service.dart`
- `features/estimates/shared/data/services/material_pricing_service.dart`
- `features/estimates/shared/data/services/homeowner_estimate_pdf_builder.dart`
- Calculator pages under `windows`, `main_gate`, `safety_grills`, `ceilings`, `wardrobe_panels`, and `aluminum_panels`

## Strengths

- Drift-backed saved estimate and draft models already exist.
- The feature has shared services for pricing, preview, PDF generation, and saved estimate persistence.
- Multiple calculators live under one feature boundary rather than being scattered around the app.

## Risks

- Some calculator pages are likely still carrying too much workflow logic directly in presentation.
- Flow-specific payloads can diverge unless the local saved-estimate model remains canonical and wraps raw per-flow payload JSON.
- Remote refresh can still cause visible estimate-history instability if UI reads from remote state instead of local streams.
- Guest drafts and signed-in drafts can leak or disappear if owner-scope migration is not explicit.

## Recommendations

- Complete local-first reads for saved estimates and draft recovery.
- Treat every calculator as draftable and restart-safe.
- Move validation and price-calculation orchestration further into use cases or domain services where practical.
- Add search, sort, delete, reopen, and sync verification for saved estimates under poor connectivity.

## Verification Checklist

- Start a calculator as guest, leave, relaunch, and recover the draft.
- Save an estimate offline and verify it appears immediately from local state.
- Reconnect and confirm sync writes remote state without duplicating records.
- Delete a saved estimate offline and verify remote reconciliation later.
- Log out and log in as another user to verify there is no estimate leakage across scopes.
