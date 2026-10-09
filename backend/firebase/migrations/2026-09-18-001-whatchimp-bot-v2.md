# WhatsApp bot v2 and recovery

## Problem
Numbered selections did not have persistent collection/review state or a verified shared handoff lifecycle. Interrupted sends needed staff review without duplicate delivery.

## Before and after
Legacy stateless replies coexist with v2 while WHATCHIMP_FLOW_VERSION remains 1. V2 prepares a durable decision, claims delivery once, and stores its result. Existing shared ownership is respected; failed provider acceptance never confirms assignment.

## Paths and consumers
support_message_operations contains wa_state_, wa_flow_ and wa_maintenance_cursor records. support_threads holds bot state summaries/attention/assignment/rating; messages and internal_notes hold transcript and review audit. support_provider_destinations stays private. Consumers: Homeowner WhatsApp Worker and Office Suite Support Desk. Other clients and storage contracts remain unchanged.

## Policy and indexes
No client access expansion, index change, new Storage path, seed or backfill. Root rules remain authoritative. Control records use existing server-only collection policy. Single-field maintenance/related-operation queries require no new composite index.

## Recovery and retention
Run reconcileWhatChimpBotOperations every 15 minutes, up to 200 operations per pass. Flag prepared, delivery_started or failed_or_unknown sends after two minutes; never resend automatically. Staff use reviewWhatChimpBotOperation with operationId, accepted/not_sent outcome and a nonempty note after checking the provider conversation. Audit notes record the staff UID. Keep unresolved operations; redact duplicated operation body/decision/token/reviewNote after 30 days once complete; retain replay-prevention tombstones. Original chat retention is unchanged.

## Rollout order
1. Configure matching internal signing secrets in Firebase and Cloudflare (completed 18 September; values not recorded here).
2. Build/test then deploy whatchimpConversationIngress, reviewWhatChimpBotOperation, reconcileWhatChimpBotOperations and runWhatChimpSubscriberAction.
3. Verify the actual WhatChimp callback authentication and payload; source expects custom HMAC headers, while the observed incoming-message settings show only a URL.
4. Verify native responder conflicts and dashboard agent-status propagation with the authorized test contact before enabling the replacement Worker.
5. Keep v2 disabled until the live acceptance suite passes. Submitted templates are not evidence of approval.

## Verification
npm run build in backend/firebase/functions; node --test lib/__tests__/whatchimp_bot_flow.test.js.
For isolated integration tests set RUN_WHATCHIMP_EMULATOR=1, FIRESTORE_EMULATOR_HOST=127.0.0.1:8188 and GCLOUD_PROJECT=demo-whatchimp-bot-tests, then run node --test lib/__tests__/whatchimp_bot_emulator.test.js. Tests refuse production targets. Start the cached Firestore emulator JAR with that same demo project and port. Provider tests live under apps/homeowner-app/cloudflare-whatchimp-bot/test.

## Rollback / forward fix
Leave WHATCHIMP_FLOW_VERSION=1 and forwarding unpublished. Preserve operation records and ownership flags. If a deployed maintenance job needs to pause, disable its scheduler without deleting audit data. Forward-fix callable behavior; no destructive backfill is part of this migration.
