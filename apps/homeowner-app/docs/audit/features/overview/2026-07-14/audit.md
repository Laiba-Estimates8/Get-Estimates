# Homeowner Audit Overview

Date: 2026-07-14
Audit Number: 2026-07-14-02-00
Scope: `apps/homeowner-app`
Audit Type: Standalone overview for the Homeowner big-feature audit pack
Primary Lens: Architecture maturity, offline-first readiness, local data protection, and cross-feature workflow risk

## Executive Summary

The Homeowner app is the broadest customer-facing app in the repo. It combines guest browsing, OTP authentication, estimate creation, estimate persistence, bid posting, project review, chat, inspiration browsing, checkout, asset ownership, notifications, profile management, and assisted workflows such as AI chat and space design. The app already has meaningful clean-architecture progress, and it now has a real offline-first foundation instead of only lightweight local state.

The biggest positive shift is the presence of encrypted Drift, encrypted Hive bootstrap storage, owner-scoped local records, and a shared sync queue under `core/persistence` and `core/sync`. That puts the Homeowner app in a much stronger position than a purely remote-first mobile client. The remaining work is workflow completion and consistency: every important journey should read locally first, write locally first, queue sync transactionally, and keep UI stable during remote refresh.

## Architecture Snapshot

### Strengths

- Major product areas are organized under `lib/features/`.
- Many workflows now use Cubits, repository contracts, and use cases instead of page-only logic.
- Local persistence is no longer limited to `SharedPreferences`; Drift and Hive are present and wired.
- High-value homeowner business data has owner-scoped tables in Drift.
- A sync queue, sync manager, retry/backoff policy, and handler registry already exist.
- Local data encryption is present for both Drift and Hive bootstrap storage.

### Gaps

- Not every feature has fully completed the local-first repository migration.
- Some large pages still mix UI, navigation decisions, refresh behavior, and business rules.
- Some legacy stores still act like hidden state owners beside repositories.
- Workflow-level testing is thinner than the complexity of the app now requires.
- Public versus private profile data boundaries need to remain explicit and tested.

## Current Big-Feature Groups

- Auth, guest mode, onboarding, shell, and navigation
- Profile and public fabricator profile viewing
- Estimates, drafts, saved estimates, and saved projects
- Bid projects, bid review, vendor chat entry points, and My Projects
- Inspiration gallery, product details, and saved designs
- Checkout, payment proof, purchased assets, and architecture entitlements
- Messaging, support chat, and notifications
- AI chat, space designer, and help

## Cross-Feature Risks

- Offline-first behavior is uneven across features even though the foundation exists.
- Cross-user leakage risk remains highest in bid projects, chat threads, saved estimates, and public profile reads if query scope or Firestore rules drift.
- Jitter and visible reloads can still happen in UI-heavy surfaces like the gallery, home dashboard, and detail pages if remote refresh resets local state.
- Logout, guest mode, and user-scope transitions must be treated as architecture concerns, not only navigation concerns.
- Purchased asset entitlement and public profile visibility must keep server truth authoritative while still supporting fast local UX.

## Rollout Priority

1. Lock backend/public-private data contracts and verify with rules tests.
2. Complete estimates and drafts local-first behavior.
3. Complete gallery and saved-design local-first behavior.
4. Harden checkout and purchased-asset entitlement.
5. Harden bid visibility, vendor chat, and project lifecycle.
6. Add workflow-level QA and regression checks around guest/user transitions and cross-user isolation.

## Verification Direction

- Test as guest, signed-in homeowner, and second unrelated homeowner.
- Test cold start offline with previously cached data.
- Test logout/login user isolation for all owner-scoped local records.
- Test public fabricator profile visibility without private user-document leakage.
- Test that refreshes update content without wiping visible UI state.
