# Production Deployment - 2026-09-04

## Result
Deployed to `get-estimates-pk` from the main-sync checkout. Application repair
commit `37c09e54` is on `origin/main`. This record covers backend and web rollout,
not mobile/store release or whole-product production certification.

## Released
- [x] Root Firestore indexes, including the new account-status Designer-directory index.
- [x] Previous Designer-directory index retained in root configuration for rollback safety; no live index was force-deleted.
- [x] 13 scoped Functions on Node.js 22, all confirmed ACTIVE by the Cloud Functions API.
- [x] Admin Panel: https://get-estimates-admin.web.app
- [x] Office Suite web: https://os-getestimates-pk.web.app
- [x] Production public-profile migration: dry run, execution and zero-difference verification.
- [x] Root Firestore and Storage rules published and compared byte-for-byte to local sources.
- [ ] New Homeowner and Fabricator/Designer mobile builds distributed. This session did not export or install APK/IPA files.

## Functions
`syncDesignerPublicProjectionFromUser`, `syncDesignerPublicProjectionFromVerification`,
`syncFabricatorPublicProjectionFromUser`, `syncFabricatorPublicProjectionFromVerification`,
`reviewFabricatorSubscriptionPaymentRequest`, `ensureFabricatorSubscriptionRecord`,
`backfillFabricatorSubscriptionRecords`, `syncFabricatorSubscriptionSeedFromUser`,
`cleanupScheduledAccountDeletions`, `listInspirationFeed`,
`syncInspirationFeedFromGallery`, `syncInspirationFeedFromProduct`,
`backfillInspirationFeed`.

The helper `backend/firebase/functions/tools/deploy-professional-repair.js` builds
the actual source and stages selected exports using the root project and codebase.
It avoids discovery of unrelated unset WhatsApp secrets and never uses force
deletion. No WhatsApp secret, OTP function, Resize Images extension, Website
hosting or unrelated function was changed by this deployment.

## Live Verification
| Check | Result |
| --- | --- |
| Functions | All 13 ACTIVE, Node.js 22, updated during this release |
| New Designer index | READY |
| Admin HTML, JS and CSS | SHA-256 matches local release files |
| Office HTML, main.dart.js and bootstrap | SHA-256 matches local release files |
| Homeowner carousel | Schema 3; total 560; 3 sampled items passed |
| Fabricator carousel | Schema 3; total 832; 3 sampled items passed |
| Designer carousel | Schema 3; total 832; 3 sampled items passed |
| Sampled carousel media | 9 successful image fetches, WebP, each dimension <=400; thumbnail-only fields and empty original fallback |
| Public Designer query | HTTP 200 with required approval/completion filters |
| Anonymous private KYC read | HTTP 403 |
| Profile verification dry run | Designer 3 candidates / 0 differences; Fabricator 2 candidates / 0 differences |
| Published rules content | Exact match for both root rule files |

Firestore ruleset: `e0db933f-ba33-4843-be45-57c245f6b4b0`.
Storage ruleset: `82b87732-412f-41d0-9db0-76b454e838a9`.

The profile migration processed five Designer candidates: three current identities
and two stale public-only entries without an authoritative user. The latter are
no longer present after repair. The two Fabricator candidates needed no content
changes. Private approvals were not changed.

The public Designer directory currently returns zero eligible profiles: there are
three current projections, two approved accounts/verifications, and zero complete
profiles. This is an eligibility-data result, not a query/index failure. Owners
must complete their profiles; the migration does not invent missing profile data.

## Deployment Notes
- The saved Firebase CLI login was expired. Existing Application Default Credentials
  worked with an isolated CLI configuration and explicit quota project. No credential
  material was printed or committed.
- Admin production build passed with its existing large-bundle warning.
- Office JavaScript release build passed; its WebAssembly dry run reported an image-package incompatibility.
- Firebase Functions SDK upgrade and pre-existing rule compiler warnings remain
  follow-ups. Rule compilation/release and live content verification succeeded.
- Historical payment/trial reconciliation, ownership recovery for previously
  deleted source drafts, conflict resolution, durable uploads, orphan KYC cleanup,
  commercial-media deletion policy, device journeys and performance profiling
  remain open in [the repair checklist](2026-09-04-deep-repair-checklist.md).
- Older mobile clients can be denied when using removed direct-projection,
  unversioned workspace or KYC writes. Distribute the updated mobile builds before
  calling the end-to-end user rollout complete.

## Evidence
Temporary local logs: `/tmp/ge-index-deploy-final-20260904.log`,
`/tmp/ge-index-readiness-20260904.log`,
`/tmp/ge-functions-scoped-final-20260904.log`,
`/tmp/ge-functions-live-verify-20260904.log`,
`/tmp/ge-hosting-deploy-20260904.log`,
`/tmp/ge-rules-deploy-20260904.log`,
`/tmp/ge-rules-live-verify-20260904.log`,
`/tmp/ge-professional-production-{dryrun,execute,verify}-20260904.log`,
`/tmp/ge-live-carousel-smoke-20260904.log`,
`/tmp/ge-public-access-smoke-20260904.log`,
`/tmp/ge-directory-eligibility-20260904.log`.
