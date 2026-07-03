# 2026-07-03-003 - Fabricator Verification Prompt And Response Read Fix

## Problem

Two issues remained in the shared fabricator flow:

- signed-in fabricators who had not completed verification were being pushed directly into the verification route instead of being allowed to remain in the shell and choose when to continue
- direct existence reads against `bid_projects/{projectId}/responses/{uid}` could fail with `PERMISSION_DENIED` when the response document did not exist yet, even though the app only needed a safe existence check before falling back to a query

## Contract Before

- `verification required` behaved like an immediate route target in the app flow
- response reads depended on `resource.data.vendorId`, which did not safely cover direct existence checks on the caller's own response-doc id path

## Contract After

- `verification required` is now a signed-in but limited shell state in the fabricator app, with verification prompted through app UX rather than forced as the immediate next screen
- shared Firestore rules now allow signed-in fabricators to perform direct reads on `bid_projects/{projectId}/responses/{request.auth.uid}` when the project taxonomy is valid for that fabricator

## Affected Collections And Artifacts

- `bid_projects/{projectId}/responses/{responseId}`
- root `firestore.rules`
- mirrored app-level `firestore.rules` files for fabricator, homeowner, and Office Suite

## App Consumers

- `apps/fabricator-app`
- mirrored shared-rule consumers:
  - `apps/homeowner-app`
  - `apps/office_suite`

## Index Impact

- none

## Rule Impact

- adds compatibility for direct existence reads on the signed-in fabricator's own response-doc id path

## Rollout Order

1. Update root `firestore.rules`
2. Sync mirrored app-level `firestore.rules`
3. Update fabricator app flow to use shell verification prompt behavior
4. Deploy shared Firestore rules from the repo root

## Verification

- `flutter analyze` in `apps/fabricator-app`
- `flutter test` in `apps/fabricator-app`
- validate live response existence checks after root rules deployment

## Rollback Or Forward-Fix

- forward-fix preferred: keep the signed-in verification prompt UX and tighten the response read rule later only if the app stops relying on the direct `responses/{uid}` existence check
