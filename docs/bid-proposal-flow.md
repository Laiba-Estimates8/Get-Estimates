# Bid Projects And Proposals Flow

Current completion and remaining hardening work is tracked in
[`bid-proposal-flow-status-2026-07-07.md`](./bid-proposal-flow-status-2026-07-07.md).

## Scope

This document describes the supported bid and proposal journey between:

- `apps/homeowner-app`
- `apps/fabricator-app`

The root homeowner app is not part of this flow.

## Supported Business Model

- Homeowners post marketplace listings into `bid_projects`.
- Fabricators do not create `bid_projects`.
- Fabricators can submit one proposal per project at `bid_projects/{projectId}/responses/{vendorUid}`.
- Homeowners review proposals, accept one proposal, reject individual proposals, and chat with fabricators inside the same bid thread.

## End-To-End Flow

### 1. Homeowner Posts A Listing

- The homeowner app creates a document in `bid_projects/{projectId}`.
- The parent project stores homeowner ownership, project scope, estimate payload, budget, timestamps, and listing status.
- Supported listing visibility depends on:
  - project is still open
  - project is not expired
  - project has no accepted response yet

### 2. Fabricator Feed Visibility

- The fabricator app reads open homeowner listings through the `features/bid_projects` repository.
- The repository filters out projects when:
  - the listing is closed or expired
  - the signed-in fabricator is the project owner
  - the fabricator trade does not match the listing taxonomy
  - the fabricator already submitted a response
- The open feed is fully Firestore-backed. Demo rows and local-memory bid placeholders are not part of the supported flow.

### 3. Fabricator Proposal Submission

- Fabricator proposals are written to:
  - `bid_projects/{projectId}/responses/{vendorUid}`
- New proposal writes include:
  - `vendorId`
  - `vendorName`
  - `companyName`
  - `quotationAmount`
  - `customerBudget`
  - `differenceValue`
  - `differencePercent`
  - `proposalText`
  - `status`
  - `homeownerDecision`
  - `createdAt`
  - `updatedAt`
  - `source`
- If a fabricator already has a response for that project, the app loads the existing response and routes to a read-only submitted-bid view instead of allowing a duplicate submit.
- Historical legacy response docs with random IDs remain readable, but new writes always use the vendor UID as the document ID.

### 4. Homeowner Proposal Review

- The homeowner proposals page reads the parent project and normalized responses through the `features/bid_projects` slice.
- Proposal cards are rendered from typed response models instead of parsing Firestore directly in the widget.
- Open and closed behavior is driven by:
  - project `status`
  - `expiresAt`
  - `acceptedResponseId`

### 5. Homeowner Accept Flow

- Accepting a proposal runs through the homeowner repository and use case layer.
- The app updates the parent project and accepted response in one transaction.
- The parent project records:
  - `status = "Closed"`
  - `acceptedResponseId`
  - accepted vendor metadata
  - accepted quotation and proposal snapshot
  - timestamps
- The accepted response records homeowner decision metadata and accepted status.

### 6. Homeowner Reject Flow

- Rejecting a proposal updates only the targeted response document.
- The homeowner decision fields are written into the response document.
- Reject and accept actions are refused once the project is already closed.

### 7. Shared Bid Chat

- Each bid thread uses:
  - summary doc: `bid_projects/{projectId}/vendor_chats/{vendorUid}`
  - messages: `bid_projects/{projectId}/vendor_chats/{vendorUid}/messages/{messageId}`
- The summary document is upserted:
  - when a bid is submitted
  - whenever either side sends a chat message
- Summary fields include:
  - `bidProjectId`
  - `homeownerId`
  - `homeownerName`
  - `vendorId`
  - `projectTitle`
  - `lastMessage`
  - `lastMessageType`
  - `lastMessageAt`
  - `lastSenderId`
  - `updatedAt`
- Both apps now send bid chat messages through their bid-project repositories so message sends and summary updates stay in sync.

## Firestore Collections

### Parent Project

- `bid_projects/{projectId}`

Core ownership and listing metadata lives here.

### Proposal Responses

- `bid_projects/{projectId}/responses/{vendorUid}`

Canonical path for all new fabricator proposal writes.

### Chat Summary

- `bid_projects/{projectId}/vendor_chats/{vendorUid}`

Stores the latest thread summary used by the fabricator messages list and bid chat entry points.

### Chat Messages

- `bid_projects/{projectId}/vendor_chats/{vendorUid}/messages/{messageId}`

Stores bid chat message history.

## App Architecture Notes

- Both apps now have a mirrored `lib/features/bid_projects/` slice.
- The supported flow moves Firebase access out of the main bid widgets and into repositories, use cases, and Cubit-driven presentation state.
- The fabricator app still contains other legacy surfaces, but the supported bid and proposal flow now routes through the new feature slice.

## Security Model

- Only homeowners can create `bid_projects`.
- Fabricators can create proposal responses only on their own UID document under `responses/{request.auth.uid}`.
- Homeowners can update proposal decision fields needed for accept and reject flows.
- Bid chat summaries and messages are readable and writable only by:
  - the homeowner who owns the bid project
  - the participating vendor
  - elevated admin or support staff
