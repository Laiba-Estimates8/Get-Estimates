# Fabricator Store Billing Setup

## Application Identity

- Android package: `app.getestimates.fb`
- iOS bundle: `app.getestimates.fb`
- App Store Connect Apple ID: `6798559217` (owner supplied)
- Firebase callable: `verifyFabricatorStoreSubscription`

## Product Identifiers

Create the same identifiers in App Store Connect and Play Console:

| Plan | Product ID |
| --- | --- |
| Silver monthly | `getestimates_fabricator_silver_monthly` |
| Silver yearly | `getestimates_fabricator_silver_yearly` |
| Gold monthly | `getestimates_fabricator_gold_monthly` |
| Gold yearly | `getestimates_fabricator_gold_yearly` |
| Platinum monthly | `getestimates_fabricator_platinum_monthly` |
| Platinum yearly | `getestimates_fabricator_platinum_yearly` |

## Backend Configuration

1. Set `FABRICATOR_APPLE_APP_ID=6798559217` when deploying Functions for this app.
   This is the numeric App Store Connect application ID, not team ID `Z22AC4CUSG`.
2. Enable the Google Play Android Developer API.
3. Link the Google Cloud project used by Firebase to the Play Console developer
   account and grant the Functions runtime service account subscription-order access
   for `app.getestimates.fb`.
4. Deploy Functions and shared Firebase policy from the repository root.
5. Confirm App Check accepts production Play Integrity and App Attest tokens before
   enabling strict enforcement for the release population.

## Required Acceptance Evidence

- Apple Sandbox purchase and restore for all six products.
- Play closed-track purchase and restore for all six products.
- Server rejection of an altered product ID, expired purchase, revoked Apple
  transaction, reused transaction from another user, and invalid App Check token.
- Correct entitlement plan and expiry in `fabricator_subscriptions/{uid}`.
- Corresponding immutable audit event and `verified_store_purchases` ownership record.
