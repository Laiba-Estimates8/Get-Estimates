# Storage Schema

## September 4 Completion Notes

- Private account deletion includes `architects/credentials_leased/{uid}/`; the lease ledger and late-upload tombstones remain for safe cleanup retries. Attached/reviewed and legacy evidence is excluded from the orphan scheduler, not from the user's explicit account purge.
- Homeowner payment-proof review uses the established `hasRole('admin')` predicate. The undefined helper was corrected without granting support access; cross-user denial and admin read are covered by root emulator tests.

## Designer KYC Leased Uploads (Not Deployed)

The opt-in `architects/credentials_leased/{uid}/{leaseId}/document` prefix requires
a live pending Firestore lease and matching metadata. The legacy credentials
prefix is unchanged. See [Designer KYC lease contract](designer_kyc_upload_leases.md)
for expiry gating, permanent tombstones and generation-safe orphan cleanup.

## Immutable Professional Evidence (2026-09-04)

- `architects/credentials/{uid}/**`: authenticated owner create only for a new object, PDF or image up to 10 MB. Owner/admin reads; updates denied; deletion is admin/support only. Rejected submissions use a new path and revision rather than overwrite reviewed evidence.
- `fabricators/subscriptions/payment_proofs/{uid}/{requestId}/**`: new image objects up to 10 MB must carry matching `ownerUid` and `clientOperationId` metadata. Updates are denied. Owner deletion is allowed only before the deterministic `fabricator_subscription_payment_requests/{uid}_{requestId}` exists; authorized operational deletion remains allowed.
- Both create rules require `resource == null` explicitly. Emulator regressions cover overwrite denial, metadata mismatch and cross-user access.
- Approval Functions recheck proof existence, ownership, operation, MIME type and byte size. Existing proofs missing this metadata need manual compatibility review.
- Private Designer deletion includes credential, profile, portfolio and project prefixes. Published/paid `architect_designs` media is not blanket-deleted while catalog records may reference it.
- Failed post-upload KYC submissions may leave an unattached immutable object; scheduled orphan cleanup remains outstanding. This policy was deployed on September 4 and the live ruleset content was verified against the root file.

This document describes the shared Storage contract exposed by the root [storage.rules](/E:/Get-Estimates/storage.rules).

## Notes

- Storage rules are shared across all GetEstimates apps.
- Public read paths and elevated-write paths must be treated as shared backend surface area.
- New storage paths are not valid shared contracts until root rules and this document are updated together.

## Storage Path Catalog

| Path Pattern | Business Area | Apps | Read Access | Write Access | Status |
| --- | --- | --- | --- | --- | --- |
| `carousel_thumbnails/v1/**` | Published homepage carousel derivatives | homeowner, fabricator, designer | public | backend only | new |
| `inspiration_gallery/**` | Public gallery media | homeowner, fabricator, admin-panel, website | public | admin/support or MAG catalog staff | stable |
| `products/**` | Product media | homeowner, fabricator, admin-panel, website indirect | public | admin/support or MAG catalog staff | stable |
| `support/{uid}/**` | Support attachments | homeowner, fabricator, website, admin-panel | owner or admin/support | owner only | stable |
| `fabricators/licenses/{uid}/**` | Fabricator license and KYC uploads | fabricator, admin-panel, office_suite | owner or admin/support | owner with type/size guard or admin/support | stable |
| `fabricators/profile_photos/{uid}/{fileName}` | Fabricator profile photos | fabricator, admin-panel, office_suite | owner or signed-in managers | owner image upload or signed-in managers | stable |
| `fabricators/past_projects/{uid}/{projectId}/**` | Fabricator past-project profile images | fabricator, admin-panel, office_suite | owner or signed-in managers | owner image upload or signed-in managers | stable |
| `fabricators/**` | Fabricator admin-managed storage | fabricator, admin-panel, office_suite | signed-in managers only | signed-in managers only | transitional |
| `admin_social_calendar/{designId}/{fileName}` | Social calendar feasibility files | admin-panel | admin/support only | admin/support only | stable |
| `social_content_planner/**` | Social planner images/assets | admin-panel | public read/create/update; reporter/admin delete | public read/create/update; reporter/admin delete | stable |
| `social_reporter_compliance/{uid}/**` | Reporter weekly/monthly PDFs | admin-panel, office_suite support | public read/create/update; owner/admin delete | public read/create/update; owner/admin delete | stable |
| `chat_media/**` | Office chat attachments | office_suite | office staff | office staff, size limited | stable |
| `tasks/{taskId}/**` | Office task attachments and quotations | office_suite | office staff or admin/support | office staff or admin/support, size limited | stable |
| `profile_photos/{fileName}` | Office employee profile photos | office_suite | office staff or admin/support | office staff or admin/support, size limited | stable |
| `daily_tasks/{uid}/**` | Daily task file attachments | office_suite | owner or elevated office roles | owner with `technologydevelopment` role and size guard | stable |
| `stories/{uid}/{storyId}/{fileName}` | Shared 24-hour story images and videos | homeowner, fabricator | authenticated users | owner only, type and size limited | new |

`social_content_planner/{dateKey}/{contentType}/submission_{slot}_picture_{timestamp}_{index}.{ext}` stores one or more mood board images for individual social planner submission slots. Reads, creates, and updates are intentionally open at the rules layer for this scoped planner path so mood board upload/preview is not blocked by delayed custom role claims; delete remains restricted to reporter/admin access.

## Content-Type And Size Guards

Explicit upload restrictions currently documented in rules:

- `fabricators/licenses/{uid}/**`
  - content type is not restricted at the shared Storage rule layer for owner uploads on this path
  - max size: `5 MB`
- `fabricators/profile_photos/{uid}/{fileName}`
  - content type: `image/*`
  - max size: `10 MB`
- `chat_media/**`
  - max size: `10 MB`
- `fabricators/past_projects/{uid}/{projectId}/**`
  - content type: `image/*`
  - max size: `10 MB`
- `fabricators/subscriptions/payment_proofs/{uid}/{requestId}/**`
  - content type: `image/*`
  - max size: `10 MB`
- `tasks/{taskId}/**`
  - max size: `25 MB`
- `profile_photos/{fileName}`
  - max size: `10 MB`
- `daily_tasks/{uid}/**`
  - max size: `25 MB`
- `stories/{uid}/{storyId}/{fileName}`
  - content type: `image/*` up to `15 MB` or `video/*` up to `50 MB`

## Ownership Model

- public gallery and product assets are readable by everyone but writable only by elevated operational roles
- support attachments are user-scoped
- fabricator license/KYC assets are fabricator-scoped with elevated operational override
- fabricator profile photos are owner-scoped profile assets with elevated operational override
- fabricator past-project images are owner-scoped for profile showcase management with elevated operational override
- fabricator subscription payment proofs are owner-scoped for manual payment review with elevated operational override
- office attachments are role-gated to Office Suite staff
- story media is readable by authenticated clients and writable/deletable only by the owning uid

## Published Carousel Thumbnails

`carousel_thumbnails/v1/{source-generation-hash}.webp` stores backend-generated,
metadata-stripped WebP images capped at 400 pixels per side. Only already
published catalog sources generate these derivatives. Public reads are allowed;
all client writes are denied. Source drafts remain private. This prefix is outside
the Resize Images extension include list, preventing recursive resizing.

See `migrations/2026-09-03-carousel-thumbnails.md` for the feed contract and rollout.

## Default Deny

Any storage path not matched by an explicit rule is denied by:

- `match /{allPaths=**} { allow read, write: if false; }`

Do not introduce new storage prefixes without updating:

1. root `storage.rules`
2. this storage schema document
3. the shared schema changelog
4. the affected app migration notes
