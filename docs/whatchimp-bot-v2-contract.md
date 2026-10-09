# WhatChimp bot v2 shared backend contract

Status: ingress, subscriber action, staff review and recovery schedule deployed on 18 September 2026. Worker v2 remains unactivated; WHATCHIMP_FLOW_VERSION is still 1. Live provider contract acceptance is outstanding.

## Authority and migration
The existing root Firestore policy remains authoritative. No new collection, index, storage path or client permission is required. Existing support_message_operations and support_provider_destinations stay server-only. No backfill is needed; a contact without state starts at the menu. Existing thread IDs and private contact identity must match the live provider payload before enabling the feature.

## Signed ingress operations
whatchimpConversationIngress accepts bot_prepare, bot_delivery_claim and bot_complete only after its existing timestamp/HMAC verification. Each carries contactKey (64-character hash) and eventId; claim/complete additionally require the server-issued operation token. Worker signs the exact request body. Provider ingress verification remains required and must be checked against WhatChimp's real webhook contract.

bot_prepare transaction stores inbound content, a private state record wa_state_<contactKey>, and an event record wa_flow_<sha256(contactKey:eventId)> in support_message_operations. Busy contacts return conflict; duplicate events do not create another send. The worker attempts assignment, claims delivery, sends once, then records the outcome. Send/assignment HTTP success alone is insufficient; explicit provider acceptance is required.

Thread additions: botFlowVersion, botService, botRequestSummary, botNeedsAttention, botOperationStatus, assignmentStatus, assignmentError, handoffReason, supportRating, urgent and lastDeliveryStatus. Existing handlingMode, botReplyEnabled, aiReplyEnabled and supportTicketId are preserved by legacy mirroring. Destination phone remains in the existing private destination collection. Customers cannot write control operations directly.

## Failure and concurrency semantics
At-most-once external send is favored over automatic retries of ambiguous sends. Duplicate prepared or delivery_started events are acknowledged without repeating the send. A crash can therefore leave a reply unsent or its delivery unknown. Staff reconciliation is REQUIRED; a bounded 15-minute recovery job now flags these records for staff review. Prepared operations flag the thread for attention. A late completion cannot overwrite the newer active event's thread status. These semantics require emulator and live acceptance tests before activation.

Human ownership in shared support state suppresses bot replies; direct ownership changes made only in WhatChimp need an explicit sync integration. Persistent queued requests reuse the ticket for Retry. Staff closure moves the next inbound message to resolution/rating. A provider confirmation means accepted, not delivered or read.

## Compatibility and rollback
Deploy ingress before enabling worker v2. Preserve old endpoint behavior and leave v1 enabled until provider contract and shared-state integration pass. Roll back by setting WHATCHIMP_FLOW_VERSION=1, retaining records for reconciliation. Do not clear human ownership flags to force bot replies. No migration deletion is part of this change.

See output/whatchimp/implementation-status.md for exact verification and blocked work.


See backend/firebase/migrations/2026-09-18-001-whatchimp-bot-v2.md for the staff-review callable and retention policy. Direct provider dashboard ownership remains unverified.


## Estimation inquiry extension
`bot_prepare` with leadIntake=true selects the new intake for bot-owned conversations. The persistence transaction creates leads/GE-{hash} before returning the lead confirmation; retries share the operation deduplication mechanism. bot_delivery_claim accepts assignedMemberId only after the existing provider success checks. Provider ID is separate from the Firebase staff assignee.

Staff callables: importWhatChimpLeadForm({threadId, formId, fields}) and updateWhatChimpLead({leadId, stage, visitAt?, assignedTo?}). Both reuse the support-role authorization boundary. Form fields are explicitly whitelisted; form import is not connected to Meta automatically. Optional internal locationText is accepted by intake; raw provider location parsing remains unimplemented.

Release remains blocked on the exact Meta form identity, authenticated callback contract, repeat-project lifecycle acceptance and real provider end-to-end tests. Native 1–5 keyword replies remain separate from this gated candidate.

Deployment update: On 18 September 2026, whatchimpConversationIngress was updated and updateWhatChimpLead/importWhatChimpLeadForm created successfully (Firebase CLI exit 0). Worker remains unactivated. Later video-based early form lead capture and enrichment is a decision awaiting implementation, not part of this deployed full-intake candidate.
