# Office Suite invoice contract v1

Status: deployed to production on 2026-11-07 with verified Office Suite web hosting, invoice callables, and matching root Firestore rules.

## November 10 invoice revisions

- Active invoices with no recorded payments can be revised through `editOfficeInvoice`. The caller provides the revision they opened, a reason, and an idempotency key. The transaction checks invoice access and current payment state, recalculates totals and milestone amounts, and retains the invoice number, sequence, issuer, and original quotation attachment.
- Each edit adds an immutable `edited` history event with its reason, author, revision number, and before/after invoice details. The customer response returns to Awaiting response after an edit so a revised invoice can be accepted again.
- Deploy the new callable before releasing the web editor. Existing invoices and events require no migration, index changes, or Firestore rule changes.

## November 10 manual milestone due dates

- Once the previous milestone is fully paid, authorized staff set the next outstanding milestone's due date with `setOfficeInvoiceMilestoneDueDate`. The request includes `invoiceId`, `milestoneNumber`, and `dueDate`. The date cannot precede the last recorded payment. The transaction records a `milestone_due_date_set` history event. A repeated request with the same date returns success without adding a second event.
- Previously saved due dates remain on the invoice. Receipts reflect the schedule at the time of payment. Deploy the date callable, payment callable, and Office Suite web update together. No data migration or rules change is required.

## November 9 milestone revision

- New invoices can have 2–10 payment milestones under one invoice number. Issuance accepts `milestoneDays` (1–365, retained for payload compatibility) and ordered `milestonePercentages` (positive whole percentages totaling 100%). Staff select the first date on the invoice.
- The server-owned `paymentPlan` map stores `daysAfterPayment`, optional `lastPaymentDate`, and milestone rows under the existing `installments` field. Each row has `percent`, `amountMinor`, `paidMinor`, and nullable `dueDate`. Payments apply in order. The difference between consecutive cumulative shares rounded to the nearest paisa determines each amount.
- New payment events retain immutable `receipt` snapshots. Each allocation has a one-based `milestoneNumber`, `percent` and `amountMinor`, so milestones with the same percentage remain distinct. The payment callable returns the same receipt on retry. The app renders PDFs from each saved event, including earlier events that only stored the allocation percentages.
- Existing plans and legacy requests using `installmentDays` retain the original allocation and retry semantics.
- No migration, permission, index, or Storage change is required. Release the issuance and payment callables before enabling the new client.

## November 8 revision

This revision was deployed to production on November 8, 2026. The four invoice callables and the invoice-related Firestore rules were released before the Office Suite web build. Live QA invoice `GE-INV-2353003` was issued through the web form, displayed the same number in its PDF, and was then cancelled with no payments.

- New invoices use a compact number such as `GE-INV-5824006`. The first four digits are random and the remaining digits are the global sequence, padded to a minimum of three digits. The counter advances by one per successful issuance. Existing invoices and retries retain their stored numbers.
- New drafts carry optional `categories` from the supported work list, which includes Staircase. The legacy `project` field can be empty. `customerAddress` stores the site address for new drafts. The existing `unit` field remains readable for historical rows and defaults to pieces in the new editor.
- Operators can record `customerResponse` as `accepted` or `rejected`. Each action records a separate immutable event using an idempotency key. Acceptance and payment are independent.
- A newly recorded payment writes one linked incoming row in `finance_transactions/invoice_payment_<hash>` in the same transaction as its invoice update and payment event. The finance row carries `invoiceId`, `invoiceNumber`, `invoicePaymentEventId`, and `amountMinor`. Its date uses the selected payment day in Pakistan and `recordedAt` retains the server write time. Clients cannot modify these rows. Existing payments are not backfilled.
- PDF output includes fixed company bank instructions for drafts and invoices with an outstanding balance. Notes and terms remain operator-entered, and the invoice footer states that no signature is required.
- An optional original quotation PDF (up to 3 MiB) can be saved with or without a quotation reference and reopened from the invoice record. New invoices are always issued by Get Estimates; issuer contact is no longer entered. Legacy issuer snapshots remain readable.

## Ownership and compatibility

Office Suite owns the invoice feature. Active `admin`, `superadmin`, `cto`, `operationsmanager` and `financeaccounts` users can read and manage invoices. Secondary role membership is supported. Homeowner, Fabricator, Website and other Office roles receive no new access. This is an additive contract; old app versions are unchanged.

The domain entities and use cases are under `apps/office_suite/lib/features/invoices/domain/`; Firestore mapping, callable adapters and the PDF template are under `data/`; Cubit and views are under `presentation/`. `invoice_dependencies.dart` composes the feature. No Firebase queries or calls live in invoice widgets or domain code.

## Collections and field mapping

- `office_invoices/{requestId}`: issued invoice snapshots. IDs are 16-100 characters from `[a-zA-Z0-9_-]`, generated before submission and reused on retry. The single-company sequence never resets by year. There is no client-editable number or counter setting.
- `office_invoice_counters/global`: server-only `lastSequence` integer and `updatedAt` timestamp. The counter is created lazily in the same transaction as the first invoice. No historical invoice collection is imported or renumbered.
- `office_invoices/{requestId}/events/{eventId}`: immutable issuance, edit, response, payment and cancellation events. Edits, responses and payments use idempotency keys. Issue and cancellation use deterministic event IDs.
- `office_invoices/{requestId}/quotation_chunks/{chunkId}`: optional PDF data, stored as binary in ordered 512 KiB chunks so the invoice list never fetches the document bytes. Authorized invoice readers can retrieve the chunks; client writes are denied.

Invoice snapshot maps directly to `OfficeInvoice` and `InvoiceDraft`:

| Fields | Contract |
| --- | --- |
| `number`, `sequence` | Immutable formatted number and integer ordering key |
| `customerName`, `customerPhone`, `customerAddress` | Customer snapshot; no dependency on later profile edits |
| `project`, `quotationReference` | Legacy project/title (omitted in the new form) and optional external quotation/estimate reference |
| `quotationAttachment` | Optional original PDF metadata: file `name`, byte `size`, and `sha256`; bytes live in `quotation_chunks` |
| `issuerName`, `issuerContact` | New records use Get Estimates and an empty issuer contact; historical values remain readable |
| `bankDetails` | Server-owned snapshot of the company's default payment instructions |
| `invoiceDate`, `dueDate` | ISO `YYYY-MM-DD`; due date is not before invoice date |
| `currency` | `PKR` |
| `items[]` | 1-100 rows; description, unit, quantity in thousandths (`quantityMilli`), unit rate in paisa (`rateMinor`), server-calculated `amountMinor` |
| `subtotalMinor`, `discountMinor`, `taxBps`, `taxMinor`, `totalMinor` | Server-calculated integer money; tax in basis points, applied after discount |
| `notes`, `terms` | Separate manual notes and payment terms, maximum 2,000 characters each |
| `status`, `paidMinor` | `issued`, `partial`, `paid` or `void`; unpaid balance is total minus paid |
| `createdAt`, `updatedAt`, `createdBy`, `createdByName`, `updatedBy`, `revision` | Server timestamps, actor UIDs, display-name snapshot and monotonically increasing revision |
| `requestHash` | SHA-256 of normalized original input, prevents a retry key from being repurposed |
| `schemaVersion`, `templateVersion` | `1`, `homeowner-v1` |
| `voidReason` | Added on cancellation, retaining all original fields |

Events map to `InvoiceEvent`: `type`, `actorUid`, `actorName`, `createdAt`; payments add `amountMinor`, `paymentDate`, `method`, `reference`, `note`, `requestHash`; cancellation adds `reason`; issuance adds `number` and `totalMinor`.

## Mutations, concurrency and retention

Invoice writes use the invoice callables in `us-central1`. Root Firestore rules deny every client create, update and delete on invoices, events and counters. Authorized clients may read invoices and events. The server rechecks active profile and roles inside each transaction.

Issuance atomically reads the global counter, assigns the next number, creates the complete snapshot, audit event and optional quotation chunks, and increments the counter. Failed validation and rejected transactions consume no number. Duplicate successful requests by the same actor with identical normalized content and attachment return the original invoice. Conflicting key reuse is rejected. Concurrent users serialize on the counter. Cancellation never recycles a number and preserves its attached quotation.

Issued invoice numbers and issuer snapshots are immutable. An invoice revision is only allowed before a payment is recorded. Payment updates the paid amount, status, audit fields and optional milestone schedule. Partial/full payment and its event are atomic and idempotent. Concurrent payments cannot exceed the outstanding balance. Payment date cannot precede invoice date. Milestone payments must be recorded in payment date order. Payment methods: `bank_transfer`, `cash`, `cheque`, `other`. The system records receipts entered by operators; it does not initiate or verify a bank transfer.

An unpaid invoice can be cancelled with a required reason. Invoices with payments cannot be cancelled; refunds, payment reversals and credit notes are outside v1. Issued and cancelled records and events are retained indefinitely. Invoice edits use revision checks to prevent overwriting concurrent changes.

All monetary calculations use integer paisa, with half-up rounding per line and tax. Subtotal limit is PKR 1 billion, tax 0-100%, discount no greater than subtotal, positive final total. No financial value sent by a client is trusted as an authoritative total.

## Queries, cache and PDF

- Register: `office_invoices.orderBy('sequence', descending: true)`. Full register is loaded; search/filter applies to all loaded invoices. This v1 query has no limit/pagination and should be paginated if invoice volume becomes large.
- History: `office_invoices/{id}/events.orderBy('createdAt')`.
- Quotation PDFs are fetched on demand from `office_invoices/{id}/quotation_chunks` in document ID order. These queries require no composite index, root Storage policy, CORS or project config changes.
- Firestore snapshot cache supplies available cached reads and exposes `isFromCache`. Issuance and payment/cancellation need a server connection. There is no offline number allocation or queued financial write. Unsaved form input and pending request IDs are session-local; after an interrupted/reloaded session, check the register before issuing again. Server-side records remain durable.
- The PDF uses copies of the Homeowner logo and watermark, `#4C8F70` green, `#EAF4EF` title band, `#D6E4DC` borders, 36-point A4 margins and 8-point rounded cards. The preview and exported PDF share one generator. PDFs paginate items with repeated column headers and include payment history when available.
- Preview exports are explicitly unissued. Issued exports include the permanent number and cancellation marking. PDFs are generated from the latest saved invoice revision. Future PDF template changes must respect `templateVersion` or add a new renderer. Existing Homeowner estimate 'approximate market price' wording is deliberately replaced with invoice wording.

## Verification and rollout

1. `npm --prefix backend/firebase/functions run build` and `node --test backend/firebase/functions/lib/__tests__/office_invoices.test.js`.
2. `npm --prefix backend/firebase/rules-tests run test:office-invoices` uses the isolated demo project and ports in `firebase.invoice-test.json`. It checks concurrent issuance, duplicate requests, rejected attempts, payment limits, cancellation, record retention and direct-client write denial for permitted/forbidden roles.
3. With the repo-compatible Flutter SDK, run `flutter test test/features/invoices`, targeted analyzer and web build. PDF tests create sample and 100-item previews for visual QA.
4. Review the forward-only migration note, then deploy only the three invoice functions and root Firestore rules before the new Office Suite client. Review unrelated pending root changes before any shared rules deploy. No live invoice, counter, payment or customer data was created during implementation tests.

Production verification issued consecutive QA records `GE-INV-000001` and `GE-INV-000002` using an authenticated Finance account. An identical retry returned the first invoice. Both QA records were cancelled and retained with zero payments and complete events. The temporary account and role profile were removed. The hosted build and invoice assets matched the release candidate.
