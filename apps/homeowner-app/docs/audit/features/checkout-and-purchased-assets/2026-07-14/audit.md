# Checkout And Purchased Assets Audit

Date: 2026-07-14
Audit Number: 2026-07-14-02-06
Feature Group: Cart, payment proof, checkout, architecture payment terms, and purchased assets
Scope: `apps/homeowner-app/lib/features/checkout`

## Summary

This feature group governs how a homeowner turns selected designs or architecture products into owned assets. It crosses product selection, payment proof, order completion, entitlement refresh, and offline asset browsing. Because it affects access control, it must balance fast local UX with server-authoritative truth.

## Key Files Reviewed

- `features/checkout/data/repositories/checkout_order_repository_impl.dart`
- `features/checkout/data/repositories/checkout_payment_card_repository_impl.dart`
- `features/checkout/data/datasources/purchased_assets_local_datasource.dart`
- `features/checkout/data/local_models/homeowner_purchased_asset_local_model.dart`
- `features/checkout/data/sync/purchased_asset_sync_handler.dart`
- `features/checkout/data/services/purchased_assets_cloud_service.dart`
- `features/checkout/data/stores/cart_store.dart`
- `features/checkout/data/stores/user_purchased_assets_store.dart`
- `features/checkout/data/stores/architecture_layout_unlock_store.dart`
- `features/checkout/domain/support/architecture_payment_terms.dart`
- `features/checkout/presentation/pages/homeowner_checkout_page.dart`
- `features/checkout/presentation/pages/homeowner_checkout_payment_proof_page.dart`

## Strengths

- Purchased assets already have local Drift support and sync handling.
- Architecture term logic is represented explicitly instead of being buried in UI-only conditions.
- Checkout pages are feature-owned and separated from gallery/product detail screens.

## Risks

- Cart and local unlock convenience state still rely on `SharedPreferences`, which should not become entitlement truth.
- Payment proof retries can create duplicated order attempts if idempotency is weak.
- Local purchased asset cache can become stale after reconnect unless refresh triggers are explicit.
- Architecture partial-payment flows need careful testing because entitlement may depend on multiple payment milestones.

## Recommendations

- Keep server truth authoritative for entitlements and use local data as a cached projection.
- Verify refresh after login, checkout completion, reconnect, and logout.
- Document which local checkout state is convenience-only versus business-authoritative.
- Add duplicate-submission guards for payment proof and order completion flows.

## Verification Checklist

- Previously purchased assets remain browsable offline.
- Reconnect refreshes entitlements correctly after a completed purchase.
- Duplicate payment-proof submission does not create duplicate asset ownership.
- Architecture term-one versus term-two access behaves correctly.
- Logout clears user-scoped purchased assets while preserving only safe guest state.
