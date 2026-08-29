# Support WhatsApp Handoff Metadata

## Scope

This is an additive, backward-compatible extension of `support_threads` for website and homeowner WhatsApp handoffs.

## Added fields

- `handoffReference`
- `handoffStatus`
- `sourceChannel`
- `whatsappHandoffRequestedAt`
- `transcriptSharedAt`
- Website only: `customerName`, `customerWhatsapp`, `clientSource`

## Data handling

- No backfill is required. Fields are added when a customer requests a WhatsApp handoff.
- Website history is written to deterministic `website_transcript_NNN` message documents.
- Signed-in homeowner AI exchanges are appended to the existing `homeowner_support_{uid}` thread.
- Existing Firestore owner and support-desk permissions already cover these documents; no rules or index migration is required.

## Rollback

Stop writing the additive fields and transcript documents. Existing support threads and older clients remain compatible.
