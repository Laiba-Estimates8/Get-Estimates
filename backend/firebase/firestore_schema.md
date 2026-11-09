# Firestore Schema

## Office Suite invoices (deployed 2026-11-07)

Adds server-owned sequential invoice snapshots, payment/cancellation events and a global counter.
The November 8 release adds optional immutable quotation PDF chunks and fixed company issuer and bank snapshots for new invoices.
See [invoice contract v1](office-invoices.md) for fields, roles, queries, idempotency and retention.

## Homeowner Layout Planning (2026-10-09; Rules Deployed)

`layout_plan_requests` adds owner-private briefs, immutable version/response
subcollections, and protected reference/delivery files. See
[layout planning contract](layout-plans.md) for validation, statuses, staff delivery,
idempotent submission and deployment prerequisites.

## Designer KYC Upload Leases (Not Deployed)

New opt-in uploads use the durable `designer_kyc_upload_leases` ledger and atomic
verification attachment. See [Designer KYC lease contract](designer_kyc_upload_leases.md)
for fields, indexes, race handling, retention and compatibility. Legacy credentials
without leases remain outside orphan cleanup.

## Professional Workflow Integrity (2026-09-04)

This section supersedes the affected owner-write and review behavior described
in the September 3 professional repair below. The backend/web contract was deployed
on September 4; updated mobile builds still require distribution.

- `architect_public_profiles/{uid}` is a full server-authored allow-listed projection. Public readers require `verificationStatus == approved`, `profileComplete == true` and `accountStatus == approved`. The directory applies all three filters before its limit; the root composite index includes account status. The previous two-field index is retained for rollback safety, not as an access-policy exception.
- Root user photo fields are authoritative, including an explicit empty string for removal. A missing user removes the projection rather than recreating a phantom profile. Fabricator slugs remain stable.
- `users/{uid}.architectWorkspace.revision` is an integer concurrency token. Project-array writes must advance it by one; clients compare the stored revision transactionally and preserve local pending snapshots on conflict. Identity completion writes one nested map atomically.
- `architect_verification/{uid}` uses integer `submissionRevision` starting at 1. Owners may submit a replacement only from rejected/not_submitted, advance the revision, and reset review state to pending. Pending and approved evidence is not owner-editable. Credential references use Storage paths, not public download URLs.
- Office review checks pending status, submission revision and credential path in a transaction. `reviewedSubmissionRevision` and `reviewedCredentialStoragePath` identify the reviewed evidence; user status and notification are written in the same transaction. The public profile is updated by shared projection Functions.
- `product_drafts/{id}` and legacy `drafts/{id}` retain an approved owner record containing `publishedProductId`, `publishedAt`, `reviewedAt` and `reviewedByUid`. New products use deterministic `draft_{sourceCollection}_{sourceDocId}` IDs with `sourceDraftId` and `sourceDraftCollection`. Publication is transactional and replay-safe. Owners cannot alter approval or edit/delete a published source record.
- Fabricator public-thread participant IDs are immutable and creation binds the deterministic thread ID to both participants. Client hard deletion of Designer inquiry parents is denied to prevent history exposure through parent recreation. Reply authorization requires an approved/unrestricted professional account as well as the applicable entitlement.
- `users.purchasedAssetStrings` is server-owned. Client sync jobs cannot grant purchases. New professional creation dates are server-time constrained; initial Fabricator trial dates derive from Firebase Auth metadata, not editable Firestore fields.
- Payment approval revalidates the referenced Storage proof and owner/operation metadata before entitlement activation. Existing incompatible requests require manual reconciliation.
- Scheduled account deletion covers private Designer verification, subscriptions, inquiries/messages, owned product drafts and private credential/portfolio/project assets. Published/paid design media is intentionally retained until commercial retention/anonymization policy is resolved.

The profile migration scans identity, verification and projection collections.
Dry run invokes the actual builders without writes and reports changed field
names with redacted identifiers. Historical deleted-draft ownership recovery,
entitlement reconciliation and device acceptance remain separate rollout gates.

## Professional Profile And Workspace Repair (2026-09-03)

- `users/{uid}.contactEmail` is editable contact data, distinct from protected authentication/office `email`. Owners can update `about`; neither field grants a role.
- Designer workspace edits are limited to documented identity, specialty, rates, portfolio, project and design fields in `architectWorkspace`. Approval and entitlement fields remain protected. Project arrays retain their existing owner-scoped storage contract.
- `architect_public_profiles/{uid}` keeps legacy collection and role identifiers. User-facing role is Designer. Office review and server projection synchronize approval and safe profile fields. Owner edits cannot change approval or account status. The directory requires approval and profile completion.
- Designer status triggers read `architect_verification` and `users` transactionally. Restricted/deleted accounts are not approved public profiles. Fabricator projection likewise requires an existing, unrestricted user as well as approval.
- Homeowner authorization recognizes the OTP service's `homeOwner` secondary role without granting staff capabilities. Marketplace creates require matching owner, title, scope, city, estimate payload, Live status and future expiry within eight days. Server-derived taxonomy remains protected.
- New Fabricator contact threads may be observed as empty using their existing deterministic owner-prefixed ID. First-message creation uses the post-batch parent for participant authorization. Existing histories and Designer inquiry IDs are unchanged.
- Deployment must include root rules and projection Functions, followed by profile backfill and updated Office/mobile clients. No new indexes or Storage paths are required by this repair.

## Carousel Thumbnail Readiness (2026-09-03)

`inspiration_feed` now includes server-owned `carouselThumbnailReady` and
`carouselThumbnail` fields. The latter contains `url`, `storagePath`, `width`,
`height`, `byteSize`, and `contentVersion` for a verified, generated WebP derivative.
`listInspirationFeed` schema 3 filters readiness before counting or paginating.
Source product/gallery documents and their original image fields are unchanged.
See `migrations/2026-09-03-carousel-thumbnails.md` for full rollout details.

September 10 repair restored this contract in the deployed feed API and sync
triggers. Generation runs outside Firestore transactions; the resulting metadata
is attached only if source and feed versions still match. A missing-only repair
restored 113 derivatives; 17 records without usable sources remain not ready.

This document describes the current shared Firestore contract exposed by the root [firestore.rules](/E:/Get-Estimates/firestore.rules).

## Coverage Notes

- Source of truth for access is the root Firestore rules file.
- This schema document is the readable contract layer above the rules.
- Status meanings:
  - `stable`: active shared contract expected to remain
  - `legacy`: still live but should be treated carefully
  - `transitional`: active during migration or dual-flow periods
  - `app-private`: technically shared backend, but effectively owned by one app lane
- Rule ownership meanings:
  - `direct`: explicit `match` rule exists at this path
  - `nested`: path is governed by a parent collection rule plus explicit nested path
  - `fallback-deny`: only accessible if another explicit rule matches first

## Identity And Access

| Path | Business Area | Apps | Status | Rule Ownership | Indexed | Identity / Ownership |
| --- | --- | --- | --- | --- | --- | --- |
| `users/{uid}` | Identity, profile, role lookup | homeowner, fabricator, admin-panel, office_suite, website | stable | direct | no dedicated composite index | Firebase Auth `uid`; role and roles array drive shared authorization |
| `app_config/{docId}` | Shared runtime configuration | admin-panel, office_suite, website, apps with remote config reads | stable | direct | no | Admin-managed config document ids |
| `app_config/material_pricing` | Shared estimate pricing for Windows and area-based estimate categories | homeowner, admin-panel | stable | direct | no | Admin-managed singleton; public client reads |
| `categories/{categoryId}` | Shared product/category taxonomy | homeowner, fabricator, admin-panel | stable | direct | no | Shared category id |
| `products/{productId}` | Product catalog | homeowner, fabricator, admin-panel | stable | direct | no | Shared product id |
| `product_drafts/{draftId}` | Admin-side product drafting and recoverable Trash | admin-panel | transitional | direct | no | Draft id; elevated roles only; `status` is `draft` or `trash` |

Important fields:

- `users`: `role`, `roles`, app-facing profile fields, admin flags
- During Fabricator or Designer WhatsApp signup, an authenticated owner may
  create a new professional identity with one `fabricator` or `architect`
  membership, or add exactly one of those memberships to the existing
  `roles[]` list without replacing its established primary `role`. Client
  signup cannot grant office/admin roles or write an approved status.
- Designer identity uses canonical owner-managed `users/{uid}.fullName`,
  `users/{uid}.name`, and `users/{uid}.city`. For backward compatibility,
  authenticated members of the internal `architect` role may mirror only
  `profileName`, `profileLocation`, `profileRole`, and `updatedAt` inside
  `users/{uid}.architectWorkspace`; other workspace mutations are not granted
  by this identity-specific rule.
- `product_drafts`: `status`; trashed rows also carry `previousStatus` and server timestamps in `trashedAt` and `updatedAt`. Restoring removes Trash metadata and returns the row to `draft`.
- `app_config`: app-level config fragments. `material_pricing` includes
  `meshSlidingPkrSqft` and `meshZigzagHingedPkrSqft` as PKR-per-square-foot
  rates for Sliding Mesh and Open Hinged Zigzag Fly Mesh respectively, plus
  `georgianBarPkrSqft` as the PKR-per-square-foot Aluminum-window add-on when
  Georgian Bar is enabled, plus
  `lines[]` entries for `main_gates.default`, `railings.default`,
  `safety_grills.default`, `railings_grills.default` (legacy fallback),
  `ceilings.default`, and `wardrobe_panels.aluminum`.
- `categories` and `products`: catalog metadata consumed by estimate and gallery flows

## Public Intake And Marketing

| Path | Business Area | Apps | Status | Rule Ownership | Indexed | Identity / Ownership |
| --- | --- | --- | --- | --- | --- | --- |
| `blog_posts/{postId}` | Public website blog publishing | website, admin-panel | stable | direct | no | Blog slug/id; public read only when published, elevated draft/write access |
| `blogsdrafts/{draftId}` | Imported website blog draft source | admin-panel | transitional | direct | no | Draft source id; elevated read-only access |
| `contact_submissions/{submissionId}` | Public website/contact capture | website, admin-panel | stable | direct | no | Submission id |
| `newsletter_subscribers/{subscriberId}` | Marketing subscriber capture | website, admin-panel | stable | direct | no | Subscriber id or email-derived id |

Important fields:

- `blog_posts`: title, slug, status, topic, excerpt, body, media, publish metadata
- `blogsdrafts`: imported draft payloads normalized by the admin Blog Manager before publishing
- `contact_submissions`: contact details, message body, acquisition source
- `newsletter_subscribers`: subscription identity and timestamps

## Inspiration, Design, And Catalog Discovery

| Path | Business Area | Apps | Status | Rule Ownership | Indexed | Identity / Ownership |
| --- | --- | --- | --- | --- | --- | --- |
| `inspiration_gallery/{itemId}` | Shared gallery and inspiration catalog | homeowner, fabricator, admin-panel, website | stable | direct | yes | Gallery item id; public read, elevated write |
| `inspiration_feed/{canonicalId}` | Lightweight deduplicated inspiration cards, role visibility, derivative media metadata, and pagination metadata | homeowner, fabricator, designer | additive v2 | server-only callable | yes | `gallery_<id>` preferred over `product_<id>` for linked records; indexed cursor reads only |

Important fields:

- visibility and target-app metadata
- category and status
- `inspiration_feed` is maintained by source write triggers and read through
  `listInspirationFeed`. It contains 400x400 WebP tile metadata, 960x640 WebP
  carousel previews, role visibility, and lightweight card metadata only; original
  image URLs are fallback/detail metadata and must not be eagerly decoded.
- `listInspirationFeed` accepts a typed Homeowner, Fabricator, or Designer
  `surface`, `pageSize` (maximum 10), and opaque `cursor`; filtering remains in
  the full catalog repository. It returns `items`, `totalCount`, `nextCursor`,
  and `hasMore`.
- `categoryTags`: admin-selected website display chips
- `searchKeywords`: search-only discovery phrases that must not render as chips
- `tags`: legacy routing and compatibility metadata during migration
- product/gallery media references
- updated and created timestamps
- Main Gate product pricing may include `materialPricesByPillar.with_ms_pillar` and
  `materialPricesByPillar.without_ms_pillar` as PKR/SFT rates, plus
  `materialPricesByPillar.automatic` as a fixed PKR automation add-on applied once
  when Automatic Gate is selected. The legacy `materialPricePerSqft` field remains
  a per-SFT fallback and must not be populated from the fixed automation value.

Homeowner catalog routing uses a direct main-category `categoryId` as its
primary identity. New writes must not store grouped parent IDs or labels such
as `doors_gate` / Doors & Gate, `railings_grills` / Railings & Grills, or
Wardrobe & Panels. Those values are read-only legacy compatibility inputs.

| Homeowner category | Required `categoryId` | Optional filter `subCategoryId` |
| --- | --- | --- |
| Main Gates | `main_gate` | empty |
| Entrance Doors | `entrance_door` | empty |
| Room Doors | `room_door` | empty |
| Windows | `windows` | Window type |
| Railings | `railings` | empty |
| Safety Grills | `safety_grills` | empty |
| Kitchen Cabinets | `kitchen_cabinets` | empty |
| Clothing Wardrobe | `clothing_wardrobe` | empty |
| Wardrobe Panels | `wardrobe_panels` | empty |
| Space Designer | `space_designer` | Room |
| Ceilings | `ceilings` | Room |
| Architecture | `architecture` | Plot size |

The following tags are the canonical cross-app filter contract written by
Admin and consumed by Homeowner:

| Homeowner category | Canonical tag |
| --- | --- |
| Main Gates | `home_category:main_gate` |
| Entrance Doors | `home_category:entrance_door` |
| Room Doors | `home_category:room_door` |
| Windows | `home_category:windows` |
| Railings | `home_category:railings` |
| Safety Grills | `home_category:safety_grills` |
| Kitchen Cabinets | `home_category:kitchen_cabinets` |
| Clothing Wardrobe | `home_category:clothing_wardrobe` |
| Wardrobe Panels | `home_category:wardrobe_panels` |
| Space Designer | `home_category:space_designer` |
| Ceilings | `home_category:ceilings` |

Windows, Space Designer, and Ceilings require their canonical `home_category:*`
tag and also use namespaced filter tags. Architecture uses its namespaced plot
filter without a canonical category tag. These filters are `window_type:*`, `window_panels:*`,
`georgian_bar:*`, `georgian_bar_design:*`, `window_mesh:*`,
`window_fly_mesh:*`, `space_room:*`, `ceiling_room:*`, and `exterior_plot:*`.
Grouped parent tags, `wardrobe_subcat:*`, `wardrobe_flow:*`, and
`railings_line:*` must not be written by current publishers. Legacy records
containing them remain readable during migration.

### Inspiration Gallery visible-tag vocabulary

`categoryTags` is the shared visible-tag list selected in Admin and consumed
unchanged by the Website, Homeowner app, and Fabricator app. `displayTags` is a
read-only compatibility fallback. `searchKeywords` participates in discovery
but must never be rendered as a visible chip.

The maintained vocabulary follows the supplied `tags.docx`. Railings and
Safety Grills additionally use these approved lists:

- Railings: `Modern Railing`, `Minimalist Railing`, `MS Railing`,
  `Wrought Iron Railing`, `Staircase Design`, `Terrace Railing`,
  `Balcony Railing`, `Glass Stair Railing`, `Glass Terrace Railing`,
  `Glass Railing`, `CNC`.
- Safety Grills: `Safety Grill`, `Window Grill`, `Iron Grill`, `Metal Grill`,
  `Modern Grill`, `Safety Grill Design`, `Window Safety Grill`,
  `Safety Grill Pakistan`, `CNC Safety Grill`, `Wrought Iron Grill`.

The legacy category inputs `grill` and `grills` always canonicalize to
`safety_grills`; they must never resolve to the Railings category.

Required indexes:

- `inspiration_gallery(category, createdAt desc)`
- `inspiration_gallery(status, updatedAt desc)`
- `inspiration_feed(status, updatedAt desc)`

## Bids, Projects, Responses, And Vendor Chat

| Path | Business Area | Apps | Status | Rule Ownership | Indexed | Identity / Ownership |
| --- | --- | --- | --- | --- | --- | --- |
| `bids/{bidId}` | Legacy top-level bid records | homeowner, admin-panel | legacy | direct | yes | Bid id; customer/vendor-scoped access |
| `bid_projects/{projectId}` | Shared bid opportunity/project | homeowner, fabricator, admin-panel | stable | direct | yes | Project id; homeowner-owned project with admin/owner visibility plus signed-in fabricator listing access |
| `bid_projects/{projectId}/responses/{responseId}` | Fabricator responses to bid projects | fabricator, homeowner, admin-panel | stable | nested | yes | Response id; `vendorId` ownership |
| `bid_projects/{projectId}/vendor_chats/{vendorId}` | Bid chat thread root | homeowner, fabricator, admin-panel | stable | nested | no direct composite index | Vendor id under project |
| `bid_projects/{projectId}/vendor_chats/{vendorId}/messages/{messageId}` | Bid chat messages | homeowner, fabricator, admin-panel | stable | nested | no | Message id; sender-bound writes |

Important fields:

- `bids`: `customerId`, `vendorId`, `status`, `createdAt`
- `bid_projects`: `homeownerId`, `designId`, `homeownerCity`, `homeownerCityNormalized`, category and project context; `estimatePayload` carries immutable posted dimensions, selections, pricing source/rate, and `budgetPkr`
- `responses`: `vendorId`, bid amount/state, timestamps
- `messages`: `senderId`, `text`, `messageType`, optional image payload metadata

Required indexes:

- `bids(customerId, status, createdAt desc)`
- `bids(vendorId, status, createdAt desc)`
- `bid_projects(homeownerId, createdAt desc)`
- `bid_projects(homeownerId, designId)`
- `bid_projects(homeownerCityNormalized, createdAt desc)`
- `responses(vendorId, createdAt desc)` as collection group

Collection-group access note:

- fabricator submitted-bid reads over `responses` are owner-only and require `vendorId == request.auth.uid`
- fabricator bid-chat summary reads over `vendor_chats` are owner-only and require both the document id and stored `vendorId` to match `request.auth.uid`

Marketplace listing note:

- `bid_projects` collection listing is signed-in compatible for marketplace discovery, while direct single-project reads still require both city and trade compatibility
- fabricator marketplace discovery may also be served by the shared callable `listFabricatorOpenBidProjects`, which applies the same city, trade, open-status, and no-existing-response filters server-side for the fabricator app feed

## Fabricator Account, Verification, And Projects

| Path | Business Area | Apps | Status | Rule Ownership | Indexed | Identity / Ownership |
| --- | --- | --- | --- | --- | --- | --- |
| `vetting_requests/{requestId}` | Vetting intake | office_suite, admin-panel, fabricator | transitional | direct | no | Created by requester uid or elevated staff |
| `fabricators/{fabricatorId}` | Fabricator account profile | fabricator, admin-panel, office_suite, homeowner indirect reads, website public profile | stable | direct | no | Fabricator uid or canonical account id; anonymous website reads only when `publicProfileEnabled == true` |
| `fabricators_verification/{verificationId}` | Fabricator verification/KYC | fabricator, admin-panel, office_suite | stable | direct | no | Verification doc keyed to fabricator identity |
| `fabricators/{fabricatorId}/past_projects/{projectId}` | Fabricator profile showcase past projects | fabricator, admin-panel, office_suite, website public profile | stable | nested | no initial composite index required | Fabricator-owned profile project id under the parent fabricator uid; anonymous website reads only when `isPublishedOnProfile == true` |
| `fabricators/{fabricatorId}/projects/{projectId}` | Fabricator internal project records | fabricator, admin-panel, office_suite | transitional | direct | no | Fabricator-scoped project id |
| `fabricator_public_reviews/{reviewId}` | Public profile reviews | website, homeowner, fabricator, office_suite moderation | transitional | direct | yes | Review id; published entries are publicly readable |
| `fabricator_homeowner_reviews/{reviewId}` | Verified homeowner project reviews | homeowner, fabricator, website, office_suite moderation | transitional | direct | yes | Review id linked to `homeownerId` and `fabricatorId` |
| `fabricator_subscriptions/{subscriptionId}` | Fabricator subscription state | fabricator, office_suite, admin-panel | stable | direct | no | Subscription doc keyed to fabricator uid |
| `fabricator_subscription_payment_requests/{requestId}` | Manual payment proof requests | fabricator, office_suite, admin-panel | stable | direct | yes | Request id scoped to `ownerUid` and `fabricatorId` |

Important fields:

- fabricator profile and directory fields
- public website profile fields: `slug`, `shareUrl`, `publicProfileEnabled`, review settings, and aggregate review stats
- verification submission state and supporting metadata
- `past_projects`: `ownerUid`, `title`, `summary`, `description`, `locationLabel`, `startedOn`, `completedOn`, `priceLabel`, `displayOrder`, `tags`, `coverImagePath`, `imagePaths`, `imageCount`, `isPublishedOnProfile`
- `fabricator_public_reviews`: `fabricatorId`, `fabricatorSlug`, `displayName`, `reviewText`, `rating`, `city`, `status`, `source`, `submittedAt`
- `fabricator_homeowner_reviews`: homeowner reviewer identity, project title, verified rating fields, `status`, `submittedAt`
- `fabricator_subscriptions`: plan state, entitlement flags, trial and billing dates, cancel-at-period-end markers
- `fabricator_subscription_payment_requests`: `ownerUid`, `fabricatorId`, plan metadata, payment-proof asset paths and review status fields
- internal fabricator project/KYC artifacts

Past-project access note:

- signed-in fabricators can read, create, update, reorder, and delete only their own `past_projects` documents under their own `fabricators/{uid}` path
- admin/support and designated office oversight roles retain elevated visibility and management access for support or moderation use
- anonymous website visitors can only read profile showcase projects that are explicitly published with `isPublishedOnProfile == true`

Public review note:

- `fabricator_public_reviews` is publicly readable only for `published` entries
- anonymous website intake is handled by `submitFabricatorPublicReview`, which validates the public profile and writes the review plus daily/aggregate counters atomically
- direct client review creation requires an authenticated user; moderation remains elevated
- `fabricator_homeowner_reviews` also become publicly readable only after publication so verified project feedback can render separately on profile pages

Subscription note:

- `fabricator_subscriptions/{uid}` is owner-readable and owner-updatable for self-service subscription controls
- `fabricator_subscription_payment_requests` is owner-scoped for reads and writes, with office/admin review access

## Support, Messaging, And Notifications

| Path | Business Area | Apps | Status | Rule Ownership | Indexed | Identity / Ownership |
| --- | --- | --- | --- | --- | --- | --- |
| `support_threads/{threadId}` | Cross-app support thread root | homeowner, fabricator, admin-panel, website, office_suite | stable | direct | yes | Participant-scoped thread id |
| `support_threads/{threadId}/messages/{messageId}` | Support thread messages | homeowner, fabricator, admin-panel, website, office_suite | stable | nested | no | Message id, participant-bound sender |
| `support_threads/{threadId}/internal_notes/{noteId}` | Support Desk-only notes | office_suite | stable | nested | no | Authenticated support staff; never customer-readable |
| `support_message_operations/{operationId}` | Idempotency and audit records for Office Suite direct sends and WhatChimp conversation mirroring | functions, office_suite indirect | stable | server-only | no | Firebase Admin SDK only |
| `support_provider_destinations/{threadId}` | Private provider delivery destination for a mirrored support thread | functions | stable | server-only | no | Firebase Admin SDK only; never exposed to Office Suite clients |
| `support_message_templates/{templateName}` | Approved WhatsApp template registry for out-of-window Support Desk replies | functions, office_suite | stable | direct | no | Support staff read; administrators write; server revalidates status before delivery |
| `saved_estimates/{docId}` | User-saved estimate records | homeowner, fabricator | stable | direct | yes | User-owned saved estimate doc |
| `notifications/{notificationId}` | Shared user notification feed | homeowner, fabricator, office_suite, admin-panel indirect ops | stable | direct | yes | Target-user notification doc with legacy `userId` compatibility |
| `password_reset_sms_requests/{requestId}` | Password reset SMS workflow | homeowner, fabricator | app-private | direct | no | Request id tied to auth workflow |

Important fields:

- `support_threads`: `participants`, `requesterRole`, provider-scoped subject and identity, status, timestamps. Optional Office Suite routing metadata includes `assignedTo`, `assignedToName`, `assignedAt`, `handlingMode`, `botReplyEnabled`, `aiReplyEnabled`, `unreadCount`, `labels`, `followUpAt`, `lastCustomerMessageAt`, `sessionExpiresAt`, `firstResponseAt`, `resolvedAt`, `lastDeliveryStatus`, `lastOutboundTransport`, and the deliberately opt-in `officeSuiteDirectSendEnabled`. Office Suite identifies recipients by thread and never reads or submits customer phone fields. Provider support thread ids use `fabricator_support_{uid}` or `architect_support_{uid}`. Website and homeowner WhatsApp handoffs also store `handoffReference`, `handoffStatus`, `sourceChannel`, `whatsappHandoffRequestedAt`, and `transcriptSharedAt`; customer contact values remain backend-only routing data.
- `support_message_templates`: `name`, `displayName`, `languageCode`, `status`, and optional provider metadata. Only `status = approved` templates can pass the direct-send callable when the WhatsApp service window is closed.
- Direct WhatChimp webhook conversations use `whatchimp_{contactKey}` thread ids. `providerContactKey` is an HMAC-derived opaque identity. The signed Firebase ingress stores a normalized delivery number only in `support_provider_destinations/{threadId}`; Office Suite clients cannot read that server-only path and continue operating by thread id. Each webhook writes deterministic `in_{eventId}` and `bot_{eventId}` messages and a server-only operation record so retries cannot duplicate the transcript or unread count.
- Website transcript messages use deterministic `website_transcript_NNN` ids so repeat handoff clicks refresh the same transcript instead of duplicating it. Homeowner AI messages remain in `homeowner_support_{uid}/messages`, allowing the support desk to read the conversation before replying on WhatsApp.
- Chat sessions now store a stable `chatId` and `supportTicketId`. Optional `customerProfileJson`, `customerContext`, and `customerContextJson` preserve known customer details for the next chat and the support desk. Assistant messages may carry `responseKind`, `responseTitle`, `responseSubtitle`, `responseItems`, `responseActions`, `responseMode`, `chatId`, and `ticketId` so cards and buttons can be reconstructed from history.
- Post-support feedback is stored on the same thread through `supportResolvedByCustomer`, `supportRating`, `supportFeedbackComment`, and `supportFeedbackAt`; feedback messages use `messageType = support_feedback`. No separate public ticket collection is introduced.
- `saved_estimates`: `userId`, estimate payload, update timestamps
- `notifications`: `targetUserId`, read state, type, destination context

Notification write note:

- end users can read and write notification documents that target their own uid through `targetUserId` or legacy `userId`
- homeowner mark-read flows rely on that direct owner-write contract

Required indexes:

- `support_threads(participants array-contains, updatedAt desc)`
- `saved_estimates(userId, updatedAt desc)`
- `notifications(targetUserId, isRead)`

## QR, Social, And Operations Tracking

| Path | Business Area | Apps | Status | Rule Ownership | Indexed | Identity / Ownership |
| --- | --- | --- | --- | --- | --- | --- |
| `social_media_tracking/{entryId}` | QR/social auth and scan tracking | website, admin-panel | app-private | direct | no | Event id |
| `qr/{entryId}` | QR auth/event records | website, admin-panel | app-private | direct | no | Entry id |
| `qr_portal/{entryId}` | QR portal records | website, admin-panel | app-private | direct | no | Portal event id |
| `qr_users/{userId}` | QR user root | website, admin-panel | app-private | direct | no | User id |
| `qr_users/{userId}/scans/{scanId}` | QR scan events | website, admin-panel | app-private | nested | no | User-scoped scan id |
| `social_calendar_designs/{designId}` | Social calendar assets | admin-panel | app-private | direct | no | Design id |
| `social_daily_platform_links/{dateKey}` | Legacy daily social link planner | admin-panel | legacy; public read/create/update | direct | no | Day key |
| `social_content_planner_days/{dateKey}` | Current social planner data | admin-panel | stable | direct | no | Day key |
| `social_reporter_weekly/{uid}/weeks/{weekKey}` | Weekly reporter compliance | admin-panel, office_suite support | stable; public read/create/update | nested | no | User and week key |
| `social_reporter_monthly/{uid}/months/{monthKey}` | Monthly reporter compliance | admin-panel, office_suite support | stable; public read/create/update | nested | no | User and month key |
| `social_reporter_settings/{uid}` | Reporter settings | admin-panel | stable | direct | no | User id |
| `system_settings/{docId}` | Shared system settings | admin-panel, office_suite | stable | direct | no | Settings doc id |
| `api_integrations/{docId}` | Integration configuration | admin-panel, office_suite | stable | direct | no | Integration id |

### Social Content Planner Day Shape

`social_content_planner_days/{dateKey}` stores a day-level `contentType` for the calendar dropdown. Supported day-level values are `videos`, `reels`, `statics`, `day_off`, `event`, and `custom`; when `contentType` is `custom`, `customContentText` stores the reporter-entered label. The document also stores `sections.videos`, `sections.reels`, and `sections.statics`. Each section can include legacy slot-one fields (`imageUrl`, `imagePath`, `ideaText`) plus `submissions[]`, where each item stores one planned content submission with `imageUrls`, `imagePaths`, and `ideaText`. Edited idea submissions can include `editedAt`, `editedByUid`, `editedByName`, and `editCount` so admins can identify changed reporter ideas. Legacy single-image fields (`imageUrl`, `imagePath`) remain supported as first-image fallbacks. Planner day reads, creates, and updates are intentionally open at the rules layer so the admin-panel reporter/admin workflow is not blocked by delayed custom role claims; delete remains restricted to admin/support users.

`social_daily_platform_links`, `social_reporter_weekly`, and `social_reporter_monthly` also allow read/create/update at the rules layer for the Social Media Tracking reporter workflow so legacy checklist and PDF submission paths are not blocked by delayed custom role claims. Deletes remain restricted to admin/support users.

## Office Suite Operations

| Path | Business Area | Apps | Status | Rule Ownership | Indexed | Identity / Ownership |
| --- | --- | --- | --- | --- | --- | --- |
| `chat_threads/{threadId}` | Office peer messaging | office_suite | stable | direct | yes | Participant thread id |
| `chat_threads/{threadId}/messages/{messageId}` | Office peer messages | office_suite | stable | nested | no | Message id |
| `hr_threads/{threadId}` | HR request threads | office_suite | stable | direct | no | Request thread id |
| `hr_threads/{threadId}/messages/{messageId}` | HR thread messages | office_suite | stable | nested | no | Message id |
| `leads/{leadId}` | Leads management | office_suite | stable | direct | no | Lead id |
| `tasks/{taskId}` | Task management | office_suite | stable | direct | no | Task id |
| `reports/{reportId}` | Reports | office_suite | stable | direct | no | Report id |
| `tickets/{ticketId}` | Ticketing | office_suite | stable | direct | no | Ticket id |
| `attendance/{docId}` | Attendance | office_suite | stable | direct | yes | Attendance id |
| `payroll/{docId}` | Payroll documents | office_suite | stable | direct | no | Payroll doc id |
| `salary_logs/{docId}` | Salary history | office_suite | stable | direct | yes | Salary log id |
| `finance_transactions/{docId}` | Finance operations | office_suite | stable | manual direct, invoice receipts via callable | no | Transaction id or reserved `invoice_payment_<hash>` |
| `project_receipts/{docId}` | Receipt records | office_suite | stable | direct | no | Receipt id |
| `receipt_email_queue/{docId}` | Receipt email queue | office_suite | stable | direct | no | Queue doc id |
| `monthly_employee_report_deliveries/{month_userId}` | Monthly salary/attendance PDF email audit | office_suite, backend | stable | server-authored | no | Month plus employee UID |
| `vetting_forms/{docId}` | Vetting form records | office_suite | stable | direct | no | Form id |
| `api_connections/{docId}` | Office integration linkages | office_suite | stable | direct | no | Connection id |
| `daily_tasks/{docId}` | Employee daily tasks | office_suite | stable | direct | no | User-owned task doc |
| `office_timing/{docId}` | Office timing config | office_suite | stable | direct | no | Timing doc id |
| `bug_reports/{docId}` | Bug intake | office_suite, admin-panel | stable | direct | no | Bug id |

### Monthly employee report delivery

On the first day of each month at 09:00 `Asia/Karachi`, the shared scheduled
function emails each active Office Suite employee a PDF for the previous month.
The recipient is read from `users/{uid}.email`; profiles without a valid email
are skipped and logged. The PDF combines salary totals from `salary_logs`,
profile salary/joining data, `office_timing`, and attendance rows.

`monthly_employee_report_deliveries/{month_userId}` is a server-authored audit
record with `userId`, `employeeEmail`, `month`, `status`, sender and delivery
timestamps/error metadata. HR and elevated operators may read it; clients
cannot write delivery results.

### Attendance fine fields

`attendance/{docId}` may include these late-arrival fields in addition to the existing check-in, check-out, location, status, and break-fine fields:

| Field | Type | Meaning |
| --- | --- | --- |
| `lateArrivalMinutes` | number | Whole minutes after the 9:15 AM arrival threshold |
| `lateArrivalFineAmount` | number | Fixed late-arrival fine amount; currently PKR 450 when late |
| `lateArrivalFineReason` | string | Human-readable reason recorded with the fine |
| `fineHistory` | array | Fine events, including `late_arrival` and `break` entries |

Check-ins at or before 9:15 AM store a zero late-arrival amount. Browser-extension check-ins after 9:15 AM store PKR 450 once on the newly created daily attendance record. Break fines remain separate fields so consumers can calculate a combined total without losing the fine source.

Required indexes:

- `chat_threads(participants array-contains, threadKey)`
- `attendance(userId, checkIn)`
- `salary_logs(month, userId)`

`salary_logs/{userId_month}` may store HR-approved `salary`, `commission`,
`lateFee`, `breakFine`, `leaveFine`, and `absentDeduction` amounts. Break fines
default to `attendance.breakFineAmount` unless an authorized payroll editor
saves a `salary_logs.breakFine` override. Late-arrival fines similarly prefer
recorded `attendance.lateArrivalFineAmount` unless payroll saves an explicit
`salary_logs.lateFee` override.

Salary payment settlement is stored on the same monthly document through
`paymentStatus` (`Paid` or `Due`) and optional `paidAt`. The Office Suite labels
`Due` as `Pending`. Only CTO and Super Admin roles may create or change these
settlement fields; other authorized payroll roles retain access to salary and
deduction fields without payment-settlement authority.

## Fabricator Subscription And Public Lead Messaging

| Path | Business Area | Apps | Status | Rule Ownership | Indexed | Identity / Ownership |
| --- | --- | --- | --- | --- | --- | --- |
| `fabricator_subscriptions/{fabricatorId}` | Fabricator subscription authority | fabricator, office_suite | stable | direct | no | Fabricator uid |
| `fabricator_subscriptions/{fabricatorId}/events/{eventId}` | Subscription audit trail | office_suite, fabricator | stable | nested | no | Fabricator-scoped event id |
| `fabricator_subscription_payment_requests/{requestId}` | Manual payment proof queue | fabricator, office_suite | stable | direct | no | Deterministic request id |
| `architect_subscriptions/{architectId}` | Architect subscription authority | fabricator, office_suite | stable | direct | no | Architect uid |
| `fabricator_public_threads/{threadId}` | Homeowner to fabricator public lead chat root | homeowner, fabricator | stable | direct | no | Deterministic homeowner-fabricator thread id |
| `fabricator_public_threads/{threadId}/messages/{messageId}` | Public lead chat messages | homeowner, fabricator | stable | nested | no | Thread-scoped message id |
| `app_config/subscription_catalog` | Shared subscription plans, yearly discounts, and feature metadata | fabricator, homeowner, office_suite | stable | direct | no | Singleton config doc |
| `app_config/fabricator_subscription_payment_config` | Shared manual payment destination details | fabricator, office_suite | stable | direct | no | Singleton config doc |

Contract notes:

- `fabricator_subscriptions/{fabricatorId}` is the private authority for trial, paid period, grace, cancellation, and revocation state
- `architect_subscriptions/{architectId}` is the private authority for Architect trial, active period, grace, and revocation state; Architect owners may read their own record while CTO and Super Admin manage lifecycle changes
- `app_config/subscription_catalog` now supports both monthly and yearly Fabricator plans, with Office Suite-managed yearly discount percentages and derived yearly pricing
- mirrored public-safe entitlement fields are projected into `fabricators/{uid}` and summarized into `users/{uid}` by shared backend functions
- homeowners do not read raw private subscription records directly
- `fabricator_public_threads` allows homeowner first-message creation while fabricator reply remains rule-gated by private entitlement state

## Published Media Retention On Account Deletion

- `account_deletion_media_holds/{uid}` and its `products/{productId}` subcollection are server-only, including for Office/Admin clients.
- Account cleanup inventories all canonical `inspiration_gallery` records owned by the deleted UID before removing private data. The product snapshot retains media references and publication provenance for manual review.
- Policy: `retain_all_published_media`; status: `manual_review`. No automatic expiry or automatic release is defined.
- Canonical publications remain unchanged. Existing purchaser references are not revoked or replaced.
- Designer design storage is never blanket-deleted. When a publication or prior hold exists, legacy portfolio/project roots are also preserved conservatively until manual review; unpublished files sharing those roots can consequently remain on hold.
- KYC evidence and private profile/account data remain subject to the existing deletion flow. Failure to write an inventory prevents destructive cleanup. No new composite index is needed for the owner/document-ID query.
- Designer public `profileComplete` is derived from a non-phone display name and city, with current `users` identity fields taking priority over legacy workspace fields. Completion never grants verification approval.

## Designer Upload Receipts And Deletion Coordination

- `users/{uid}/designerProjectUploadReceipts/{operationId}` is an immutable, owner-readable retry receipt for Designer project uploads. An authenticated architect owner may create exactly `operationId`, `projectId`, `ownerUid`, and server-time `committedAt`; clients cannot update/delete receipts. The workspace transaction writes the receipt with the project so a later replay cannot recreate a deliberately deleted project. It does not grant an entitlement.
- `account_deletion_media_holds/{uid}/operator_reviews/{operationId}` records idempotent operator acknowledgements. The IAM-authorized tool checks inventory revision/fingerprint; all client access remains denied. Acknowledgement retains media and never changes canonical products or releases Storage objects.
- Scheduled deletion transactionally claims due pending users. OTP cannot cancel a claimed/expired deletion; the user processing marker survives Auth deletion failures for retry. Owner clients cannot postpone a claimed deletion deadline.
- Account deletion marks leased KYC ownership deleted but retains cleanup tombstones. Private objects are purged separately; late pending uploads remain eligible for safe cleanup.

## Office Suite Password Audit

`office_security_audit/{autoId}` is a server-only record of administrator password
changes, containing actor and employee identities, status and server timestamps,
never passwords. All client reads/writes are denied in root rules. No composite
index is required. See [password-change contract](office_password_change.md).

## Deny-By-Default Rule

### Store Notification Recovery (2026-09-10, Pending Deployment)

- `store_notification_recovery/{sha256(platform:environment:originalTransactionId)}` is server-only; all client reads/writes are denied.
- Fields: `platform`, `status` (`pending`, `resolved`, `manual_review`), `observedAt`, verified `purchase` snapshot (ISO `expiresAt`), `attempts`, `createdAt`, `lastAttemptAt`, optional `resolvedAt`.
- Only verified Apple/Play notifications can enqueue. The latest store observation replaces an older snapshot; replay does not reset attempts. No raw signed Apple payload or user credentials are logged.
- Hourly recovery reads at most 50 pending records, resolves trusted account bindings/ledger ownership and applies existing transactional ordering checks. Play state is fetched again before application. After 24 unsuccessful attempts the record is retained for manual review and an error is logged.
- Query is a single-field `status == pending` query; no composite index or Storage changes required. No TTL or automatic record/media deletion.

Any Firestore path not matched by an explicit rule is denied by:

- `match /{document=**} { allow read, write: if false; }`

That means undocumented new collections are not valid production backend contracts until:

1. root rules are updated
2. root indexes are reviewed
3. this schema document is updated
4. app compatibility is reviewed


## 2026-09-18 - WhatsApp bot v2 and operation recovery (staged rollout)

The shared bot contract adds private state/operation documents under existing server-only support_message_operations. Operation states are prepared, delivery_started, needs_review and complete. Private wa_maintenance_cursor stores bounded recovery pagination. Existing support_threads gain botFlowVersion, botService, botRequestSummary, botNeedsAttention, botOperationStatus, assignmentStatus, assignmentError, handoffReason and supportRating. Recovery audit notes use the existing internal_notes subcollection.

A 15-minute scheduled function flags interrupted or failed sends older than two minutes without resending. The role-authorized reviewWhatChimpBotOperation callable records a staff-reviewed accepted/not_sent outcome and an audit note. Completed operation message bodies, decisions, tokens and review notes are redacted after 30 days; minimal deduplication tombstones remain, unresolved operations remain intact, and conversation/attachment retention is unchanged. The job processes 200 records per invocation with a durable cursor.

Office Suite provider assignment/resolve/reopen actions mirror their successful outcome into shared thread ownership/status. Direct changes in the WhatChimp dashboard still require provider-event integration and are not automatically synchronized by this patch. No rules, indexes or Storage policy changes; existing root rules deny client access to control and destination records. See migrations/2026-09-18-001-whatchimp-bot-v2.md.

## Estimation inquiry extension (local candidate)
`leads/GE-{16 uppercase hex}` records are created in the same transaction as the final intake operation. Fields include customerName, phone, address, service, appInstalled, preferredTime, referencePhotos, conversationId, reference, sourceChannel=whatchimp, leadSource=Social media, assignedTo (Firebase UID, initially null), providerAssignedTo (provider ID, initially null), assignmentStatus, inquiryStage, legacy status, visitConfirmed, createdAt and updatedAt. Service uses the existing design/interior/architecture/estimate codes.

`inquiryStage`: New Lead → Contacted → Visit Pending → Visit Scheduled → Visit Completed → Estimate Sent. Scheduling requires an assignee and a future visitAt timestamp. Changes are audited in support_threads/{id}/internal_notes. Preferred time is free text and is not a booking.

Authenticated staff callable importWhatChimpLeadForm associates validated name/phone/site_address/app_installed/preferred_time with one explicit conversation and form ID. It refuses a different form association or a lead already saved. It is not a Meta webhook connector. updateWhatChimpLead validates stages and staff scheduling. No new client collection grants or indexes are introduced.

No deployment of this extension has occurred. Provider callback verification, exact ad/form mapping, raw location mapping and new-project lifecycle acceptance remain release gates.
