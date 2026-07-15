# Fabricator Public Profile Reviews Spec

Date: 2026-07-15
Status: Draft for implementation
Owner Surface: `apps/fabricator-app`
Related Surfaces: homeowner app, website, office suite, shared Firebase backend

## Summary

We will add a public fabricator profile that can be shared as a web URL and opened as a deep link in the homeowner app. That profile will show two separate review sections:

- `Public Reviews`
- `Homeowner Reviews`

These two review types must stay separate in storage, UI, moderation, and aggregation.

`Homeowner Reviews` are the trusted review source and come from real homeowner-project relationships.

`Public Reviews` are temporary, office-controlled, and may be enabled globally or only for selected fabricators. Public reviews can be created by anyone on the public website profile page, but they must be rate-limited, moderated, and kept separate from homeowner reviews.

## Product Goals

- Let fabricators share a public profile URL like `https://getestimates.pk/profile/fabricator/{slug}`.
- Let users open that shared profile in the homeowner app through deep linking.
- Show a public-facing fabricator profile on web and in-app.
- Allow anyone to leave a `Public Review` on the website while the feature is enabled.
- Allow real homeowners with project relationships to leave `Homeowner Reviews`.
- Keep both review types visually and logically separate.
- Let office/admin control whether public reviews are enabled, for whom they are enabled, and how many public reviews a fabricator can receive per day.

## Non-Goals For Phase 1

- Merging public reviews into the trusted rating score.
- Anonymous unmoderated free-for-all commenting with no abuse controls.
- Full SEO/content-management system work beyond the profile page route.
- Letting public website visitors write homeowner reviews.

## Core Product Decisions

## 1. Two review systems, never one

There are two different review systems:

- `Public Reviews`
  - Can be submitted by anyone from the public website profile page.
  - Temporary feature.
  - Office-controlled.
  - Must not count toward the trusted homeowner rating.
  - May optionally have their own separate public rating summary.

- `Homeowner Reviews`
  - Can only be submitted by a homeowner linked to a real project or accepted bid flow.
  - Should carry a `Verified Homeowner` or `Verified Project` badge.
  - Should be the only review type used for the main trust rating.

## 2. Shared profile, different actions by surface

Shared URL:

- `https://getestimates.pk/profile/fabricator/{slug}`

Expected behavior:

- On web:
  - Opens the public profile page.
  - Shows both review sections.
  - Allows `Public Review` submission.
  - Does not allow `Homeowner Review` submission unless the visitor is authenticated as an eligible homeowner and enters the homeowner review flow.

- In homeowner app via deep link:
  - Opens the same fabricator public profile view rendered in the homeowner app.
  - User can see both review sections.
  - `Write Public Review` should open the same website profile page or website review form flow.
  - `Write Homeowner Review` should remain in-app and only appear when the user is eligible.

## 3. Public reviews are temporary and office-controlled

Public reviews must be controllable at multiple levels:

- Global enable/disable.
- Per-fabricator enable/disable.
- Per-fabricator daily intake cap.
- Optional approved user allowlist or rollout cohort.

This lets office run the feature temporarily, test it safely, and disable it instantly if abuse appears.

## User Experience

## Web public profile page

Route:

- `https://getestimates.pk/profile/fabricator/{slug}`

Sections:

1. Profile header
2. About / category / city
3. Past projects
4. Review summary strip
5. `Homeowner Reviews` card
6. `Public Reviews` card
7. Share actions
8. Contact / lead action

Review summary strip should show separate metrics:

- `Verified homeowner rating`
- `Verified review count`
- `Public review count`
- Optional `Public rating`

Do not collapse both review types into one number in the first release.

## Homeowner app public profile page

The homeowner app should have a fabricator public profile screen driven by the same public profile data source.

Actions:

- `Share Profile`
- `Write Public Review`
- `Write Homeowner Review` if eligible
- `Contact`

Behavior:

- `Share Profile` shares the web URL.
- `Write Public Review` opens the website profile review form.
- `Write Homeowner Review` stays inside the app if the user has a qualifying project relationship.

## Fabricator app

The fabricator app should not be the write surface for reviews. It should be the management and visibility surface.

Fabricator should be able to:

- See their public profile URL.
- Share their profile.
- View public reviews.
- View homeowner reviews.
- See moderation state if a review is pending/hidden/rejected.
- See public review feature status if office has disabled it.

## Office suite

Office/admin controls should include:

- Global public review enabled flag.
- Per-fabricator public review enabled override.
- Per-fabricator `maxPublicReviewsPerDay`.
- Optional rollout cohort flag.
- Review moderation queue.
- Hide / reject / restore actions.
- Fraud / abuse analytics.

## Review Types

## A. Public Review

Purpose:

- Social proof
- Early traction
- Public feedback channel

Who can submit:

- Anyone on the website while feature is enabled

Recommended fields:

- `displayName`
- `rating` from 1 to 5
- `reviewText`
- `city` optional
- `phoneOrEmailHash` for abuse checks, not public display
- `source` like `web_public_profile`
- `fabricatorId`
- `fabricatorSlug`
- `submittedAt`
- `status`
- `clientFingerprint` or abuse signal fields

Recommended statuses:

- `pending`
- `published`
- `hidden`
- `rejected`
- `flagged`

Phase 1 recommendation:

- New public reviews should default to `pending` or pass through lightweight automated checks before publishing.

## B. Homeowner Review

Purpose:

- Trusted project-based review
- Main rating signal

Who can submit:

- Only a homeowner with a qualifying project relationship

Qualifying relationship examples:

- homeowner accepted this fabricator bid
- homeowner marked project completed with this fabricator
- office/admin linked a project-party relationship manually

Recommended fields:

- `projectId`
- `fabricatorId`
- `homeownerId`
- `ratingOverall`
- `ratingCommunication`
- `ratingQuality`
- `ratingTimeliness`
- `ratingValue`
- `reviewText`
- `wouldRecommend`
- `submittedAt`
- `status`
- `verifiedRelationType`

Recommended statuses:

- `published`
- `hidden`
- `disputed`
- `removed`

## Data Model

All storage below should live in the shared Firebase backend, not only in this app client.

## Public profile document

Collection:

- `fabricators/{fabricatorId}`

This collection already exists as the public-safe profile mirror and should remain the canonical public read surface for shared profile data.

Recommended new fields:

- `slug`
- `publicProfileEnabled`
- `publicReviewsEnabled`
- `publicReviewsDailyCap`
- `publicReviewsDailyReceived`
- `publicReviewsDailyReceivedDate`
- `homeownerReviewStats`
- `publicReviewStats`
- `shareUrl`

Example:

```json
{
  "slug": "xyz",
  "displayName": "ABC Fabrication",
  "categoryLabel": "Aluminum Windows",
  "city": "Lahore",
  "about": "Custom aluminum and steel fabrication",
  "profileImageUrl": "https://...",
  "publicProfileEnabled": true,
  "publicReviewsEnabled": true,
  "publicReviewsDailyCap": 20,
  "homeownerReviewStats": {
    "averageRating": 4.8,
    "reviewCount": 31
  },
  "publicReviewStats": {
    "averageRating": 4.2,
    "reviewCount": 57
  },
  "shareUrl": "https://getestimates.pk/profile/fabricator/xyz"
}
```

## Public review collection

Recommended collection:

- `fabricator_public_reviews/{reviewId}`

Recommended fields:

```json
{
  "reviewId": "auto",
  "fabricatorId": "uid_123",
  "fabricatorSlug": "xyz",
  "displayName": "Ali",
  "rating": 5,
  "reviewText": "Great response and clear dealing.",
  "city": "Lahore",
  "status": "published",
  "source": "web_public_profile",
  "submittedAt": "timestamp",
  "publishedAt": "timestamp",
  "phoneOrEmailHash": "hash",
  "clientFingerprint": "fingerprint",
  "ipHash": "hash",
  "userAgent": "trimmed value"
}
```

Indexes:

- `fabricatorId + status + submittedAt desc`
- `fabricatorSlug + status + submittedAt desc`

## Homeowner review collection

Recommended collection:

- `fabricator_homeowner_reviews/{reviewId}`

Recommended fields:

```json
{
  "reviewId": "auto",
  "fabricatorId": "uid_123",
  "projectId": "project_456",
  "homeownerId": "uid_789",
  "homeownerDisplayName": "Ayesha",
  "ratingOverall": 5,
  "ratingCommunication": 5,
  "ratingQuality": 4,
  "ratingTimeliness": 5,
  "ratingValue": 4,
  "reviewText": "Delivered on time and stayed responsive.",
  "wouldRecommend": true,
  "verifiedRelationType": "completed_project",
  "status": "published",
  "submittedAt": "timestamp"
}
```

Indexes:

- `fabricatorId + status + submittedAt desc`
- `homeownerId + fabricatorId + projectId`

## Review aggregate documents

Recommended separate aggregates:

- `fabricator_review_aggregates/{fabricatorId}`

Example:

```json
{
  "fabricatorId": "uid_123",
  "homeowner": {
    "averageRating": 4.8,
    "reviewCount": 31,
    "ratingBreakdown": {
      "1": 0,
      "2": 1,
      "3": 2,
      "4": 7,
      "5": 21
    }
  },
  "public": {
    "averageRating": 4.2,
    "reviewCount": 57,
    "ratingBreakdown": {
      "1": 3,
      "2": 4,
      "3": 7,
      "4": 18,
      "5": 25
    }
  },
  "updatedAt": "timestamp"
}
```

This should be backend-owned, not maintained by client reads.

## Public review feature flags

Recommended collection:

- `system_flags/public_reviews`

Example:

```json
{
  "enabled": true,
  "defaultDailyCap": 25,
  "defaultPublishMode": "pending",
  "allowAnonymous": true,
  "rolloutMode": "selected_or_global"
}
```

Per-fabricator override collection:

- `fabricator_review_settings/{fabricatorId}`

Example:

```json
{
  "publicReviewsEnabled": true,
  "maxPublicReviewsPerDay": 10,
  "publishMode": "pending",
  "allowlistEnabled": false,
  "notes": "Temporary campaign rollout",
  "updatedAt": "timestamp"
}
```

## Daily Cap Logic

The product requirement is not only to throttle the reviewer, but also to cap how many public reviews a fabricator can receive in one day.

This must be enforced server-side.

Recommended rule:

- Before accepting a new public review:
  - load global settings
  - load per-fabricator override
  - resolve effective cap
  - count or maintain a daily counter for that fabricator
  - reject submission once the cap is reached

Recommended response to user:

- `Public reviews are temporarily full for today. Please try again tomorrow.`

Recommended implementation:

- keep a per-day counter document:
  - `fabricator_public_review_daily_counters/{fabricatorId_YYYYMMDD}`

Example:

```json
{
  "fabricatorId": "uid_123",
  "dateKey": "2026-07-15",
  "count": 7,
  "cap": 10,
  "updatedAt": "timestamp"
}
```

## Abuse Prevention

Public reviews by anyone require controls from day one.

Minimum controls:

- IP hash tracking
- device or browser fingerprint
- phone or email verification optional for later phase
- duplicate review heuristics
- profanity filter
- rate limit by IP and fingerprint
- rate limit by fabricator per day
- moderation queue
- one-click hide in office suite

Recommended duplicate heuristics:

- same fabricator + same text hash
- same fabricator + same IP hash within short window
- same fabricator + same contact hash within 30 days

## Deep Link Design

## Canonical shared URL

- `https://getestimates.pk/profile/fabricator/{slug}`

## App deep link behavior

When the shared URL opens on a phone:

- If homeowner app is installed:
  - open homeowner app fabricator public profile screen
- If app is not installed:
  - open website page

The website should still remain the canonical `Write Public Review` surface in phase 1.

## In-app actions

Inside homeowner app:

- `Write Public Review`
  - open in-app browser or external browser to the same website profile page with `?intent=public-review`

- `Write Homeowner Review`
  - navigate to in-app homeowner review form only if eligible

Example:

- `https://getestimates.pk/profile/fabricator/xyz?intent=public-review`

## Share Profile

Wherever `Share Profile` appears, it should share:

- the web URL
- not an app-only route

Reason:

- it works for web, WhatsApp, SMS, browser, and app deep link routing

## Page Composition

The user asked that the website use the same public-profile UI pattern when shared. That means the public profile should be treated as a reusable design system surface, not a one-off page.

Recommended structure:

1. Header
2. Profile hero
3. Trust summary
4. About
5. Portfolio / past projects
6. `Homeowner Reviews` card
7. `Public Reviews` card
8. CTA row

### Homeowner Reviews card

Show:

- average rating
- count
- verified badge
- breakdown
- recent review list
- `Write Homeowner Review` button if eligible

### Public Reviews card

Show:

- public average rating
- count
- note that these are public reviews
- recent review list
- `Write Public Review` button if enabled
- disabled state message if public review intake is off or full

Copy recommendation:

- `Public reviews are open feedback from profile visitors and are shown separately from verified homeowner project reviews.`

## Eligibility For Homeowner Reviews

A homeowner may submit a homeowner review only if:

- they are authenticated
- they are the homeowner party on the project
- the fabricator is linked to that project
- the project is completed or review-eligible
- they have not already submitted a homeowner review for the same project-fabricator pair

Recommended uniqueness rule:

- one homeowner review per `homeownerId + projectId + fabricatorId`

## Backend Ownership

This feature must not rely on client-only aggregate syncing.

Backend-owned responsibilities:

- publish/hide review state changes
- enforce daily caps
- enforce reviewer throttles
- maintain aggregate stats
- maintain eligibility checks for homeowner reviews
- maintain slug uniqueness and URL mapping

This is especially important because the existing public profile mirror already has a known client-side sync weakness noted in the profile audit:

- [2026-07-14-005-profile-and-public-mirror-workflow-audit.md](D:/Get-Estimates/apps/fabricator-app/docs/audit/profile/2026-07-14/2026-07-14-005-profile-and-public-mirror-workflow-audit.md)

## Security Rules Direction

Do not rely on Firestore client writes alone for public review creation if abuse controls or counters are required.

Recommended write paths:

- Public review submission:
  - website calls HTTPS function or server endpoint
- Homeowner review submission:
  - app can call HTTPS function or privileged backend path after auth validation

Firestore client direct reads are still fine for:

- published profile data
- published review lists

## Suggested API Surface

## Public endpoints

- `GET /public/fabricators/{slug}`
- `GET /public/fabricators/{slug}/reviews/public`
- `GET /public/fabricators/{slug}/reviews/homeowner`
- `POST /public/fabricators/{slug}/reviews/public`

## Authenticated homeowner endpoints

- `GET /homeowners/me/review-eligibility/fabricators/{fabricatorId}`
- `POST /homeowners/me/reviews/homeowner`

## Office endpoints

- `POST /office/reviews/public/{reviewId}/hide`
- `POST /office/reviews/public/{reviewId}/publish`
- `POST /office/reviews/public/{reviewId}/reject`
- `POST /office/fabricators/{fabricatorId}/review-settings`

## Analytics

Track at minimum:

- profile page viewed
- share profile clicked
- write public review clicked
- public review started
- public review submitted
- public review rejected by cap
- public review rejected by abuse guard
- homeowner review started
- homeowner review submitted

This will help office see whether the public review feature is helping or causing noise.

## Implementation Plan

## Phase 1: Spec and schema

- Finalize fields, route names, and office controls.
- Add shared backend contract documentation in the root Firebase repo.
- Decide canonical slug strategy.

## Phase 2: Public read model

- Add public profile read endpoint by slug.
- Add separate published review list endpoints.
- Add aggregate documents.

## Phase 3: Public review submission

- Build website review form.
- Add abuse checks and daily cap enforcement.
- Add office moderation queue.

## Phase 4: Homeowner review flow

- Add homeowner review eligibility backend.
- Add in-app homeowner review form.
- Add homeowner review card to public profile surfaces.

## Phase 5: Deep linking and sharing

- Wire `https://getestimates.pk/profile/fabricator/{slug}` into homeowner app deep links.
- Add `Share Profile` in fabricator and homeowner surfaces.
- Add `Write Public Review` website handoff from app.

## Suggested Work Breakdown By Surface

## In this repo: `apps/fabricator-app`

- Add profile sharing entry points.
- Add review visibility UI in fabricator profile.
- Add public profile data models and repositories if this app needs to consume them.
- Add analytics hooks.

## Homeowner app

- Add public fabricator profile page.
- Add deep link entry route.
- Add homeowner review submission flow.
- Add website handoff for public review writing.

## Website

- Add public profile page.
- Add public review submission form.
- Add public and homeowner review sections.
- Add app deep-link metadata and fallback behavior.

## Office suite

- Add public review moderation queue.
- Add public review feature settings.
- Add per-fabricator caps and overrides.

## Shared Firebase/backend

- Add collections, indexes, functions, rules, slug mapping, aggregates, and review endpoints.

## Open Questions

These should be resolved before implementation starts:

1. Will `Public Reviews` be published instantly or go to pending moderation first?
2. Will public reviewers need OTP, email verify, or stay low-friction in phase 1?
3. What exactly creates homeowner review eligibility:
   completed project only, accepted bid only, or either?
4. Do we want separate stars for public reviews, or text-only public reviews?
5. Will the public profile page live in an existing website app or a new route package?
6. Should office be able to reset a fabricator daily cap manually during the day?
7. Should fabricators be allowed to reply publicly to reviews in a later phase?

## Recommended Final Product Positioning

Main trust line:

- `Verified homeowner reviews from completed or linked projects`

Secondary social proof line:

- `Public profile reviews, shown separately`

This gives the business the temporary viral/public-review feature it wants without weakening the trust value of real homeowner reviews.
