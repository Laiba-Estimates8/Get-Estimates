# Bid Proposal Flow Status And Completion Plan

Date: 2026-07-07

## Purpose

This document records the current state of the cross-app bid proposal flow between:

- `apps/homeowner-app`
- `apps/fabricator-app`
- root shared Firebase contracts

It is the handoff document for finishing the homeowner-to-fabricator proposal journey without mixing unrelated homeowner clean-architecture migration work into the bid flow.

## Architecture Rules To Follow

Every follow-up change must follow:

- `AGENTS.md`
- `agent-rules-skills/MASTER_RULES.md`
- `agent-rules-skills/getestimates-master-rules/references/change-log-rules.md`
- `agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md`
- `agent-rules-skills/architecture/ARCHITECTURE.md`

Required boundaries:

- Flutter UI stays in `features/<feature>/presentation`.
- UI state and commands stay behind Bloc or Cubit where a presentation flow is touched.
- Business actions stay in use cases or feature-owned repositories.
- Firebase reads/writes stay in feature data repositories or data sources.
- Shared Firestore rules and backend schema docs stay at the repo root.
- Do not duplicate shared Firebase authority files inside app folders.

## Current Flow Summary

```text
Homeowner app
  creates bid_projects/{projectId}
  reviews responses
  accepts or rejects one vendor response
  chats with fabricator in bid thread

Fabricator app
  watches open bid_projects
  filters by status, expiration, ownership, taxonomy, and existing response
  submits one response at responses/{vendorUid}
  chats with homeowner in bid thread

Root Firebase
  owns bid_projects rules
  owns responses rules
  owns vendor_chats rules
  owns notifications rules
```

## What Is Done

### Homeowner Listing Creation

- Homeowner-created bid listings use the shared `bid_projects/{projectId}` collection.
- Listing ownership is stored on the parent project document.
- Listing status is read from parent project fields such as `status`, `expiresAt`, and `acceptedResponseId`.

Status: Done.

### Fabricator Open Bid Feed

- Fabricator open listings are loaded through `apps/fabricator-app/lib/features/bid_projects/**`.
- The feed filters out:
  - fabricator-owned listings
  - closed listings
  - expired listings
  - taxonomy mismatches
  - projects already answered by the signed-in fabricator
- Demo/local placeholder bid rows are not part of the supported path.

Status: Done, with one hardening item listed below.

### Fabricator Proposal Submission

- New fabricator proposals are written to:
  - `bid_projects/{projectId}/responses/{vendorUid}`
- The response document includes vendor identity, company name, quotation amount, customer budget, difference values, proposal text, status, homeowner decision fields, and timestamps.
- The fabricator app checks for an existing response before allowing a new proposal.
- Legacy random-ID response docs remain readable, but new writes use the vendor UID as the response document ID.

Status: Mostly done.

Remaining:

- Re-check project openness immediately before submit so stale screens cannot submit to a project that was accepted or closed after the feed loaded.

### Homeowner Proposal Review

- Homeowner bid detail reads the parent project plus normalized response documents through `apps/homeowner-app/lib/features/bid_projects/**`.
- Proposal cards are rendered from typed feature models instead of direct widget-owned Firestore parsing.

Status: Done.

### Homeowner Accept Flow

- Accepting a proposal runs through the homeowner bid-project repository/use-case path.
- The app writes the parent project and accepted response in one transaction.
- The parent project records:
  - `status = "Closed"`
  - `acceptedResponseId`
  - accepted vendor metadata
  - accepted quotation and proposal snapshot
  - timestamps
- The accepted response records homeowner decision metadata and accepted status.

Status: Done.

### Homeowner Reject Flow

- Rejecting a proposal updates only the selected response document.
- Reject and accept actions are refused after a project is already closed or accepted.

Status: Done.

### Shared Bid Chat

- Bid chat summary path:
  - `bid_projects/{projectId}/vendor_chats/{vendorUid}`
- Bid chat messages path:
  - `bid_projects/{projectId}/vendor_chats/{vendorUid}/messages/{messageId}`
- Both apps use the same bid chat thread model.
- Chat summary is upserted when a bid is submitted and when either side sends a message.

Status: Done.

### Homeowner Notification Parsing

- The homeowner notification layer already understands the `bid_received` notification type/action.
- Homeowner notification navigation can route bid notifications into the relevant bid/project context.

Status: App-side receiving support is done.

## Current Gaps

### Gap 1 - Bid Received Notification Cannot Be Created Cross-App

Current state:

- Homeowner notification parsing supports `bid_received`.
- Root Firestore rules currently only allow a user to create notifications targeted to themselves, or allow admin/support creation.
- A fabricator submitting a proposal cannot create a notification targeted to the homeowner under the current rules.

Impact:

- Homeowner may not receive an in-app notification when a fabricator submits a proposal.
- The proposal still exists and is visible in bid detail, but the alert path is incomplete.

Required fix:

- In `apps/fabricator-app/lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`, write a `bid_received` notification after successful proposal submission.
- In root `firestore.rules`, minimally allow a fabricator to create only the specific bid-received notification shape for the homeowner who owns the referenced `bid_projects/{projectId}` document.
- Update root Firebase backend docs and schema changelog because this changes a shared cross-app backend contract.

Status: Not done.

### Gap 2 - Homeowner Project List Bid Count Can Be Stale

Current state:

- Homeowner project cards use a parent `bidCount` field.
- Fabricator proposal creation writes the canonical response under `responses/{vendorUid}`.
- Fabricator proposal creation does not reliably update parent `bidCount` under current shared rules.

Impact:

- Homeowner project list cards can show an incorrect bid count even though the bid detail page reads the real `responses` subcollection.

Required fix:

- Prefer deriving bid count from the `responses` subcollection in the homeowner projects repository.
- Avoid giving fabricator clients broad parent-project update permission just to maintain a counter.

Status: Not done.

### Gap 3 - Closed Project Submission Needs A Last-Moment Guard

Current state:

- Fabricator feed filters closed or accepted projects.
- A stale already-open screen may still attempt submit after another fabricator was accepted.

Impact:

- Without a last-moment data-layer guard, a stale route can try to submit a response to a no-longer-open listing.

Required fix:

- Before writing a proposal, reload the parent project and refuse submission if it has an accepted response, closed/cancelled status, or expired timestamp.
- Optionally harden root response-create rules with the same open-project constraint if the rules syntax can be verified safely.

Status: Not done.

## Recommended Completion Order

### Step 1 - Fabricator Submit Guard

Scope:

- `apps/fabricator-app/lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`

Work:

- Reload `bid_projects/{projectId}` immediately before creating `responses/{vendorUid}`.
- Reuse the existing open-listing logic where possible.
- Throw a user-safe error when the listing is no longer accepting proposals.
- Keep UI behavior unchanged except for the clearer refusal.

Verification:

- `flutter analyze` in `apps/fabricator-app`
- Manual path review for stale-open project submit

### Step 2 - Bid Received Notification Write

Scope:

- `apps/fabricator-app/lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`
- `firestore.rules`
- `backend/firebase/**` docs, if the rules contract changes

Work:

- After proposal creation succeeds, create a notification document with:
  - `type` or `action`: `bid_received`
  - `targetUserId`: homeowner UID
  - `userId`: homeowner UID, if existing homeowner notification reads depend on it
  - `bidProjectId`: project ID
  - `vendorId`: fabricator UID
  - `title`: proposal received copy
  - `message`: vendor/company and quote summary
  - `isRead`: false
  - `createdAt`: server timestamp
- Add the smallest Firestore rule exception that lets the authenticated fabricator create only that homeowner-targeted bid notification for a project they are allowed to respond to.

Verification:

- Rule review for notification create shape
- `flutter analyze` in `apps/fabricator-app`
- `flutter analyze` in `apps/homeowner-app`
- Homeowner notification list still parses `bid_received`

### Step 3 - Homeowner Bid Count Source

Scope:

- `apps/homeowner-app/lib/features/projects/data/repositories/firestore_homeowner_projects_repository.dart`

Work:

- Derive displayed bid count from `bid_projects/{projectId}/responses`.
- Keep parent `bidCount` only as a fallback or legacy compatibility field.
- Treat `acceptedResponseId` as the canonical accepted-response field.
- Keep `winningBidId` only as a legacy compatibility fallback if still present in older documents.

Verification:

- `flutter analyze` in `apps/homeowner-app`
- Project list card shows response count that matches bid detail page

### Step 4 - Backend Contract Docs

Scope:

- `docs/bid-proposal-flow.md`
- `backend/firebase/firestore_schema.md`
- `backend/firebase/schema_changelog.md`
- this status document, if the status changes

Work:

- Document that bid-received notifications are part of the proposal submission contract.
- Document the allowed notification create shape.
- Document that response count is canonical in the `responses` subcollection.

Verification:

- Docs match implemented rules and repository writes.

### Step 5 - Final Cross-App Verification

Run:

```powershell
flutter analyze
```

from:

- `apps/homeowner-app`
- `apps/fabricator-app`

Also run targeted searches:

```powershell
rg -n "bid_received|acceptedResponseId|vendor_chats|responses" apps/homeowner-app/lib apps/fabricator-app/lib firestore.rules docs backend/firebase
```

Final status can be marked complete only when:

- fabricator proposal submission writes a response
- homeowner bid detail shows the response
- homeowner receives/parses a `bid_received` notification
- homeowner and fabricator can chat in the same bid thread
- homeowner accept closes the project and marks the accepted response
- fabricator submitted-bids view reflects accepted/rejected/pending state
- homeowner project list bid count matches response count

## Files Most Likely To Change

Homeowner:

- `apps/homeowner-app/lib/features/projects/data/repositories/firestore_homeowner_projects_repository.dart`
- `apps/homeowner-app/lib/features/notifications/domain/entities/homeowner_notification_payload.dart`
- `apps/homeowner-app/lib/features/notifications/data/repositories/homeowner_notifications_repository.dart`

Fabricator:

- `apps/fabricator-app/lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`
- `apps/fabricator-app/lib/features/notifications/**` only if a typed notification writer is introduced

Shared/root:

- `firestore.rules`
- `docs/bid-proposal-flow.md`
- `backend/firebase/firestore_schema.md`
- `backend/firebase/schema_changelog.md`
- `changelogs/2026-07-07.md`
- `changelogs/homeowner/2026-07-07.md`
- `changelogs/fabricator/2026-07-07.md`

## Agent Prompt For The Next Implementation Chat

```md
Complete the cross-app bid proposal flow between `apps/homeowner-app` and `apps/fabricator-app`.

Read first:
- `AGENTS.md`
- `agent-rules-skills/MASTER_RULES.md`
- `agent-rules-skills/getestimates-master-rules/references/change-log-rules.md`
- `agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md`
- `agent-rules-skills/architecture/ARCHITECTURE.md`
- `docs/bid-proposal-flow.md`
- `docs/bid-proposal-flow-status-2026-07-07.md`

Scope:
- `apps/fabricator-app/lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`
- `apps/homeowner-app/lib/features/projects/data/repositories/firestore_homeowner_projects_repository.dart`
- root `firestore.rules` only for the minimal bid-received notification create contract
- root backend Firebase docs only if Firestore rules/schema semantics change
- homeowner, fabricator, and repo-wide changelogs

Do not edit:
- unrelated homeowner clean-architecture migration docs
- unrelated auth, estimates, checkout, inspiration, or shell features
- app-local duplicate Firebase rules or indexes

Required outcomes:
- fabricator proposal submit reloads the parent project and refuses closed, accepted, cancelled, or expired projects
- fabricator proposal submit creates a homeowner `bid_received` notification after a successful response write
- root Firestore rules allow only the specific fabricator-to-homeowner bid notification shape
- homeowner project list derives bid count from the `responses` subcollection or safely falls back to the legacy parent field
- existing proposal review, accept/reject, and bid chat behavior remains stable
- update root backend docs and changelogs

Success gates:
- `flutter analyze` passes in `apps/fabricator-app`
- `flutter analyze` passes in `apps/homeowner-app`
- targeted search confirms `bid_received`, `responses/{vendorUid}`, `vendor_chats/{vendorUid}`, and `acceptedResponseId` are consistently documented and implemented
```

## Current Completion Estimate

Overall flow completion: 85%.

Green:

- Listing creation
- Fabricator open feed
- Proposal response write path
- Homeowner proposal review
- Homeowner accept/reject
- Shared bid chat
- Homeowner notification parsing

Open:

- Cross-app bid-received notification write and rule allowance
- Homeowner project list response-count accuracy
- Last-moment fabricator submit guard for stale closed projects
- Backend docs/changelog update after implementation
