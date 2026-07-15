# 2026-07-14 - Fabricator Subscription Model And Management Proposed Contract

## Status

- `proposal_only`: this document defines the intended shared backend contract and rollout plan before any live Firestore rules, indexes, Office Suite screens, or app entitlement gates are implemented
- no root Firebase rules, indexes, or storage policy are changed by this proposal alone

## Problem Being Solved

The product now needs a real Fabricator subscription model that:

- gives every approved fabricator an initial free period of 3 months
- activates paid feature access after the free period ends
- supports subscription cancellation without immediate feature loss
- applies a 3-day post-renewal grace period before revoking paid features for non-payment
- connects homeowner-to-fabricator contact access to Fabricator subscription entitlement
- lets Office Suite `superadmin` and `cto` manage Fabricator subscriptions safely

At the same time:

- Homeowner subscription is acknowledged as a future product lane
- Homeowner subscription must remain deferred and disabled for now

## Goal

Establish one shared contract for:

- Fabricator trial and paid subscription lifecycle
- paid-feature entitlements
- cancellation, grace-period, and revocation behavior
- Office Suite operational controls
- future compatibility for deferred Homeowner subscriptions

## Product Scope In This Proposal

### In Scope

- Fabricator subscription plans and lifecycle rules
- Fabricator subscription management page requirements
- Homeowner feature gating that depends on Fabricator subscription
- Office Suite admin management scope for `superadmin` and `cto`
- backend document shapes, lifecycle fields, and rollout notes

### Explicitly Out Of Scope For This Slice

- live payment gateway integration
- invoice generation
- card vault implementation
- Fabricator subscription UI implementation
- Homeowner subscription activation
- final pricing rollout approval

## Payment Model For Phase 1

Phase 1 should use `manual payment proof submission`, not direct in-app card charging.

Meaning:

- the Fabricator selects a subscription plan
- the app shows company payment instructions
- the Fabricator pays outside the app
- the Fabricator uploads a payment screenshot or receipt proof
- Office Suite reviews the proof
- Office Suite approval automatically activates or extends the subscription for that cycle
- Office Suite may later revoke or cancel the subscription manually if correction is needed

Phase 1 should not assume:

- saved card storage
- direct debit or credit card charging
- automatic recurring billing execution inside the app
- gateway webhooks

## Business Rules

### Trial

- every newly eligible Fabricator receives `3 months free`
- free access should anchor to the Fabricator account creation date
- recommended source of truth:
  - `users/{uid}.createdAt`
- for new users created after this model launches:
  - trial start should match the same account creation timestamp behavior
- trial is one-time only per Fabricator identity
- trial should not restart if the account is re-approved later
- existing approved Fabricators should use the same `users/{uid}.createdAt` anchor during backfill
- if a required `createdAt` value is missing or invalid for an older record:
  - do not guess a trial start
  - show a `contact admin` resolution path
  - let Office Suite assign or correct the subscription manually

### Subscription Requirement

- after trial expiry, Fabricator paid features require an active subscription
- if the Fabricator is still within trial, they are treated as entitled even without payment

### Cancellation

- if a Fabricator cancels, access continues until the current subscription end date
- cancellation means:
  - no future renewal should be charged
  - current cycle entitlement remains active through `currentPeriodEndAt`
- before the end date, the Fabricator may be allowed to reactivate

### Non-Payment Grace Period

- if a renewal is due and payment is not completed, a `3-day grace period` starts
- during grace:
  - entitlement may remain active
  - UI should warn that payment is overdue
- after the 3rd grace day passes without payment:
  - paid entitlement is revoked
  - protected paid features become unavailable until the fee is paid and the subscription is restored

### Revocation Rule

- revocation after grace is a subscription-access revocation, not account deletion
- the Fabricator account remains signed in and usable for non-paid flows unless another business rule blocks it

## Feature Gating Policy

## Free / Non-Subscription Features

- profile viewing
- profile editing
- verification status visibility
- non-paid help and support surfaces
- basic account access

## Paid Fabricator Features

Initial paid-feature gate in this proposal:

- Fabricator reply ability for homeowner-initiated public-profile messages
- homeowner contact CTA enablement from:
  - homeowner public Fabricator profile page
  - homeowner Fabricator past-project details page

Recommended future paid-feature candidates:

- premium public profile visibility
- advanced bid access
- priority marketplace placement
- premium analytics
- premium lead tools

## Contact Access Rule

Homeowner contact access must depend on the Fabricator's entitlement, not the Homeowner's entitlement.

Meaning:

- the Homeowner may send a first message to the Fabricator from:
  - the homeowner public Fabricator profile page
  - the homeowner Fabricator past-project details page
- the Fabricator may always see inbound homeowner messages in their inbox
- if the Fabricator is entitled through trial or paid subscription:
  - the Fabricator may reply to those homeowner messages
- if the Fabricator is not entitled:
  - the Fabricator may read the full messages
  - the reply composer or send action must stay locked
  - the UI should explain that replying requires an active Fabricator subscription

This keeps the monetized value on the Fabricator side.

## Asymmetric Messaging Rule

The first release should use asymmetric messaging for public-profile contact:

- Homeowner side:
  - can initiate message
- Fabricator side without entitlement:
  - can view full inbound homeowner message
  - cannot reply
  - should see a banner explaining that reply requires subscription
- Fabricator side with active entitlement:
  - can view
  - can reply

This avoids blocking the lead from being created while still monetizing the Fabricator response path.

## Homeowner Subscription Position

Homeowner subscription is intentionally deferred.

For now:

- Homeowner subscription plans may exist in UI as future placeholders
- no Homeowner entitlement should control feature behavior yet
- Homeowner message initiation should not be blocked until Homeowner subscription is explicitly turned on later from admin control
- backend should avoid mixing live Homeowner entitlement logic into the first Fabricator subscription launch

Recommended policy:

- define a future-ready namespace for Homeowner subscription fields
- do not enforce them in rules or feature gates until a separate approval and rollout slice

## Draft Future Homeowner Subscription Contract

This is draft-only and must remain disabled in the first live rollout.

Recommended future authority path:

- `homeowner_subscriptions/{homeownerId}`

Suggested draft document shape:

```json
{
  "homeownerId": "auth_uid",
  "ownerUid": "auth_uid",
  "status": "inactive",
  "planId": null,
  "planInterval": null,
  "trialStartedAt": null,
  "trialEndsAt": null,
  "currentPeriodStartAt": null,
  "currentPeriodEndAt": null,
  "cancelAtPeriodEnd": false,
  "graceStartedAt": null,
  "graceEndsAt": null,
  "entitlementActive": false,
  "entitlementSource": "none",
  "featureFlags": {},
  "enabledByAdmin": false,
  "createdAt": "<server timestamp>",
  "updatedAt": "<server timestamp>"
}
```

Initial draft rules:

- Homeowner subscription remains disabled by default
- no Homeowner feature should depend on this record yet
- future activation should require explicit admin-side enablement before any enforcement starts

## Proposed Firestore Paths

Primary shared contract:

- `fabricator_subscriptions/{fabricatorId}`

Manual payment request path:

- `fabricator_subscription_payment_requests/{requestId}`

Optional history/audit paths:

- `fabricator_subscriptions/{fabricatorId}/events/{eventId}`
- `fabricator_subscription_invoices/{invoiceId}`

Operational ownership references:

- `users/{uid}`
- `fabricators/{uid}`

## Proposed Primary Document Shape

Path:

`fabricator_subscriptions/{fabricatorId}`

```json
{
  "fabricatorId": "auth_uid",
  "ownerUid": "auth_uid",
  "status": "trialing",
  "planId": "silver_monthly",
  "planInterval": "monthly",
  "billingCycleMonths": 1,
  "trialStartedAt": "<server timestamp>",
  "trialEndsAt": "<server timestamp>",
  "subscriptionStartedAt": null,
  "currentPeriodStartAt": null,
  "currentPeriodEndAt": null,
  "cancelAtPeriodEnd": false,
  "cancelRequestedAt": null,
  "canceledAt": null,
  "graceStartedAt": null,
  "graceEndsAt": null,
  "revokedAt": null,
  "revocationReason": null,
  "lastPaidAt": null,
  "nextBillingDueAt": null,
  "entitlementActive": true,
  "entitlementSource": "trial",
  "featureFlags": {
    "homeownerMessageInitiationEnabled": true,
    "fabricatorReplyEnabled": true
  },
  "billingProvider": "manual_office_review",
  "billingReferenceId": null,
  "paymentStatus": "not_required",
  "trialAnchorSource": "users.createdAt",
  "trialAnchorAt": "<users.createdAt timestamp>",
  "createdAt": "<server timestamp>",
  "updatedAt": "<server timestamp>",
  "managedByUid": null,
  "managedByRole": null,
  "managementNote": null
}
```

## Proposed Manual Payment Request Document Shape

Path:

`fabricator_subscription_payment_requests/{requestId}`

```json
{
  "requestId": "subpay_20260714_0001",
  "fabricatorId": "auth_uid",
  "ownerUid": "auth_uid",
  "subscriptionCycleKey": "2026-10_monthly_01",
  "planId": "gold_monthly",
  "planInterval": "monthly",
  "amountPkr": 4000,
  "status": "submitted",
  "paymentMethod": "bank_transfer",
  "paymentProofImagePath": "fabricators/subscriptions/payment_proofs/{uid}/{requestId}/proof.jpg",
  "paymentProofImageUrl": null,
  "paymentScreenshotFileName": "payment-proof-01.jpg",
  "payerName": "Fabricator Business Name",
  "payerNameSource": "prefilled_from_account_name",
  "payerNameInstruction": "Payer name must match account name or payment may be rejected.",
  "resubmissionCount": 0,
  "latestResubmittedAt": null,
  "submittedAt": "<server timestamp>",
  "reviewedAt": null,
  "reviewedByUid": null,
  "reviewedByRole": null,
  "reviewDecision": null,
  "reviewNote": null,
  "linkedSubscriptionId": "auth_uid",
  "createdAt": "<server timestamp>",
  "updatedAt": "<server timestamp>"
}
```

## Proposed Payment Request Status Enum

Recommended canonical values:

- `draft`
- `submitted`
- `under_review`
- `approved`
- `rejected`
- `expired`
- `canceled`

Notes:

- `submitted`: Fabricator uploaded proof and sent the request
- `under_review`: office is actively reviewing
- `approved`: office accepted the payment proof and can activate or extend subscription
- `rejected`: proof was invalid, unreadable, wrong amount, wrong account, or otherwise unacceptable
- `expired`: request was not completed or acted on in time

## Proposed Storage Path For Payment Proof

`fabricators/subscriptions/payment_proofs/{fabricatorId}/{requestId}/{fileName}`

Recommended metadata:

- `ownerUid`
- `requestId`
- `planId`
- `feature: "fabricator_subscription_payment"`

## Manual Payment UI Flow Requirements

The screenshots suggest a plan-first flow followed by a payment action screen.

Recommended Fabricator app flow:

1. `Subscription Plans`
   - monthly plans only in phase 1
   - silver/gold/platinum plan cards
   - one selected plan
   - `Subscribe` CTA
2. `Manual Payment`
   - selected plan summary
   - amount due
   - company bank / account details
   - instructions to pay outside the app
   - upload screenshot / receipt proof
   - optional payment reference text field
   - `Submit for review` CTA
3. `Pending Review`
   - status badge
   - submitted amount
   - selected plan
   - proof preview
   - review note if rejected
4. `Subscription Management`
   - current status
   - active period or trial period
   - cancel option if active
   - overdue warning if in grace

## Manual Payment Page Requirements

The manual payment screen should show:

- selected plan name
- billing interval
- amount in PKR
- company payment method details
- bank name
- account title
- account number or IBAN
- branch or wallet details if needed
- short payment instructions
- image upload for screenshot / receipt proof
- payer name prefilled from account name
- payer-name warning label that payment may be rejected if the payer name does not match the account name
- `Submit for review` button

The screen should not require card fields in phase 1.
The screen should not require exact payment reference, payer phone, paid amount, or payment-date fields in phase 1.

## Proposed Status Enum

Recommended canonical values:

- `trialing`
- `active`
- `grace_period`
- `canceled`
- `revoked`
- `expired`
- `paused`

Notes:

- `trialing`: 3-month free entitlement is active
- `active`: paid subscription entitlement is active
- `grace_period`: renewal due passed, still within 3-day grace
- `canceled`: future renewal canceled; current period may still be active until end date
- `revoked`: grace passed without payment, entitlement removed
- `expired`: subscription period ended with no continuing entitlement
- `paused`: optional future operational state; do not use in first rollout unless explicitly approved

## Proposed Entitlement Rules

Recommended computed rule:

- `entitlementActive == true` when any of the following are true:
  - status is `trialing` and `trialEndsAt` is in the future
  - status is `active` and `currentPeriodEndAt` is in the future
  - status is `canceled` and `currentPeriodEndAt` is still in the future
  - status is `grace_period` and `graceEndsAt` is still in the future

Recommended computed rule:

- `entitlementActive == false` when:
  - trial ended and no paid active period exists
  - grace expired without payment
  - status is `revoked`
  - status is `expired`

Recommended `entitlementSource` values:

- `trial`
- `paid`
- `grace`
- `none`

## Proposed Plan Catalog

The screenshots suggest a simple 3-tier model. Initial examples:

### Monthly

- `silver_monthly`
- `gold_monthly`
- `platinum_monthly`

Proposed plan metadata path:

- `app_config/subscription_catalog`

Suggested nested structure:

```json
{
  "fabricator": {
    "enabled": true,
    "trialMonths": 3,
    "graceDays": 3,
    "plans": {
      "silver_monthly": {
        "label": "Silver",
        "interval": "monthly",
        "pricePkr": 2000,
        "features": {
          "estimateLimit": 25,
          "biddingAccess": "none",
          "homeownerMessageInitiationEnabled": true,
          "fabricatorReplyEnabled": true
        }
      },
      "gold_monthly": {
        "label": "Gold",
        "interval": "monthly",
        "pricePkr": 4000,
        "features": {
          "estimateLimit": 75,
          "biddingAccess": "limited",
          "homeownerMessageInitiationEnabled": true,
          "fabricatorReplyEnabled": true
        }
      },
      "platinum_monthly": {
        "label": "Platinum",
        "interval": "monthly",
        "pricePkr": 5000,
        "features": {
          "estimateLimit": null,
          "biddingAccess": "unlimited",
          "homeownerMessageInitiationEnabled": true,
          "fabricatorReplyEnabled": true
        }
      }
    }
  },
  "homeowner": {
    "enabled": false,
    "deferred": true,
    "requiresAdminEnablement": true
  }
}
```

Plan catalog rules:

- Silver, Gold, and Platinum pricing must be changeable from Office Suite
- all paid Fabricator plans unlock reply equally
- plan differences may still apply to other future features such as estimates or bidding limits
- only monthly plans should be visible and selectable in phase 1
- yearly plans may be added later without changing the authority model

## Contract Before And After

### Before

- no Fabricator subscription authority document exists
- no shared entitlement contract exists for Fabricator paid access
- Homeowner contact flow from public Fabricator pages is not tied to a shared subscription model
- Office Suite has no formal subscription-management authority

### After

- one shared Fabricator subscription authority document exists
- one shared payment-proof request contract exists
- Fabricator trial, paid access, cancellation, grace, and revocation rules are explicit
- Homeowner contact actions on Fabricator public surfaces can read a shared entitlement signal
- Office Suite `superadmin` and `cto` can manage Fabricator subscriptions from a defined contract
- Homeowner subscription remains deferred and disabled

## Collections And Fields Affected

### New Collections Or Documents

- `fabricator_subscriptions/{fabricatorId}`
- `fabricator_subscription_payment_requests/{requestId}`
- optional `fabricator_subscriptions/{fabricatorId}/events/{eventId}`
- optional `app_config/subscription_catalog`

### Existing Documents Potentially Mirroring Summary Fields

`users/{uid}` optional summary fields:

- `fabricatorSubscriptionStatus`
- `fabricatorEntitlementActive`
- `fabricatorTrialEndsAt`

`fabricators/{uid}` optional summary fields:

- `subscriptionStatus`
- `subscriptionPlanId`
- `subscriptionEntitlementActive`

Recommendation:

- keep `fabricator_subscriptions/{uid}` as the authority
- only mirror summary fields into `users` or `fabricators` if performance or query shape needs them

## App Consumers Affected

### Fabricator App

- subscription plans page
- manual payment proof page
- payment review pending state
- subscription management page
- paid feature badges and lock states
- future bid / premium feature gating

### Homeowner App

- public Fabricator profile page message initiation CTA
- public Fabricator past-project details page message initiation CTA

### Office Suite

- subscription management console for Fabricators
- manual payment proof review queue
- visible only to `superadmin` and `cto`
- subscription plan configuration controls for changing plan pricing and labels
- subscription payment destination management for bank, wallet, and account instructions
- recommended as a dedicated sidebar section or tab so operations can manage subscriptions as a standalone workflow

### Admin Panel

- no required first-phase ownership in this proposal
- may later receive read/reporting support if needed

## Fabricator Subscription Management Page Requirements

The Fabricator-facing subscription management surface should support:

- current plan summary
- trial end date or current paid period end date
- renewal date
- subscription status badge
- cancel subscription action
- reactivate before period end action, if cancellation was requested
- payment overdue warning during grace period
- revoked-state recovery guidance

It should also show payment-review information when relevant:

- last submitted proof status
- rejected reason if a proof was rejected
- shortcut to submit a new proof when payment is required

### Fabricator Self-Service Rules

- canceling sets `cancelAtPeriodEnd = true`
- self-service cancellation must not immediately revoke active entitlement
- self-service must not permanently delete the subscription record
- self-service should not erase history

### Subscription Delete Meaning

For safety, `delete` should not mean hard-delete by Fabricator.

Recommended interpretation:

- Fabricator user:
  - may cancel
  - may request help
  - may not hard-delete subscription history
- Office Suite privileged roles:
  - may archive or mark invalid subscriptions when necessary
  - should preserve audit trail

## Office Suite Management Requirements

Office Suite roles allowed:

- `superadmin`
- `cto`

These roles should be able to:

- create a subscription record if missing
- assign or change plan
- grant trial manually in exceptional cases
- review submitted payment screenshot / receipt proof
- extend trial end date
- mark payment received
- approve payment proof and automatically activate or extend subscription
- place account into grace
- revoke subscription after grace
- reverse revocation after payment
- cancel at period end
- clear a mistaken cancellation
- add internal management notes
- review subscription event history
- update plan pricing and labels in the subscription catalog

### Office Suite Actions To Support

- `grant_trial`
- `review_payment_proof`
- `approve_and_activate_paid_plan`
- `record_manual_payment`
- `mark_grace_period`
- `revoke_after_grace`
- `cancel_at_period_end`
- `reactivate`
- `extend_period`
- `change_plan`
- `update_plan_catalog`
- `archive_record`

## Proposed Event Log Shape

Path:

`fabricator_subscriptions/{fabricatorId}/events/{eventId}`

```json
{
  "eventType": "activate_paid_plan",
  "fabricatorId": "auth_uid",
  "beforeStatus": "trialing",
  "afterStatus": "active",
  "performedByUid": "office_user_uid",
  "performedByRole": "superadmin",
  "note": "Manual activation after office payment verification.",
  "metadata": {
    "planId": "gold_monthly",
    "paymentReference": "INV-2026-0001"
  },
  "createdAt": "<server timestamp>"
}
```

## Rules And Access Intent

When this contract goes live, intended access should be:

- Fabricator owner:
  - read own subscription record
  - create and read own payment requests
  - resubmit screenshot proof against the same payment request for the same subscription cycle
  - request cancellation
  - view own event history if desired
  - no privileged status mutation beyond approved self-service actions
- Homeowner:
  - no raw direct access to full subscription documents
  - only read subscription-derived entitlement through a safe projected path or backend resolver
- Office Suite privileged operations:
  - `superadmin` and `cto` may read and manage all Fabricator subscription records
  - `superadmin` and `cto` may read and review all payment proof requests
- other office roles:
  - no write access unless explicitly approved later

## Homeowner Contact Gate Implementation Direction

Recommended first implementation path:

- the Homeowner app should not query raw private subscription records directly
- phase 1 should use mirrored public-safe entitlement fields on `fabricators/{uid}`
- callable or backend-resolved entitlement may be added later only if the public mirror becomes too limiting

Recommended derived public-safe fields on `fabricators/{uid}`:

- `homeownerMessageInitiationEnabled`
- `fabricatorReplyEnabled`
- `subscriptionPublicStatus`
- `subscriptionPlanLabel`

Meaning:

- `homeownerMessageInitiationEnabled`
  - `true` for the approved public-contact flow
- `fabricatorReplyEnabled`
  - `true` when the Fabricator has active entitlement through trial, paid cycle, canceled-but-still-active period, or grace period
  - `false` otherwise

This field should drive:

- homeowner public Fabricator profile message action
- homeowner Fabricator past-project details message action
- Fabricator-side reply lock state for those homeowner-originated chats

Recommended public mirror notes:

- keep `fabricator_subscriptions/{uid}` as the private authority
- update mirrored public-safe fields whenever subscription status changes
- never expose payment-review internals, grace notes, or office-only audit details in the public mirror

## Index Changes

No required index changes are proposed in this document by default.

Likely future indexes if Office Suite lists subscriptions:

- collection: `fabricator_subscriptions`
- fields:
  - `status`
  - `currentPeriodEndAt`
- optional:
  - `trialEndsAt`
  - `nextBillingDueAt`

## Rule Changes

No live Firestore or Storage rule changes are made by this document alone.

Future rule work should likely include:

- Fabricator owner read access to `fabricator_subscriptions/{uid}`
- Fabricator owner create/read access to own payment-proof requests
- Fabricator owner upload access to own payment-proof storage path
- restricted write paths for self-service cancellation only
- Office Suite `superadmin` and `cto` management write access
- Office Suite `superadmin` and `cto` review access to payment-proof requests
- no public Homeowner raw read access to private subscription documents

## Seed Or Backfill Needs

When this contract goes live, likely backfill is required for existing approved Fabricators.

Recommended backfill strategy:

1. find all current approved Fabricators
2. create `fabricator_subscriptions/{uid}` if missing
3. assign:
   - `status = trialing`
   - `trialStartedAt = users/{uid}.createdAt`
   - `trialEndsAt = trialStartedAt + 3 months`
   - `entitlementActive = true`
   - `entitlementSource = trial`
4. write event log entry:
   - `eventType = backfill_trial_grant`

If `users/{uid}.createdAt` is missing, null, or clearly invalid:

- do not auto-backfill a guessed date
- create a review-needed marker
- show a `contact admin` path in the Fabricator subscription UI if surfaced before office correction
- let Office Suite manually assign the trial anchor or grant a manual trial exception

No payment-request backfill is needed.
Existing approved users should derive trial start from their existing `users.createdAt`.

## Rollout Order

Recommended rollout pattern:

1. `Expand`
   - add proposal docs
   - add authority collection contract
   - add safe projected entitlement fields if approved
2. `Backfill`
   - create subscription records for existing approved Fabricators
3. `Dual-read`
   - let UI read current legacy allowance plus new entitlement signal where necessary
4. `Switch`
   - launch manual payment proof request flow
   - let Office Suite review and activate paid plans from proof submissions
   - move Homeowner contact CTA to the Fabricator entitlement source
   - move Fabricator paid features to shared subscription gate
5. `Contract`
   - remove any temporary legacy gating paths

## Verification Commands

When implementation begins, likely verification commands should include:

```powershell
flutter analyze apps/fabricator-app
flutter analyze apps/homeowner-app
flutter analyze apps/office_suite
firebase deploy --only firestore:rules,firestore:indexes
```

Recommended manual verification checklist for the future implementation:

1. approve a new Fabricator and confirm a 3-month trial record is created
2. confirm Homeowner can send a first message to that Fabricator from profile and past-project details during trial
3. confirm the Fabricator can read and reply during trial entitlement
4. after entitlement ends, confirm Homeowner can still send a new first message
5. confirm the non-entitled Fabricator can read the full inbound message, sees the banner, and cannot reply
6. submit a manual payment screenshot request and confirm it enters review state
7. reject the payment proof, resubmit a new screenshot on the same request, and confirm the same request remains active for that cycle
8. approve the payment proof from Office Suite and confirm the approval itself automatically activates or extends access and Fabricator reply becomes enabled again
9. cancel the Fabricator subscription and confirm access remains until end date
10. let paid renewal become overdue and confirm grace-period warnings appear
11. move beyond the 3-day grace window and confirm reply access is revoked
12. record a new approved payment from Office Suite and confirm access is restored
13. confirm a non-privileged office role cannot manage subscriptions
14. confirm Homeowner subscription remains disabled until future admin enablement

## Rollback Or Forward-Fix Path

Recommended safety approach:

- prefer `forward-fix`, not hard rollback
- do not delete subscription records if logic needs correction
- if a bug occurs:
  - patch status computation
  - patch projected entitlement field
  - append corrective event records

If revocation logic is wrong, preferred response:

- restore `entitlementActive`
- set corrected `status`
- add corrective event log entry

## Implementation Readiness

### Locked Decisions

- use `users/{uid}.createdAt` as the trial anchor for both new users and backfill
- if `createdAt` is missing or invalid, do not guess; route the Fabricator to `contact admin` handling and let Office Suite resolve it
- use mirrored public-safe entitlement fields on `fabricators/{uid}` in phase 1
- launch monthly plans only in phase 1
- payment-proof approval should automatically activate or extend the paid cycle
- Office Suite should manage subscription operations in a dedicated sidebar section or tab
- payment destination details must be Office Suite managed
- all paid plans unlock reply equally in phase 1

### Safe Assumptions For Phase 1

- bidding and estimate-limit differences may stay catalog-defined without hard enforcement if product does not explicitly switch them on yet
- private subscription authority stays under `fabricator_subscriptions/{uid}`
- public messaging capability is projected into `fabricators/{uid}`
- Homeowner subscription remains drafted but disabled

### Remaining Later-Phase Items

- define the exact admin control path that will later enable Homeowner subscription enforcement
- decide whether direct gateway billing is a later phase or a separate product decision
- define if `paused` status is needed in a later release
- define whether invoice/history documents beyond event logs are required in a later phase

## Current Implementation Scope

This document is intentionally documentation-only.

Current status after this proposal:

- subscription UI may exist as placeholder or draft screens
- manual payment proof UI is the intended first live billing flow
- no live billing behavior should be assumed
- no live subscription enforcement should be assumed from this document alone
- Homeowner subscription remains deferred and disabled until a separate approved slice is created
