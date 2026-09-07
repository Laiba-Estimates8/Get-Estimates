# Admin instant estimation

The admin route `/instant-estimation` creates itemized estimates for an existing homeowner or a walk-in customer. Drafts are internal admin records, not automatically published into homeowner `saved_estimates` or sent as notifications. The print action supports browser Save as PDF.

## Pricing

Products are read with document-ID pagination, including older records without `updatedAt`. Active catalog entries for supported categories are available. Main gates use the selected `materialPricesByPillar.with_ms_pillar` or `without_ms_pillar` PKR/sq-ft rate, plus a fixed `automatic` charge per gate when selected. Other product categories use `materialPricePerSqft`. Missing product rates block calculation rather than inventing a value. Area is width/length times height/depth in feet; quantity is a positive integer.

Windows reuse `computeWindowsBudgetPkrFromBidData` and the existing merged `app_config/material_pricing` contract, including the existing compatibility defaults, brand discounts, frame, glass, mesh, installation and labour handling. The module exposes aluminum and UPVC options. Both Tempered and the historical Tampered spelling now resolve to the tempered rate in the admin calculation.

Design-price editing uses existing product pricing service methods. Window material prices are edited through the existing Prices of Material V2 component. These affect future calculations in connected apps; saved admin draft items retain their original numeric snapshot until removed and added again. Existing formulas are retained rather than exposing arbitrary formula execution.

## Storage and access

New root-owned collection: `admin_instant_estimates/{uuid}`. Fields: `schemaVersion: 1`, `title`, `customer: {id, name, phone}`, `notes`, `items`, `totalPkr`, `currency: PKR`, `status: draft`, `createdBy`, `updatedBy`, `createdAt`, `updatedAt`. Each item snapshots category, product ID/title, dimensions, area, quantity, unit and total amounts, rates/automation where relevant, and chosen options.

Only the existing root `isAdminOrSupport` gate can read/write/delete these records. Customer IDs do not grant customer access. Creation requires the caller's audit identity; updates preserve creator and creation timestamp. Lists return the latest 50 drafts ordered by `updatedAt`, using the automatic single-field index. No new composite index or Storage policy is required. Stable UUIDs and transactions allow saves to retry the same draft without duplicate documents.

## Compatibility and rollout

The new collection is additive. Homeowner, fabricator, office and website readers are unchanged. Existing products and pricing configuration remain root-authoritative. Deploy the root Firestore rules before exposing the saved-draft workflow, then deploy only `hosting:admin`. No function deployment or data backfill is required. Existing app price changes occur only when an admin explicitly saves a price edit.

Tests: `apps/admin-panel/src/utils/instantEstimation.test.js`, existing window budget tests, and `backend/firebase/rules-tests/admin-instant-estimates.test.js`.
