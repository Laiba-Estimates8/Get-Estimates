# Get Estimates+ Store Submission Pack

Prepared 2026-09-08. Draft metadata for review; no store submission has been made.

## Identity and Release

- Display name: Get Estimates+
- Android package and iOS bundle: `app.getestimates.fb`
- Current artifact version: `1.0.829 (3)`
- Verify build-number availability in each store before uploading.
- Android artifact: `apps/fabricator-app/build/app/outputs/bundle/release/app-release.aab`
- Source release: `305ac638`

## Listing Copy

Apple subtitle: **Design and fabrication work**

Google Play short description: **Manage your professional profile, designs, estimates and project conversations.**

Full description draft:

Get Estimates+ brings Fabricator and Designer workspaces together in one app.

Fabricators can manage their professional profile, prepare estimates, explore
available bid projects and communicate about project requirements. Designers can
manage their profile, add project images and submit designs through the publishing
workflow. Browse inspiration and keep project conversations and notifications in
one place.

Report content or block users from supported conversations and stories. Account
deletion is available in profile settings, with public instructions linked below.

Some features require sign-in, verification or an eligible subscription. Available
subscription prices and billing periods are displayed by the applicable app store.
Estimates and design previews require independent professional review before use
in fabrication or construction.

Do not publish subscription availability claims until store products and receipt
verification have passed the acceptance checks.

## Public URLs

- Privacy: https://getestimates.pk/privacy-policy/
- Terms: https://getestimates.pk/terms-conditions/
- Account deletion: https://getestimates.pk/account-deletion/
- Support website: https://getestimates.pk/
- Support email shown on deletion page: hello@getestimates.pk

Privacy, terms and deletion URLs returned HTTP 200 on 2026-09-08.

## Reviewer Instructions Draft

1. Open the app and select Fabricator or Designer.
2. Browse the available guest content, then sign in using the review account supplied
   securely in the store's review-access fields.
3. For Fabricator, inspect profile, estimates, available bids and conversations.
4. For Designer, inspect profile and project-image upload/publishing workflow.
5. Open a supported conversation or story to inspect report/block controls.
6. Open Profile settings to inspect legal links and account deletion.
7. Use the configured store sandbox to inspect subscription purchase and restore.

Review accounts for both roles, reliable OTP access, sample conversations, sample
projects and subscription products must be provisioned before submission. Do not
paste customer credentials or real private designs into reviewer material.

## Screenshot Capture List

Capture from the final binary using non-confidential test data:

- Role selection and Fabricator dashboard.
- Fabricator estimate entry and result.
- Available project/bid details.
- Designer dashboard and project gallery.
- Designer project upload with valid test images.
- Project conversation, with personal details removed.
- Profile and verified subscription screen only after sandbox acceptance.

Screenshots are pending a runnable authenticated test device. Do not use mockups as
evidence that an unverified feature works.

## Store Fields Requiring Account Access

| Field | Required input |
| --- | --- |
| Apple numeric app ID | App Store Connect > App Information > Apple ID |
| Distribution signing | Apple Distribution identity and matching profile for team Z22AC4CUSG |
| Play publishing | Console app access and authorized API service account |
| Subscription products | Six IDs in `fabricator-store-billing-setup.md`, store-approved prices/durations |
| Review access | Test accounts for Fabricator and Designer with working login |
| Age/content rating | Complete console questionnaire using actual UGC behavior |
| Privacy/Data safety | Confirm production SDK collection and retention before answering |
| Countries and rollout | Owner-selected availability and release track |
| WhatChimp | Actual API token and matching provider webhook secret, entered securely |

## Release Status

Repository tests and builds passed in the preceding audit. Hosting, Firestore rules
and ten selected Functions were deployed. That does not establish end-to-end store
billing readiness. Production Apple verification still uses app ID `0`; live Google
API access and store products have not been verified. Renewal/refund reconciliation
and physical-device acceptance remain required evidence, with no owner risk
acceptance recorded.
