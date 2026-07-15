# Fabricator Bid Projects And Chat Workflow Audit

Date: 2026-07-14
Audit ID: FAB-AUDIT-2026-07-14-003
Feature Scope: `features/bid_projects`

## Status

Overall status: **Amber**

- Bid submission: Green
- Marketplace listing freshness: Amber
- Bid chat delivery: Amber

## Strengths

- Bid listing, project context, response mapping, and access policies are all modeled explicitly.
- Bid submission performs sign-in validation, quote validation, proposal validation, and existing-response checks.
- The repository is real backend integration, not UI-level Firestore code.

## Findings

### 1. Open bid listings are not truly live

`watchOpenBidListings()` resolves through a one-shot callable load wrapped as a stream, not a live backend watch.

### 2. Submitted bids refresh through polling

`watchMySubmittedBids()` loops indefinitely with a 4-second delay between callable reloads.

### 3. Bid chat refresh also uses polling

`watchBidChatMessages()` loops indefinitely with a 3-second delay between callable reloads.

### 4. Thread summaries are better than raw chat delivery

Latest-message thread summaries do use Firestore listeners once a submitted bid exists, so this slice is not uniformly weak. The main freshness issue is the repeated callable polling around submitted bids and message history.

## Workflow Read

The transaction layer for bidding is healthy. The communication layer around bids is still transitional.

## Recommended Next Actions

1. Preserve the current bid submission flow.
2. Replace polling-based submitted bid and bid chat refresh with stronger stream semantics where possible.
3. Add clearer unread/read tracking once message delivery is no longer poll-driven.

## Evidence

- `apps/fabricator-app/lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`
- `apps/fabricator-app/lib/features/bid_projects/domain/policies/bid_project_access_policy.dart`
- `apps/fabricator-app/lib/features/bid_projects/presentation/cubit/fabricator_submit_bid_cubit.dart`
- `apps/fabricator-app/lib/features/bid_projects/presentation/cubit/bid_chat_cubit.dart`
