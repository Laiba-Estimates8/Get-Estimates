# Fabricator Subscriptions Workflow Audit

Date: 2026-07-14
Audit ID: FAB-AUDIT-2026-07-14-010
Feature Scope: `features/subscription`

## Status

Overall status: **Amber**

## Strengths

- The Fabricator subscription flow is now backed by a real shared Firebase contract instead of placeholder UI.
- Plan selection, payment proof submission, payment-config reads, and current subscription status are already connected end to end.
- The feature has a useful resilience layer because it can rebuild visible subscription state from mirrored `users/{uid}` fields when the primary subscription document is delayed.

## Findings

### 1. The Fabricator-side slice is still repository-plus-page, not a full clean feature

The current Fabricator implementation is functional, but it has not yet been migrated into the repo's preferred feature architecture shape with explicit domain contracts, use cases, and a dedicated Cubit or Bloc. The page still owns selection state, bootstrapping, and some workflow decisions directly.

### 2. Subscription view delivery is live, but not truly offline-first

The screen listens to Firestore snapshots for `users/{uid}`, `fabricator_subscriptions/{uid}`, plan catalog, payment config, and payment requests, which is useful for freshness. But there is no dedicated local data source or restart-safe cache layer inside the feature itself, so the slice is still more live-stream-first than repository-managed offline-first.

### 3. Payment-proof submission is strong operationally, but still sensitive to shared-rule drift

The flow now logs storage upload, request write, and failure paths clearly, which is excellent for diagnosis. At the same time, this feature depends heavily on precise shared Firestore and Storage rule behavior, and recent debugging already showed that a small rule mismatch was enough to make screenshot upload appear successful while the overall payment request still failed.

### 4. Office Suite management is useful, but it is still widget-driven

The Office Suite side can review proofs, edit payment instructions, edit plans, run backfill, and change subscription states, which gives operations real control. However, that screen currently performs direct Firestore and Functions work inside the UI layer, so the operational slice is usable but not yet aligned with the same clean architecture standard expected across app features.

## Workflow Read

This workflow is already meaningful and close to production value: Fabricators can understand their state, select a plan, upload proof, and wait for office review, while Office Suite can operate the queue and activate paid access. The main remaining work is architecture hardening, stronger offline behavior, and continued rule reliability across the shared backend.

## Recommended Next Actions

1. Migrate the Fabricator subscription feature into an explicit Cubit or Bloc plus use cases and repository contract structure.
2. Add a local persistence layer for last-known subscription summary, selected plan context, and latest payment proof state so the flow behaves more predictably across app restarts and weak networks.
3. Move Office Suite subscription operations out of the widget and behind a dedicated module data/domain flow.
4. Keep treating shared Firestore rules, Storage rules, and subscription mirror fields as first-class test targets whenever this feature changes.

## Evidence

- `apps/fabricator-app/lib/features/subscription/data/repositories/fabricator_subscription_repository.dart`
- `apps/fabricator-app/lib/features/subscription/presentation/pages/fabricator_subscription_plans_page.dart`
- `apps/fabricator-app/lib/features/subscription/presentation/pages/fabricator_subscription_payment_page.dart`
- `apps/office_suite/lib/modules/subscriptions/screens/fabricator_subscriptions_screen.dart`
- `firestore.rules`
- `storage.rules`
- `backend/firebase/migrations/2026-07-14-001-fabricator-subscription-model-and-management.md`
