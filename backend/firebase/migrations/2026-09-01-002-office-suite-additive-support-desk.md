# Additive Office Suite Support Desk

## Scope

This migration adds Office Suite queue controls and an optional direct Meta
WhatsApp send path around the existing `support_threads` contract.

## Compatibility boundary

- Existing WhatChimp endpoints, Worker routes, webhook configuration, secrets,
  website connection, and Homeowner app connection remain unchanged.
- Direct Office Suite WhatsApp delivery is disabled per thread unless
  `officeSuiteDirectSendEnabled` is explicitly set to `true`.
- Existing website, Homeowner, and Fabricator Firestore conversations continue
  using the same message paths.

## Added fields and paths

- Thread fields: `assignedTo`, `assignedToName`, `assignedAt`,
  `officeSuiteDirectSendEnabled`, `lastDeliveryStatus`, and
  `lastOutboundTransport`.
- Numberless Office Suite operations use the thread id only; destination phone
  values remain private backend routing fields.
- Operational fields: `handlingMode`, `botReplyEnabled`, `aiReplyEnabled`,
  `unreadCount`, `labels`, `followUpAt`, `lastCustomerMessageAt`,
  `sessionExpiresAt`, `firstResponseAt`, and `resolvedAt`.
- `support_threads/{threadId}/internal_notes/{noteId}` for private staff notes.
- `support_message_operations/{operationId}` for server-only idempotency and
  delivery audit metadata.
- `support_message_templates/{templateName}` for the administrator-maintained
  approved-template registry used outside the 24-hour WhatsApp reply window.

## Rollout

1. Deploy root Firestore rules and Firebase Functions.
2. Release Office Suite and verify website/app chats still reach the queue.
3. Keep WhatsApp threads on WhatChimp by default.
4. Opt in one internal test thread only after duplicate-delivery monitoring is
   ready, then verify direct Meta delivery and audit fields.
5. Populate approved templates from the provider before testing an expired
   service window; no phone number is entered or displayed in Office Suite.
6. Reuse the existing `WHATCHIMP_WEBHOOK_SECRET` value in Firebase Functions,
   deploy `whatchimpConversationIngress`, then deploy the Worker. Send one real
   WhatsApp message and verify its customer and bot messages appear once under
   the Office Suite WhatsApp filter.

## Rollback

Disable `officeSuiteDirectSendEnabled` on any opted-in thread and continue
replying through WhatChimp. The additive assignment, notes, and audit fields may
remain without affecting existing clients.
