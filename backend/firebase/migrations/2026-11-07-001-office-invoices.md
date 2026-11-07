# 2026-11-07-001 - Add Office Suite invoices

Forward-only additive contract `office-invoices/v1`, deployed on 2026-11-07. The first two production sequence numbers belong to cancelled QA records.

Expand: deploy the server-authoritative callables and root invoice read-only client rules. Existing collections and clients are unchanged. No existing invoice numbers are migrated and no production counter is pre-seeded. The first successful issuance atomically initializes counter 1 and the corresponding invoice.

Switch: release Office Suite with invoice navigation for the authorized finance/operations/admin roles. New clients require the three callables in `us-central1`; old clients do not access this feature. There is no dual-write or backfill phase, no Storage migration and no composite index migration.

Contract: [office-invoices.md](../office-invoices.md). The emulator test `office-invoices.test.js` checks empty bootstrap, successive/concurrent creation, duplicate request recovery, invalid/unauthorized writes without sequence consumption, retained cancelled records, payments and cross-role access. Existing root rules stay authoritative.

Rollback: hide the new client entry or roll back the Office client. Preserve invoice documents, events, functions and counters. Never reset the counter, recycle numbers or delete financial records. If a contract defect is found after issuance, ship a new forward migration rather than rewriting issued snapshots.
