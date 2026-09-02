# WhatChimp Operations Bridge

## Scope

This additive migration connects the Office Suite WhatChimp workspace to the
provider's documented operations APIs while retaining the existing Worker,
website, Homeowner app, and Fabricator app paths.

## Added backend contract

- `support_provider_destinations/{threadId}` stores the normalized provider
  destination for server-side delivery. An explicit Firestore rule denies all
  client reads and writes.
- `getWhatChimpOperationsSnapshot` returns sanitized teams, templates, bot
  flows, subscribers, labels, sequences, custom fields, and catalogs to
  authenticated Support Desk roles. Customer phone fields are never returned.
- `sendWhatChimpSupportMessage` sends an in-window reply through WhatChimp and
  writes the outbound transcript and idempotency record.
- `runWhatChimpSubscriberAction` restricts provider changes to an explicit
  allowlist and resolves the destination on the server.

## Required configuration

- Firebase Secret Manager: `WHATCHIMP_API_TOKEN`
- Existing Firebase Secret Manager value: `WHATSAPP_PHONE_NUMBER_ID`
- Existing signed ingress configuration remains unchanged.

## Rollout

1. Create `WHATCHIMP_API_TOKEN` from the existing WhatChimp account and reuse
   the enabled `WHATSAPP_PHONE_NUMBER_ID` secret.
2. Deploy the three new/updated callable functions and conversation ingress.
3. Deploy the Worker with its existing bindings and secrets unchanged.
4. Release Office Suite and verify the provider health card loads resources.
5. Send one real inbound WhatsApp message, reply from Office Suite, and verify
   one provider delivery plus one outbound transcript record.
6. Test an expired service window with an approved template; do not send free
   text outside the WhatsApp customer-service window.

## Rollback

Remove the new callable exports and continue using the existing WhatChimp UI.
The private destination and operation records may remain without affecting any
client application.
