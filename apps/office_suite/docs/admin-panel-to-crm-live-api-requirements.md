# Admin Panel -> CRM Live API Requirements

This document defines the API contract requirements for connecting CRM with Admin Panel data.

## Scope

CRM needs live/integration data for:

1. Vetting requests submitted in app
2. Live bids (proposal acceptance + project generation)
3. Vendor onboarding, KYC, vendor profile
4. Customer support messaging

Login and attendance are managed inside CRM and are out of scope.

## Ownership Model

- Admin Panel/App backend is source of truth and API owner.
- CRM consumes Admin Panel APIs.
- One owner per data domain (avoid duplicate APIs in CRM for same domain).

## Base Standards

- Base URL: `https://<admin-domain>/api/v1`
- Content type: `application/json`
- Time format: ISO-8601 UTC (example: `2026-02-21T08:30:00Z`)
- ID format: string UUID or stable unique string
- Pagination: `page`, `limit`, `total`, `hasNext`
- Sorting: `sortBy`, `sortOrder` (`asc|desc`)
- Search: `search` (server-side contains/keyword)

## Authentication and Authorization

Use service-to-service auth:

- `Authorization: Bearer <JWT>`
- Optional tenant header for workspace isolation: `X-Workspace-Id: <workspaceId>`

JWT claims required:

- `iss`, `aud`, `exp`
- `workspaceId`
- `scopes` (for module-level access)

Recommended scopes:

- `vetting.read`, `vetting.write`
- `bids.read`, `bids.write`
- `vendors.read`, `vendors.write`
- `support.read`, `support.write`

## Standard Response Envelope

```json
{
  "success": true,
  "message": "OK",
  "data": {},
  "meta": {
    "page": 1,
    "limit": 20,
    "total": 120,
    "hasNext": true,
    "requestId": "req_123"
  }
}
```

## Error Contract

```json
{
  "success": false,
  "message": "Validation failed",
  "errorCode": "VALIDATION_ERROR",
  "details": {
    "field": "status",
    "issue": "Unsupported value"
  },
  "meta": {
    "requestId": "req_123"
  }
}
```

Core error codes:

- `UNAUTHORIZED` (401)
- `FORBIDDEN` (403)
- `NOT_FOUND` (404)
- `VALIDATION_ERROR` (422)
- `CONFLICT` (409)
- `RATE_LIMITED` (429)
- `INTERNAL_ERROR` (500)

---

## 1) Vetting Requests APIs

### GET `/vetting/requests`

Purpose: list all submitted vetting requests for CRM.

Query params:

- `status` (`submitted|assigned|in_progress|completed|cancelled`)
- `fromDate`, `toDate`
- `search` (name/phone/requestNo)
- `page`, `limit`, `sortBy`, `sortOrder`

Each item fields:

- `requestId`
- `requestNo`
- `submittedAt`
- `status`
- `customer`: `{ name, phone, address }`
- `categories`: `[{ categoryCode, categoryName, quantity, unitCharge, lineTotal }]`
- `pricing`: `{ subtotal, discount, finalAmount, currency }`
- `assignedTo`: `{ userId, role, name }` (nullable)
- `createdBy`: `{ userId, name }`

### GET `/vetting/requests/:requestId`

Purpose: full vetting request detail.

Additional detail fields:

- `notes`
- `attachments`: `[{ fileName, fileUrl, mimeType }]`
- `receipt`: `{ receiptId, receiptNo, sentToEmail, sentAt }` (nullable)
- `financeTransaction`: `{ transactionId, type, paymentStatus }` (nullable)

### GET `/vetting/requests/:requestId/timeline`

Purpose: audit/status history.

Fields:

- `events`: `[{ status, changedAt, changedBy, note }]`

---

## 2) Live Bids APIs

### GET `/bids/live`

Purpose: live list of currently active bids.

Query params:

- `status` (`open|proposal_selected|closed|project_generated`)
- `fromDate`, `toDate`, `page`, `limit`

Each item fields:

- `bidId`
- `bidNo`
- `createdAt`
- `status`
- `homeowner`: `{ homeownerId, name, phone }`
- `estimatedAmount`
- `currency`
- `proposalCount`
- `acceptedProposalId` (nullable)
- `projectId` (nullable)

### GET `/bids/:bidId`

Purpose: full bid detail.

Fields:

- `bidId`, `status`, `scope`, `location`
- `homeowner`
- `estimatedAmount`, `currency`
- `proposals`: `[{ proposalId, vendorId, vendorName, quotationAmount, proposalText, createdAt, status }]`
- `acceptedProposalId`
- `projectId`

### POST `/bids/:bidId/proposals/:proposalId/accept`

Purpose: accept selected proposal.

Request body:

- `acceptedByUserId`
- `acceptedByRole`
- `note` (optional)

Response data:

- `bidId`
- `acceptedProposalId`
- `status` (`proposal_selected`)
- `acceptedAt`

### POST `/bids/:bidId/generate-project`

Purpose: generate project from accepted proposal.

Request body:

- `triggeredByUserId`
- `triggeredByRole`

Response data:

- `bidId`
- `projectId`
- `status` (`project_generated`)
- `generatedAt`

### GET `/projects/:projectId`

Purpose: project details after generation.

Fields:

- `projectId`
- `projectNo`
- `title`
- `homeowner`
- `vendor`
- `amount`
- `status`
- `createdAt`

---

## 3) Vendor Onboarding/KYC/Profile APIs

### GET `/vendors`

Purpose: vendor listing for CRM.

Query params:

- `onboardingStatus` (`new|in_review|approved|rejected`)
- `kycStatus` (`pending|verified|rejected`)
- `category`, `city`, `search`, `page`, `limit`

Each item fields:

- `vendorId`
- `vendorCode`
- `name`
- `phone`
- `email`
- `serviceCategories`: `string[]`
- `city`
- `onboardingStatus`
- `kycStatus`
- `rating` (optional)
- `createdAt`

### GET `/vendors/:vendorId`

Purpose: full vendor profile.

Fields:

- `vendorId`
- `business`: `{ legalName, ownerName, registrationNumber, taxNumber }`
- `contact`: `{ phone, email, address }`
- `serviceAreas`: `string[]`
- `serviceCategories`: `string[]`
- `bank`: `{ accountTitle, accountNumberMasked, bankName, branch }`
- `onboardingStatus`
- `kycStatus`
- `lastUpdatedAt`

### GET `/vendors/:vendorId/kyc`

Purpose: KYC docs and verification details.

Fields:

- `vendorId`
- `kycStatus`
- `verifiedBy` (nullable)
- `verifiedAt` (nullable)
- `rejectionReason` (nullable)
- `documents`: `[{ docType, fileUrl, uploadedAt, status, remark }]`

### GET `/vendors/:vendorId/onboarding`

Purpose: onboarding checklist state.

Fields:

- `vendorId`
- `steps`: `[{ stepCode, stepName, completed, completedAt }]`
- `overallStatus`

---

## 4) Customer Support Messaging APIs

### GET `/support/conversations`

Purpose: list CRM-visible conversations.

Query params:

- `status` (`open|in_progress|resolved|closed`)
- `priority` (`low|medium|high|critical`)
- `assignedTo`
- `updatedAfter`
- `page`, `limit`

Each item fields:

- `conversationId`
- `ticketNo`
- `subject`
- `customer`: `{ customerId, name, phone, email }`
- `status`
- `priority`
- `assignedTo`: `{ userId, name, role }` (nullable)
- `lastMessagePreview`
- `lastMessageAt`
- `unreadCount`

### GET `/support/conversations/:conversationId/messages`

Purpose: fetch message thread.

Fields:

- `conversationId`
- `messages`: `[{ messageId, senderType, senderId, senderName, text, attachments, createdAt, readAt }]`

`senderType`: `customer|agent|system`

### POST `/support/conversations/:conversationId/messages`

Purpose: send CRM reply.

Request body:

- `senderType` (must be `agent`)
- `senderId`
- `senderName`
- `text`
- `attachments` (optional array of `{ fileName, fileUrl, mimeType }`)

Response fields:

- `messageId`
- `createdAt`
- `conversationId`

### PATCH `/support/conversations/:conversationId`

Purpose: update status/assignment/priority.

Request body (partial):

- `status`
- `priority`
- `assignedToUserId`
- `note`

### GET `/support/unread-count`

Purpose: lightweight counter for CRM badge widgets.

Response fields:

- `totalUnread`
- `openConversations`

---

## Integration Support APIs (Must-Have)

These APIs are required to keep CRM integration stable in production.

### Service Health and Release Info

#### GET `/health`

Purpose: service liveness/availability for CRM monitoring.

Response fields:

- `status` (`ok|degraded|down`)
- `timestamp`
- `dependencies` (optional object for DB/queue status)

#### GET `/version`

Purpose: API/runtime version visibility for compatibility checks.

Response fields:

- `apiVersion`
- `releaseTag`
- `buildAt`

### Master/Lookup Data

#### GET `/meta/lookups`

Purpose: avoid hardcoded constants in CRM.

Response sections:

- `vettingStatuses`
- `bidStatuses`
- `ticketStatuses`
- `priorities`
- `vendorOnboardingStatuses`
- `vendorKycStatuses`
- `cities`
- `serviceCategories`
- `kycDocumentTypes`

### Delta Sync/Recovery

#### GET `/sync/changes?since=<ISO_DATETIME>&module=<moduleCode>&page=<n>&limit=<n>`

Purpose: backfill/recover records if websocket/webhook events are missed.

Response fields:

- `changes`: `[{ module, entityId, action, occurredAt }]`
- `nextCursor` (optional)

### File Upload Support

#### POST `/files/presign`

Purpose: generate secure upload URLs for attachments (KYC/support files).

Request fields:

- `fileName`
- `mimeType`
- `module` (`support|vendors|vetting`)

Response fields:

- `uploadUrl`
- `fileUrl`
- `expiresAt`

### Reference Resolution

#### GET `/users/map?ids=<id1,id2,...>`

Purpose: resolve user display names/roles for assignees, creators, reviewers.

Response fields:

- `users`: `[{ userId, name, role, active }]`

---

## Real-Time Requirements (for Live Data)

At least one mechanism is required:

### Option A: WebSocket (preferred)

Endpoint:

- `wss://<admin-domain>/ws`

Events:

- `vetting.request.created`
- `vetting.request.updated`
- `bid.created`
- `bid.updated`
- `proposal.accepted`
- `project.generated`
- `vendor.onboarding.updated`
- `vendor.kyc.updated`
- `support.message.created`
- `support.conversation.updated`

Event payload template:

```json
{
  "event": "bid.updated",
  "entityId": "bid_123",
  "workspaceId": "ws_001",
  "occurredAt": "2026-02-21T09:10:22Z",
  "data": {}
}
```

### Option B: Webhooks

CRM exposes callback endpoints and Admin Panel pushes updates.

Required headers:

- `X-Signature` (HMAC)
- `X-Event-Id`
- `X-Event-Type`

Retry policy:

- 3 retries with exponential backoff
- idempotency by `X-Event-Id`
- webhook event status endpoint for troubleshooting:
  - `GET /webhooks/events/:eventId` -> delivery attempts, final status, last error
- dead-letter list endpoint (recommended):
  - `GET /webhooks/dead-letter?page=<n>&limit=<n>`

---

## Data Consistency and Reliability

- Idempotency required for write endpoints (`Idempotency-Key` header)
- Duplicate protection on critical writes:
  - proposal accept
  - project generate
  - support send message
- Soft deletes must include `isDeleted` and `deletedAt`
- All write operations should return updated resource snapshot
- Delta sync endpoint required for missed real-time events:
  - `GET /sync/changes?since=...`
- SLA target:
  - Read APIs p95 < 800ms
  - Write APIs p95 < 1200ms
  - Real-time event delivery < 5s average

## Security and Compliance

- Enforce HTTPS only
- Mask sensitive values where needed (bank account, IDs)
- Full audit fields on writes:
  - `createdBy`, `updatedBy`, `createdAt`, `updatedAt`
- Rate limiting per token/IP

## UAT Acceptance Checklist

- CRM can fetch and filter vetting requests by date/status
- CRM can view bid details, accepted proposal, and generated project link
- CRM can read vendor profile, onboarding and KYC status/documents
- CRM can list conversations, read/send messages, and update ticket status
- Live updates are reflected in CRM within expected delay
- Error responses follow standard error contract
- Workspace isolation validated (`X-Workspace-Id`)
- Recovery works when live events are missed (verified using `/sync/changes`)
- File upload and attachment retrieval flow works end-to-end
- Health/version endpoints available and readable by CRM monitor

## Versioning and Change Management

- Version prefix mandatory (`/api/v1`)
- Breaking changes require `/api/v2`
- Maintain changelog and deprecation notice period (minimum 30 days)

## Delivery Plan (Phase 1 vs Phase 2)

### Phase 1 (Go-Live Mandatory)

- Vetting request APIs (`/vetting/requests`, detail, timeline)
- Live bids APIs (list/detail/accept/generate project)
- Vendor list/profile/KYC/onboarding APIs
- Support conversations/messages APIs
- Realtime (WebSocket or Webhooks)
- Support APIs:
  - `/health`
  - `/version`
  - `/meta/lookups`
  - `/sync/changes`
  - `/files/presign`

### Phase 2 (Hardening/Scale)

- Webhook delivery diagnostics (`/webhooks/events/:eventId`)
- Dead-letter queue listing for failed events
- Advanced analytics/summary endpoints for dashboard cards
- Extended audit trails per entity (`/audit/:entityType/:id`)

