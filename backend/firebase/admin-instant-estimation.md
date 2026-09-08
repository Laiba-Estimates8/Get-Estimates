# Admin instant estimation

The admin route `/instant-estimation` creates itemized estimates for an existing homeowner or a walk-in customer. Saving for a registered homeowner publishes a customer copy in `saved_estimates`; walk-in drafts remain internal. Saving does not send a phone notification. The print action supports browser Save as PDF.

## Pricing

Products are read with document-ID pagination, including older records without `updatedAt`. Active catalog entries for supported categories are available. Main gates use the selected `materialPricesByPillar.with_ms_pillar` or `without_ms_pillar` PKR/sq-ft rate, plus a fixed `automatic` charge per gate when selected. Other product categories use `materialPricePerSqft`. Missing product rates block calculation rather than inventing a value. Area is width/length times height/depth in feet; quantity is a positive integer.

Windows reuse `computeWindowsBudgetPkrFromBidData` and the existing merged `app_config/material_pricing` contract, including the existing compatibility defaults, brand discounts, frame, glass, mesh, installation and labour handling. The module exposes aluminum and UPVC options. Both Tempered and the historical Tampered spelling now resolve to the tempered rate in the admin calculation.

Design-price editing uses existing product pricing service methods. Window material prices are edited through the existing Prices of Material V2 component. These affect future calculations in connected apps; saved admin draft items retain their original numeric snapshot until removed and added again. Existing formulas are retained rather than exposing arbitrary formula execution.

## Storage and access

New root-owned collection: `admin_instant_estimates/{uuid}`. Fields: `schemaVersion: 1`, `title`, `customer: {id, name, phone}`, `notes`, `items`, `totalPkr`, `currency: PKR`, `status: draft | published`, `customerSavedEstimateId`, `createdBy`, `updatedBy`, `createdAt`, `updatedAt`. Each item snapshots category, product ID/title, dimensions, area, quantity, unit and total amounts, rates/automation where relevant, and chosen options.

Only the existing root `isAdminOrSupport` gate can read/write/delete these records. Customer IDs do not grant customer access. Creation requires the caller's audit identity; updates preserve creator and creation timestamp. Lists return the latest 50 estimates ordered by `updatedAt`, using the automatic single-field index. No new composite index or Storage policy is required. Stable UUIDs and transactions allow saves to retry the same draft without duplicate documents.

## Compatibility and rollout

### 2026-09-08 homeowner publication

Saving an estimate with a registered homeowner now atomically updates the admin record and `saved_estimates/{uid}_admin-estimate-{adminId}`. Walk-in records remain internal. Published admin records store `status: published` and `customerSavedEstimateId`; reassignment to another customer is rejected after publication to prevent leaving a copy with the previous owner. Old drafts become shared when explicitly reopened and saved. No broad automatic backfill or phone notification is performed.

The customer document uses existing `userId`, `designId`, `title`, `createdAt`, `updatedAt` discovery fields, plus `source: admin_instant_estimate`, `type: Admin estimate`, `items`, `notes`, `total`, `totalPkr`, currency and source reference. Deterministic IDs avoid duplicates on repeat saves; creation timestamp is retained. The updated homeowner app opens a read-only itemized snapshot instead of running a window/gate calculator and changing the quoted amount. Existing installations can discover the entry but need the updated detail route to display this new estimate type correctly. Existing root saved-estimate ownership rules cover admin writes and homeowner reads; no rule/index/Storage changes are required.

The admin collection remains private. Homeowner readers now support the published itemized snapshot; fabricator, office and website readers are unchanged. Existing products and pricing configuration remain root-authoritative. This publication update uses existing deployed rules; deploy only `hosting:admin` and distribute the updated homeowner app. No function deployment or broad data backfill is required. Existing app price changes occur only when an admin explicitly saves a price edit.

Tests: `apps/admin-panel/src/utils/instantEstimation.test.js`, existing window budget tests, and `backend/firebase/rules-tests/admin-instant-estimates.test.js`.
