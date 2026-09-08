# Fabricator and Designer Production Audit - 2026-09-08

## Executive Result

**Automated repository gates: PASS. Store release acceptance: INCOMPLETE.**

Release follow-up: server notification/reconciliation handling and real store
purchase tests remain incomplete. No owner acceptance of delayed refund/revocation
updates has been recorded. The automated result must not be treated as certification
that all billing or store requirements are met.

The Fabricator and Designer experiences ship from the shared `apps/fabricator-app`
binary. The audited source, native release configuration, shared Firebase policy,
Cloud Functions, public legal pages, and automated regression gates pass the local
production audit. Android and unsigned iOS release artifacts compile successfully.

Store submission still requires the release operator to complete the Apple and
Google console checklist in this report. Those items require live store accounts,
product records, production credentials, and physical-device purchases, so they
cannot be certified from source code alone.

## Scope

- Fabricator and Designer authentication, verification, profile, subscription,
  messaging, bid chat, stories, published project media, and account deletion.
- Android manifest permissions, backup posture, transport security, and release
  signing behavior.
- iOS privacy manifest, encryption declaration, bundle resources, and StoreKit
  release compilation.
- Firebase App Check, callable authorization, Firestore and Storage rules,
  subscription verification, account deletion, and media-retention jobs.
- Website privacy policy, terms, account-deletion instructions, SEO metadata, and
  sitemap exposure.
- CI production-readiness workflow and the full cross-app regression gate.

## Remediation Completed

### Store Billing

- Replaced the user-accessible manual bank-transfer subscription route with native
  Apple App Store and Google Play subscription purchase and restore flows.
- Added six stable store product identifiers for Silver, Gold, and Platinum monthly
  and yearly plans.
- Added server-side Google Play Developer API and Apple StoreKit 2 JWS verification.
- Made temporary catalog failures retryable and made empty restore checks terminate
  with clear user feedback.
- Enforced Firebase App Check and authenticated-user ownership on verification.
- Added transaction replay protection and server-owned subscription entitlement
  writes. The client receives no access when verification fails.
- Preserved the previous payment-record path only as dormant historical/office data;
  it is not reachable from the production mobile subscription UI.

### User Safety and Moderation

- Added report and block controls to public-lead chats and bid conversations.
- Added story-owner blocking and retained story reporting in the shared story viewer.
- Added owner-scoped `content_reports` and `user_blocks` contracts.
- Filtered blocked users from story feeds and messaging inboxes.
- Denied new public messages, reactions, and replies between blocked users at the
  Firestore rule and callable layers.

### Privacy and Account Lifecycle

- Published Designer media is retained for a defined 90-day manual-review period
  after account deletion, then removed by a scheduled cleanup function.
- Removed indefinite full product snapshots from account-deletion media holds.
- Included moderation reports and block records in account-deletion cleanup.
- Added a public `/account-deletion` page with in-app steps, recovery period,
  deletion scope, retention details, and support fallback.
- Aligned the public privacy policy and terms with Firebase processing, moderation,
  account deletion, retained transaction evidence, and Apple/Google billing.

### Native Security and Privacy

- Removed advertising identifiers and broad Android storage/photo/video permissions
  from the merged release manifest.
- Kept only the Android selected-media permission needed for user-initiated media
  selection.
- Disabled Android application backup and cleartext network traffic.
- Replaced broad recent-gallery scanning with the system media picker.
- Added and bundled an app-level Apple privacy manifest covering identity, user
  content, media, purchase history, crash data, and required-reason UserDefaults use.
- Declared that the iOS app does not use non-exempt encryption.
- Replaced raw verification exceptions shown to users with generic errors and
  privacy-safe structured diagnostics.

### CI and Regression Protection

- Corrected the GitHub Actions Firebase rules job to install Cloud Functions
  dependencies before emulator-backed rule tests.
- Extended the production audit with Fabricator signing, privacy-manifest, native
  permission, store-billing, user-safety, deletion-page, and retention-policy gates.
- Added Firebase rule tests for valid and forged reports and block ownership.
- Updated published-media lifecycle tests for the bounded retention contract.

## Verification Matrix

| Gate | Result | Evidence |
| --- | --- | --- |
| Tracked credential and signing-key scan | PASS | Full production script |
| Production certification static checks | PASS | Full production script |
| Android release signing fail-closed | PASS | Full production script |
| Fabricator store billing and safety contract | PASS | Full production script |
| Fabricator Android privacy defaults | PASS | Source and merged release manifest |
| iOS app privacy manifest | PASS | Source gate and built `Runner.app` inspection |
| Native/Firebase application identifiers | PASS | Full production script |
| Cross-app category and pricing contract | PASS | Full production script |
| Admin tests, lint, dependency audit, build | PASS | Full production script |
| Website build and SEO audit | PASS | 49 routes; 4,043 indexable details |
| Cloud Functions dependency audit | PASS | 0 known production vulnerabilities |
| Cloud Functions TypeScript build | PASS | Full production script |
| Firestore and Storage emulator tests | PASS | Emulator-backed rules and lifecycle suites |
| Homeowner analysis and tests | PASS | 134 tests |
| Fabricator/Designer analysis and tests | PASS | 258 tests |
| Office Suite analysis and tests | PASS | 58 tests |
| Android release App Bundle | PASS | Signed AAB, 165.8 MB |
| iOS release compilation | PASS | Unsigned `Runner.app`, 137.4 MB |
| Android prohibited-permission bundle inspection | PASS | No AD ID or broad media/storage permissions |
| iOS embedded privacy-manifest inspection | PASS | App-level manifest present in built bundle |

The full command completed with: `All requested production-readiness gates passed.`

## Release Artifacts

- Android: `apps/fabricator-app/build/app/outputs/bundle/release/app-release.aab`
- iOS compile product: `apps/fabricator-app/build/ios/iphoneos/Runner.app`

Final Android AAB SHA-256:
`9b62d1f158d0ebf4cecfe5c2ca65950c247cc78a52aa3fe0a9064668f47bf5a5`.

The iOS compile product was intentionally built with `--no-codesign`; an App Store
archive/IPA must be produced with the current distribution certificate and profile.

## Store and Production Operations Checklist

These checks are mandatory before uploading or rolling out the release. They are not
source-code failures.

1. Create the six matching auto-renewable subscription products in App Store Connect
   and Play Console, with equivalent plan duration and approved localized pricing.
2. Put the Apple products in one subscription group and confirm upgrade/downgrade
   behavior matches the intended Silver, Gold, and Platinum ordering.
3. Set `FABRICATOR_APPLE_APP_ID` to the numeric App Store Connect application ID in
   the deployed Functions environment. The repository default is deliberately `0`
   so production verification fails closed when configuration is missing.
4. Grant the Cloud Functions runtime service account access to the Google Play
   Developer API for `app.getestimates.fb`.
5. Deploy the updated Functions, Firestore rules, Storage rules, and website before
   releasing the mobile binary.
6. Enable and monitor Firebase App Check enforcement for the protected callable and
   messaging paths after production App Attest/Play Integrity tokens are observed.
7. Complete App Store privacy answers and Play Data safety answers from the bundled
   privacy manifest and published privacy policy; do not claim that no data is
   collected.
8. Test purchase, pending purchase, cancellation, restore, upgrade/downgrade,
   expiration, grace period, refund/revocation, duplicate receipt, and cross-account
   replay on Apple Sandbox and a Play closed-testing track.
9. Test report, block, unblock-by-record-removal support procedure, account deletion,
   seven-day recovery, and 90-day media cleanup against a staging Firebase project.
10. Run final physical-device smoke tests for both Fabricator and Designer roles on
    the oldest supported iOS and Android versions and on one current OS version.

## Known Non-Blocking Maintenance

- Some third-party Flutter plugins still apply Kotlin's legacy Gradle plugin and some
  iOS plugins do not yet support Swift Package Manager. Current Gradle, CocoaPods,
  Android, and iOS release builds pass; track plugin upgrades before Flutter makes
  either warning an error.
- Store-server notification handling would improve immediate renewal, refund, and
  revocation synchronization. Current access remains server-verified and refreshes
  from purchase updates/restoration, but notification integration is recommended as
  the next subscription-operations enhancement.

## Submission Recommendation

**CONDITIONAL GO.** All locally verifiable source, build, policy, and automated test
gates pass. GO requires recorded completion of the external store-console,
production-deployment, sandbox purchase, and physical-device items at lines 129-156.
No authorized owner acceptance was provided for skipping those checks.

## System Profile

| Area | Audited implementation |
| --- | --- |
| Framework | Flutter 3.47.0 / Dart 3.13.0 |
| Mobile source | Shared `apps/fabricator-app` application |
| Roles in scope | Fabricator and Designer, represented internally by fabricator and architect role contracts |
| Android | Package `app.getestimates.fb`, min SDK 24, target SDK 36, AAB |
| iOS | Bundle `app.getestimates.fb`, minimum iOS 15.0, StoreKit 2 |
| Release version | `1.0.829 (3)`; console uniqueness must be checked before upload |
| Backend | Firebase Auth, App Check, Firestore, Storage, Functions, Messaging, Analytics, Crashlytics |
| Public support surface | React/Vite website privacy, terms, and account-deletion routes |
| Mobile data architecture | Feature repositories/use cases/Cubits with Firebase and local outbox implementations |

## Complete Findings Table

| ID | Severity | Finding and impact | Evidence | Resolution / verification | Status |
| --- | --- | --- | --- | --- | --- |
| FD-01 | Blocker | Manual payment sold digital subscription access, creating Apple/Google rejection and untrusted entitlement risk. | Subscription routes and Functions contract | Native billing UI, server receipt validation, App Check, replay ownership; builds/tests pass. | Resolved |
| FD-02 | High | Public UGC conversations did not consistently expose report/block controls. | Story, bid-chat, public-lead paths | Added controls, records, filters, callable/rule denial, emulator tests. | Resolved |
| FD-03 | High | Public account-deletion URL was unavailable. | Website route inventory | Added `/account-deletion`, footer, SEO snapshot and sitemap; build/SEO pass. | Resolved |
| FD-04 | High | Privacy and terms text did not match Firebase processing, moderation, retention, and store billing. | Website legal components | Reconciled disclosures with implemented behavior; website build passes. | Resolved |
| FD-05 | High | Published Designer media could remain indefinitely after account deletion. | Account deletion and media-hold Functions | Added minimal hold metadata and scheduled 90-day deletion; lifecycle tests pass. | Resolved |
| FD-06 | High | Sensitive callable/message paths had incomplete App Check enforcement. | Subscription and bid message Functions | Enforced App Check on store/manual subscription callables and bid message writes; app activation retained. | Resolved |
| FD-07 | Medium | Android inherited broad media/storage and advertising permissions and allowed backup defaults. | Merged Android manifest | Removed prohibited permissions, disabled backup/cleartext, inspected final bundle. | Resolved |
| FD-08 | Medium | Fabricator iOS target lacked its own collected-data privacy manifest. | Xcode resources | Added complete app manifest and inspected built `Runner.app`. | Resolved |
| FD-09 | Medium | Firebase rules CI ran without Functions dependencies and could fail before meaningful tests. | GitHub workflow | Added dependency install before emulator tests; local equivalent passes. | Resolved |
| FD-10 | Low | Raw KYC exceptions could appear in user-visible errors. | Designer verification page | Generic UI errors plus redacted structured logging; analysis/tests pass. | Resolved |
| FD-11 | Low | Temporary store catalog failure could suppress retry; empty restore could leave progress active. | Store billing Cubit | Corrected state transitions and added three focused regression tests. | Resolved |
| EX-01 | High | Live store products and production verification credentials are not inspectable from the repository. | External App Store/Play/Firebase consoles | Complete setup runbook and verify all six products and service-account access. | External check |
| EX-02 | High | Real purchase, renewal, refund, revocation, grace, and cross-account scenarios require store sandboxes. | Apple Sandbox / Play closed testing | Execute and retain transaction evidence before rollout. | External check |
| EX-03 | Medium | Physical-device App Check, notification, camera/media, accessibility, offline, and low-resource evidence is not available in this run. | Physical devices required | Execute device matrix below. | External check |
| EX-04 | Medium | Store listing claims, screenshots, age rating, review account, privacy forms, countries, and pricing were not supplied. | Store consoles required | Complete listing checklist and legal/marketing review. | External check |
| EX-05 | Medium | Immediate server-to-server renewal/refund synchronization is not implemented. | Billing Functions | Current verification fails closed and refreshes through purchase stream/restore; add store notifications and alerts as an operations improvement. | Accepted pending improvement |

EX-01 and EX-02 prevent an unconditional GO because payment behavior cannot be
proven without store services. EX-05 also remains open; it is not an accepted risk
unless the authorized release owner explicitly accepts it after reviewing impact.

## Role-Based Workflow Results

| Workflow | Fabricator | Designer | Result / boundary |
| --- | --- | --- | --- |
| Guest launch and role routing | Covered | Covered | Automated role/routing suite passes |
| WhatsApp OTP and session handling | Covered | Covered | App Check-aware auth path; real delivery requires device/provider test |
| Logout and account deletion | Covered | Covered | Seven-day recovery and backend deletion contract tested |
| Profile and verification | Covered | Covered | Owner-scoped records/files; KYC lifecycle emulator tests pass |
| Estimates and PDF output | Covered | Not a core Designer workflow | Existing estimate tests and cross-app pricing contract pass |
| Marketplace project discovery | Covered | Not exposed as the same workflow | Authorization and pagination regressions pass |
| Bid submission and homeowner decision | Covered | Not exposed as the same workflow | Repository/policy tests pass |
| Bid/public-lead messaging | Covered | Covered where surfaced | Peer isolation, report, and block policy pass |
| Design project image upload | Not a core Fabricator workflow | Covered | Durable outbox, conflict, retry, deletion, and ownership tests pass |
| Portfolio/profile publishing | Covered | Covered | Published projection and deletion-retention tests pass |
| Stories | Covered | Covered | Report/block and blocked-peer rules pass |
| Native subscription purchase/restore | Covered | Shared binary capability where plan UI is exposed | Local flow passes; sandbox evidence pending |
| Reviews and ratings | Covered | Profile/review surface covered | Ownership/rules tests pass |
| Fabrication assignment, production approval, delivery, proof of delivery | Not implemented in this binary | Not implemented in this binary | Excluded; store listing must not claim these workflows |
| Deposits, physical-order payments, refunds, disputes | Not implemented in this binary | Not implemented in this binary | Only digital subscription billing is in scope |
| Password recovery | Not applicable | Not applicable | Phone OTP authentication is used instead of passwords |

## Design-File Compatibility Matrix

| Data/file type | Actual support | Validation and limits | Audit result |
| --- | --- | --- | --- |
| Designer project images | JPEG/PNG and platform-selected image media | 1-8 visuals, non-empty, 10 MB client limit; 10 MB Storage image rule | Pass |
| Story images/video | Platform camera/system picker | Image/video MIME, Storage limits up to 50 MB; video trimmed to 30 seconds | Pass; physical stress test pending |
| Fabricator KYC | PDF, JPG/JPEG, PNG | Picker allowlist, 5 MB client/rule limit, immutable reviewed evidence | Pass |
| Designer KYC | PDF and images | 10 MB client/rule limit, upload lease, immutable object | Pass |
| Portfolio PDF/DOC/DOCX | Storage contract exists; import method is not currently reachable from the audited UI | Owner-scoped, 20 MB Storage limit | Dormant path; do not advertise document import until product acceptance testing |
| Generated estimate PDF | App-generated PDF export | Existing estimate calculation/export paths | Pass automated contract; visual print QA recommended |
| SVG | Used as bundled application assets, not accepted as user design upload | Build-time asset trust | Pass |
| DXF, DWG, STEP, STL, OBJ, archives | Not supported | No upload or rendering contract | Excluded; must not be claimed in listing |
| CAD/3D conversion, malware scanning, archive extraction | Not implemented | No conversion or archive ingestion service | Excluded; required before adding such file support |

Private Designer draft assets remain owner/admin scoped. Published portfolio/design
media is intentionally public only after the publishing workflow and then follows the
documented deletion-retention policy.

## Measurement, Unit, Tolerance, and Pricing Matrix

| Area | Result | Evidence / limitation |
| --- | --- | --- |
| Shared category/pricing schema | Pass | Cross-app production contract gate |
| Estimate zero/invalid entry handling | Pass within implemented estimate tests | Flutter validation suites |
| Stale/concurrent Designer project edits | Pass | Durable outbox revision/conflict tests |
| Duplicate upload submission | Pass | Idempotent operation/receipt tests |
| Currency display for subscriptions | Pass by design | Store-localized price is rendered; console prices pending |
| Subscription entitlement trust | Pass | Server-verified expiry/product/transaction; client cannot grant access |
| Fabrication tolerances and machine instructions | Not implemented | No production-control claim should be made |
| CAD scale, coordinates, bounding boxes | Not implemented | No CAD ingestion or transformation |
| Bill of materials/cut lists | Not implemented in audited binary | Excluded |
| Currency conversion | Not implemented for subscriptions | Store handles localized currency; no client conversion |

The app provides estimates and design discovery; it must not describe previews or
estimates as certified structural, engineering, or fabrication instructions.

## Android Submission Checklist

| Check | Result |
| --- | --- |
| Package/version resolved (`app.getestimates.fb`, `1.0.829+3`) | Pass; confirm build 3 is unused in Play Console |
| min SDK 24 / target SDK 36 | Pass in merged release manifest |
| Release signing fails closed without configured key | Pass |
| AAB compiled and signed | Pass |
| Advertising ID removed | Pass |
| Broad storage/photo/video permissions removed | Pass |
| Backup disabled | Pass |
| Cleartext traffic disabled | Pass |
| Billing permission present through official library | Pass |
| App Check Play Integrity activation | Source pass; physical/store-recognized build pending |
| Exported components/deep-link regression gate | Pass at build/static level; device link exercise pending |
| Play Data safety, content rating, pricing, countries | External checklist |

## iOS Submission Checklist

| Check | Result |
| --- | --- |
| Bundle/version resolved (`app.getestimates.fb`, `1.0.829 (3)`) | Pass; confirm build 3 is unused in App Store Connect |
| Minimum iOS 15.0 | Pass |
| Release compile for device | Pass |
| Distribution signing and IPA export | Pending release operator |
| App privacy manifest bundled | Pass |
| Required-reason UserDefaults declaration | Pass |
| Tracking disabled / no tracking domains declared | Pass in app manifest |
| Export compliance declaration | Pass (`ITSAppUsesNonExemptEncryption=false`) |
| StoreKit 2 purchase path | Pass at source/build level; Sandbox pending |
| App Attest production token | Physical/App Store-recognized build pending |
| App Privacy form, age rating, review account | External checklist |

## Privacy Disclosure Reconciliation

| Data category | Purpose / location | Linked | Sharing/processor | Disclosure state |
| --- | --- | --- | --- | --- |
| Name, email, phone, user ID | Authentication, account, profile | Yes | Firebase/Google Cloud | Policy and iOS manifest aligned |
| Company/workshop/profile data | Professional verification and public profile | Yes | Firebase | Policy aligned |
| KYC documents | Verification/review | Yes, sensitive | Firebase Storage; authorized staff | Policy aligned; store form must reflect collection |
| Project/design images and portfolio content | Drafts, publishing, discovery | Yes | Firebase Storage/Firestore | Policy and retention aligned |
| Messages, reports, blocks, reviews | Communication and marketplace safety | Yes | Firebase | Policy aligned |
| Subscription product and transaction data | Entitlement and fraud prevention | Yes | Apple/Google/Firebase | Policy and privacy manifest aligned |
| Camera/selected media | User-directed capture/upload | Only when uploaded | Device then Firebase | Permission and policy aligned |
| Device/push identifiers | Notifications and App Check | Yes/pseudonymous | Firebase | Policy aligned |
| Analytics, crash data | Reliability/analytics | Crash data not declared linked in manifest | Firebase SDKs | Policy/manifest aligned; store forms pending |
| Precise location | No active audited collection contract | N/A | N/A | Do not declare collection unless console/runtime evidence differs |
| Advertising ID/tracking | Removed/not declared | No | N/A | Android merge and iOS manifest pass |

Account deletion covers identity, private projects, conversations, moderation records,
and owned files, while legally/security-relevant transaction evidence and published
media follow stated retention. Store forms must mirror production console SDK behavior.

## Security and Tenant Isolation

- Firestore and Storage default-deny policies were exercised through emulator tests.
- KYC and private project files use owner-scoped paths and immutable review evidence.
- Bid/project/chat identifiers are resolved against role and ownership rather than
  trusted from UI routing alone.
- Subscription access is written by trusted Functions only after store verification.
- Purchase records bind a transaction to its first authenticated user.
- App Check protects purchase verification and sensitive callable message writes.
- Android backup and cleartext transport are disabled; auth/token persistence uses
  platform secure-storage integrations.
- No tracked key, keystore, credential, or obvious production secret was found by the
  repository gate. The existing untracked `extensions/` directory was not inspected,
  modified, or included in this work.

## Marketplace and Intellectual-Property Risk

- Report/block controls and owner-scoped evidence now cover active UGC surfaces.
- Publishing remains an explicit distinction from private Designer drafts.
- The 90-day post-deletion hold supports moderation/legal review without retaining a
  full private product snapshot indefinitely.
- No CAD, archive, executable, or arbitrary-file exchange is advertised or enabled in
  the audited production flows.
- Legal/product owners must confirm copyright complaint, appeal, prohibited-product,
  impersonation, and dispute operating procedures. These are organizational controls,
  not fully provable from the client repository.
- Marketing must not claim engineering certification, structural safety, guaranteed
  fabrication accuracy, malware scanning, CAD compatibility, or professional sign-off.

## Store Listing Asset Checklist

| Asset/field | Status |
| --- | --- |
| Final app name, subtitle, category, description, keywords | Not supplied; external review required |
| Current phone/tablet screenshots and preview video | Not supplied |
| Support URL | Verify production URL in both consoles |
| Privacy URL | Route implemented; deploy and verify HTTPS 200 |
| Account deletion URL | Route implemented; deploy and verify HTTPS 200 |
| Terms URL | Implemented; deploy and verify HTTPS 200 |
| Review contact and demo accounts for both roles | Not supplied |
| Non-confidential sample project | Not supplied |
| Subscription names, durations, localized prices, disclosures | Console setup pending |
| Age/content rating and UGC declarations | Console setup pending |
| Countries/currencies and phased rollout plan | Release-owner decision pending |

## Device and OS Test Matrix

| Scenario | Automated/local status | Required device evidence |
| --- | --- | --- |
| Android 7 / API 24 minimum launch | Build-compatible | Physical or cloud device smoke test |
| Current Android / target 36 | Build-compatible | Physical purchase, media, notification, deep-link test |
| iOS 15 minimum launch | Build-compatible | Physical smoke and accessibility test |
| Current iOS | Build-compatible | Sandbox purchase, restore, App Attest, push test |
| Fabricator cold/warm launch and auth expiry | Automated partial | Physical network/session exercise |
| Designer cold/warm launch and role switch | Automated partial | Physical role journey |
| Offline upload, restart, retry, duplicate, conflict | Automated pass | One physical interrupted-upload exercise |
| Denied camera/media/notification permissions | UI paths compiled | Physical permission matrix |
| Background during upload/purchase | Not fully automatable here | Physical test required |
| Low storage, low memory, poor network | Not available | Device/lab test required |
| Dynamic text, screen reader, contrast, focus order | Static/widget partial | VoiceOver/TalkBack and large-text test |
| RTL/locales/time zones | Not fully exercised | Product-supported locale matrix required |

## Exact Verification Commands

| Command | Result |
| --- | --- |
| `bash scripts/production_readiness.sh full` with JDK 21 | Pass, all requested gates |
| `npm test` in `backend/firebase/rules-tests` with JDK 21 | Pass, emulator rules/lifecycle suites |
| `flutter analyze --fatal-infos` in Fabricator app | Pass, no findings |
| `flutter test` in Fabricator app | Pass, 258 tests |
| `flutter build appbundle --release` | Pass, 165.8 MB AAB |
| `flutter build ios --release --no-codesign` | Pass, 137.4 MB app |
| Merged-manifest prohibited-permission search | Pass, none found |
| `plutil -lint` on built app privacy manifest | Pass |
| `git diff --check` | Pass |

The first incremental Android rebuild encountered an external-volume Gradle cache
lock/hash failure. Generated build state was cleaned, dependencies were restored, and
a fresh release build passed. The clean build emitted a recovered Kotlin daemon
classpath warning and completed successfully. This is retained as tooling evidence,
not classified as an application defect.

## Legal, Engineering, and Safety Review

- Counsel/privacy owner: approve deletion retention, KYC handling, UGC process,
  copyright complaints, subscription terms, and regional consumer requirements.
- Qualified engineering/product owner: approve all estimate disclaimers and ensure no
  screen or listing presents estimates/design previews as certified production data.
- Finance/tax owner: approve store pricing, taxes, invoicing language, refunds, and
  separation of digital subscription billing from physical fabrication services.
- Security/operations owner: approve App Check rollout, moderation access, account
  deletion operations, incident response, and retained audit evidence.

## Release-Day Checklist

1. Freeze and tag the reviewed commit; confirm no unexpected diff from this report.
2. Set production Functions parameters and verify Google Play API access.
3. Deploy Functions, Firestore rules, Storage rules, and website in the documented
   order; retain deployment logs and function inventory.
4. Verify privacy, terms, support, and account-deletion URLs over production HTTPS.
5. Complete both store privacy/data-safety forms and listing review.
6. Run Apple Sandbox and Play closed-track billing acceptance tests.
7. Produce the final signed IPA and AAB from the tagged commit; record hashes.
8. Execute Fabricator and Designer smoke tests, App Check, notifications, report/block,
   restore purchase, and account-deletion recovery on physical devices.
9. Upload to closed/internal review first and inspect automated store pre-launch reports.
10. Use phased rollout and assign an explicit rollback/incident owner.

## Post-Release Monitoring Checklist

- Monitor Crashlytics crashes, Android ANRs, startup failures, and App Check rejection
  rates by app version and platform.
- Alert on purchase-verification failure rate, replay attempts, entitlement write
  errors, and unusual cross-account activity.
- Reconcile store transactions against `verified_store_purchases` and subscription
  events; add App Store/Play server notifications for faster lifecycle updates.
- Monitor failed uploads, outbox retries, Storage growth, deletion failures, expired
  media holds, and scheduled cleanup execution.
- Monitor report/block volume, moderation response times, impersonation/copyright
  complaints, and appeal outcomes.
- Verify push delivery, support queue health, backend error budgets, and website legal
  route availability.
- Run post-release smoke tests after backend changes and keep a tested rollback plan.

## Assumptions and Unavailable Evidence

- No live Firebase deployment, store listing, production data mutation, purchase, or
  notification campaign was performed during this request.
- No private customer, KYC, design, payment, or proprietary file was opened or copied.
- Store-console configuration, backend alerts, backup restoration, legal approvals,
  support procedures, and production metrics were unavailable.
- Real-device performance, battery, memory, accessibility, notification delivery, and
  attestation remain external tests.
- CAD/manufacturing, fabrication-order, delivery, deposit, and dispute workflows were
  excluded because they are not implemented in the audited binary.

## False Positives and Accepted Risks

- The visible AI-description control is excluded from release behavior by its existing
  release guard; no production AI generation claim was found in the audited path.
- Manual payment code retained for historical office records is not routed from the
  production mobile UI and cannot grant a client-trusted entitlement.
- Third-party Kotlin/SPM migration warnings are accepted temporarily because current
  clean release compilers pass; dependency owners should track them.
- EX-05 store-server notifications and reconciliation remain open. No release-owner
  acceptance of delayed lifecycle refresh is recorded.

## Final Assessment

The repository tests and release compilers passed. Production commerce remains
unverified and requires billing lifecycle completion, store-console configuration
and physical-device acceptance with recorded evidence before release readiness can
be claimed.
