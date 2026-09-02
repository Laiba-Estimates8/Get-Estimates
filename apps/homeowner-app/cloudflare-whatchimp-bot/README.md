# Get Estimates WhatChimp Bot

This is the TypeScript Cloudflare Worker connector for the Get Estimates AI Assistant on WhatsApp through WhatChimp.

## What It Does

- Receives WhatChimp incoming-message webhooks at `/whatchimp/webhook`.
- Replies through the WhatChimp Messaging API.
- Uses the same product rule everywhere: the AI assistant supports and guides only; the Support Team gives the real price.
- Hands over to support when the customer asks for a final price, asks for a human, or the bot cannot understand confidently.
- Assigns handoff conversations to the configured WhatChimp Support Team member.
- Can also serve the website/app chat contract at `/api/chat`.

## Setup

1. Copy `wrangler.toml.example` to `wrangler.toml`.
2. Add your WhatChimp API token:

```powershell
wrangler secret put WHATCHIMP_API_TOKEN
```

Reuse the existing WhatChimp webhook signing secret in Firebase Functions so
the ingress can authenticate the Worker without introducing another secret:

```powershell
firebase functions:secrets:set WHATCHIMP_WEBHOOK_SECRET
```

The Worker already uses `WHATCHIMP_WEBHOOK_SECRET` to validate WhatChimp. The
same existing value signs Worker-to-Firebase events and is never exposed to
Office Suite or customer applications.

3. Optional: enable Cloudflare Workers AI and uncomment the `AI` binding in `wrangler.toml`.
4. Deploy:

```powershell
npm install
npm run deploy
```

5. In WhatChimp, set the incoming-message webhook URL to:

```text
https://YOUR_WORKER_DOMAIN/whatchimp/webhook
```

## Required WhatChimp Settings

In WhatChimp, enable incoming-message webhooks for the connected WhatsApp number. Use the Worker URL above as the webhook target.

The Worker sends replies to `WHATCHIMP_SEND_URL`. If your WhatChimp workspace uses a different send endpoint or WhatsApp phone number, update:

- `WHATCHIMP_SEND_URL`
- `WHATCHIMP_ASSIGN_TEAM_MEMBER_URL`
- `WHATCHIMP_PHONE_NUMBER_ID`
- `WHATCHIMP_SUPPORT_TEAM_MEMBER_IDS`
- `WHATCHIMP_API_TOKEN`
- `WHATCHIMP_CONVERSATION_INGRESS_URL`

## Office Suite Conversation Mirror

Every verified incoming WhatChimp message and generated bot reply is mirrored
to `support_threads` through `whatchimpConversationIngress`. Office Suite sees
the complete new conversation under the WhatsApp filter. The Worker sends an
HMAC-derived contact key instead of the customer's phone number, and provider
message ids make webhook retries idempotent.

The mirror is additive: a temporary Firebase sync failure is logged but does
not prevent WhatChimp from delivering the bot reply.

## Assistant Boundary

The assistant must never give a real final price.

When a customer asks for exact price, final quote, negotiation, discount approval, or says the answer is unclear, the bot replies:

```text
For the real price, our Support Team will review your details and share the confirmed amount. Please talk to our Support Team.
```

## Local Test

```powershell
npm install
npm run typecheck
npm run dev
```

Then POST a sample webhook:

```powershell
Invoke-RestMethod -Method Post `
  -Uri http://127.0.0.1:8787/whatchimp/webhook `
  -ContentType application/json `
  -Body '{"message":"I need exact price for kitchen cabinets","phone":"923001234567"}'
```
