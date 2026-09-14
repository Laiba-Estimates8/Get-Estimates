# System Integration Remediation Contract

Date: 2026-09-10. Root-owned policy; no production migration executed.

## Catalog Withdrawal

- Admin calls authenticated `withdrawCatalogListing({sourceCollection, documentId})` for `products` or `inspiration_gallery`.
- Server validates the existing reviewer policy, resolves linked products/mirrors, and atomically sets `status: deleted`, `active: false`, `deletedAt`, `deletedByUid` and `updatedAt`.
- Corresponding `inspiration_feed` records are removed and `catalog_state/current.updatedAt` advances.
- Product data, original media, owner identity, orders and purchased references remain. Direct client hard-delete and update of withdrawn catalog records are denied.
- More than 200 mirrors fails before writes; requires reviewed operational handling, never partial deletion.
- Published-media hold expiry sets `reviewDueAt`/`reviewRequestedAt`, removes `expiresAt`, and leaves `status: manual_review`. It does not authorize a purge.

## Professional Approval

- Public status requires current role plus canonical role-specific KYC. Legacy approval on `users` alone is insufficient.
- Account suspension, disabling and deletion restrictions override approval.
- Office review transactions preserve these restrictions. Fabricator removal is soft and retains KYC/profile records.
- Fabricator reply writes require canonical approved KYC and existing entitlement/account gates; participant history remains readable.
- Office user/role administration requires an active CTO, admin, or super admin role (primary or secondary). Company email, legacy privileged email and project-admin UID do not bypass this policy on users writes. Other staff retain permitted directory reads and narrowly scoped self-profile edits, not account/role/salary/employee-ID administration. The employee password callable uses the same manager allowlist.
- Legacy verified-email authority on unrelated Office collections remains separately scoped; this policy change does not alter payroll, attendance or messaging collection permissions.

## Estimate Records

- Fabricator cloud saves use owner-prefixed deterministic payload identity and write the estimate and its notification in one transaction. Retry does not reset notification read state.
- Payload retains design/product identity, complete window fields, SFT product rate, total and quantity.
- Local draft/saved models add nullable `totalPkr` and `quantity` (default 1); absent historical totals remain absent. No destructive schema conversion.
- Save use case captures the owner and rejects account handoff. Client action Cubit prevents concurrent duplicate actions.
- Root marketplace creation stays Homeowner-only. Fabricator's unsupported publish action reports failure rather than creating a fake notification/local posted project.

## Pricing

- Shared pure package owns window formulas, material models, dimension conversion and panel area formulas.
- Product estimates read `products/{id}.materialPricePerSqft`; Main Gate pillar choices read `materialPricesByPillar.with_ms_pillar` or `.without_ms_pillar`.
- Missing/invalid product rates block priced actions; sample fallback rates are not used. No new composite index required for document reads.

## Deployment

Deploy the new callable before Admin. Coordinate root policies/projections with canonical KYC reconciliation and verified/assigned staff access. No storage purge, payroll rewrite or account migration is implied by these source changes.
