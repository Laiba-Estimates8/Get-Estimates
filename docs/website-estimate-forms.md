# Website estimate request forms

Entry point: `/estimate-request/?category=<slug>`. The existing WhatChimp Basic plan cannot show native WhatsApp Flow Forms. These forms open in a web browser.

## Category links

- main-gates
- entrance-doors
- room-doors
- windows
- railings
- safety-grills
- kitchen-cabinets
- clothing-wardrobe
- wardrobe-panels
- space-designer
- ceilings
- architecture

The customer can choose another category; measurements and specifications are reset when doing so, while contact details stay in memory. Each form provides contact and city/area fields, up to ten measurement items, category-specific choices, consent, review/edit and submission. Missing measurements can be explicitly marked for assistance. Photos are sent afterwards through the WhatsApp link with the saved ticket reference; no website file upload is implemented.

## Persistence and Support routing

`estimateRequestApi.js` uses the existing `supportChatIngress` endpoint, with `handoff: true`, `clientSource: website_estimate_form` and a random per-request session identity. The response is accepted only when `ok`, `threadId` and `ticketId` are present. Retries within the mounted form reuse the same identity; the existing backend overwrites deterministic transcript documents instead of adding duplicate threads.

The existing server batch writes `support_threads/website_support_<sessionId>` and its `messages` subcollection. Category and labelled form fields are stored in `customerContext` and `customerContextJson`, and each review row is also saved as a transcript message. `contactConsent: true` records the checked consent. Existing backend fields set `queueLabel: Website Customer Support` and `handoffStatus: awaiting_support`. This is a Support queue entry, not a verified individual WhatChimp-agent assignment. No automatic outbound WhatsApp message is sent by this endpoint. Support confirms prices and appointments manually.

The server already rate-limits this public endpoint. No new collection, Firestore rule, index, Storage permission or authentication mechanism is introduced. Root `firestore.rules` already grants Support/Office staff access to these threads; anonymous direct Firestore access remains disallowed. Client validation improves the form but is not an authentication boundary. Treat submitted data as customer-supplied text.

## Validation and rollout

Run `node --test src/components/estimate-request/formSchema.test.js` from apps/website, relevant ESLint checks and the complete website build. Use only `hosting:website` for deployment; preserve existing SEO snapshots. Connect WhatChimp Prepare Estimate buttons only after confirming the production URL is available. Set each category button to the matching URL, not the conversational User Input Flow.

One explicitly labelled integration test was saved using the authorized test number: `GE-TKT-72D123F0` (thread `website_support_estimate_test_20260919_form_01`). No price, booking or real site visit was requested. Browser interaction testing was interrupted by connection timeouts; source/unit and direct endpoint verification are separate evidence.
