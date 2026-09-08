# Follow-up Remediation and QA - 2026-09-08

## Release Decision

Not certified as zero-defect or ready for unrestricted store rollout. This follow-up preserves the existing UI/UX and closes concrete account-isolation, conversation-history, and authorization defects. Simulator/emulator testing is the requested device scope; it does not establish physical-device, payment-provider, or store certification.

## Implemented in This Follow-up

- Added a shared designer-conversation repository, use cases, and Cubit, consumed by both mobile apps. Firebase queries and receipt persistence no longer live in those two chat screens.
- Replaced expanding designer-message queries with 50-message cursor pages, a live latest-message window, and bounded-page reconnect gap recovery. Native Firestore persistence supplies cached reads; this is not an offline send outbox.
- Added persisted retry identities and atomic message/parent-preview transactions, with bounded attempts and timeouts. Account changes invalidate subscriptions and reject obsolete operations.
- Preserved draft text entered while a send is awaiting acknowledgement and retained foreground/bottom-of-thread receipt checks.
- Made purchased-asset retrieval check the requested account before and after asynchronous loading. Removed the device-wide architecture-unlock fallback and guarded active purchase-store state by session generation.
- Made deterministic direct-designer thread creation recover safely when another device creates the same thread first.
- Restored the missing shared Firestore secondary-role helper, including malformed-role and delimiter-injection regressions. The scoped Firestore rules deployment completed successfully.
- Included the shared conversation package in CI and local readiness checks. Improved the tracked-secret filename scan without changing its policy.

## Automated Evidence

| Check | Result |
| --- | --- |
| Homeowner full Flutter suite | PASS, 160 tests |
| Professional full Flutter suite | PASS, 258 tests |
| Office Suite Flutter suite | PASS, 58 tests |
| Shared conversation regression suite | PASS, 9 tests |
| Purchased-asset loader regressions | PASS, 3 tests, included in homeowner total |
| Mobile, Office Suite, shared-package analysis | PASS |
| Firestore/Storage emulator suites | PASS, six configured suites |
| Backend build/unit tests | PASS, 34 tests |
| Admin unit tests | PASS, 91 tests |
| Admin lint/build and website build/SEO | PASS |
| Backend/admin/Worker production dependency audits | PASS |
| Worker TypeScript build | PASS |
| Root static release checks | PASS, nine checks |
| Git whitespace validation | PASS |

The first combined run encountered shared-package lint findings, fixed and independently rerun successfully. It also encountered a shell read-position error after the script was edited while running. The clean full rerun completed with exit code 0 and "All requested production-readiness gates passed." Its log is `/tmp/get-estimates-readiness-final.log`. These scripted gates do not include the external release boundaries below.

Native debug-build testing subsequently caught a professional Android manifest merge conflict between the debug local-network policy and main HTTPS-only policy. The debug manifest now explicitly replaces only `android:networkSecurityConfig`; the main/release policy is unchanged. The debug build rerun passed and its APK installed successfully on the clean Android QA emulator.

## Interactive Simulator Evidence

iPhone 17 Pro / iOS 26.5, homeowner app:

- Hot restart completed with the changed conversation implementation.
- Promotion closes and the home screen renders its category assets.
- Messages list opens and displays the designer's name and profile picture.
- Existing shared product renders with a black title in light mode.
- Tapping that product opens the matching inspiration-gallery detail page.
- Full-screen product image preview shows an accessible close control below the status bar and an opaque background through the bottom safe area.
- Product share picker displays the primary-green heading/send icon, rounded gallery-style search, black product title, and visible contact picture. Closing returns to the product.
- Photo attachment opens the native limited-access photo picker. No test media was sent to a real contact.
- Cancelling the native photo picker returns to an enabled composer without sending a message.
- Switching to dark mode updates the designer-chat header, background, product card, timestamp, and composer. The original light preference was restored after testing.

Screenshots are retained locally under `/tmp/get-estimates-ios-qa-*.png`. The homeowner ARM64 release APK built successfully (160.3 MB). Its certificate differs from the existing emulator installation, so a separate clean QA virtual device was created instead of uninstalling or erasing the existing app. Android homeowner onboarding, Skip navigation, and the home promotion rendered. The professional debug APK also installed and rendered its role-selection screen; this is a startup smoke check, not authenticated end-to-end acceptance or a release artifact. Both cold starts were slow under host build/emulator contention.

## Media Inventory Correction

The read-only `scripts/audit_architecture_media.mjs` scan covered 2,216 products and 4,044 gallery documents. The gallery contains 491 architecture entries, including 31 with multiple images. None carries the explicit lock flags checked by the earlier inventory.

That absence is not sufficient evidence of safety: existing UI logic can implicitly treat non-hero architecture images as layouts. Paid-original classification and private, entitlement-checked delivery remain required. This follow-up did not modify those 31 entries, revoke their URLs, or claim that all paid media was migrated. The earlier two-object orphan-draft quarantine remains documented separately.

## Remaining Release Boundaries

1. Complete paid-original classification, private storage/delivery, compatible client rollout, and authorized media migration. Client-side blur is not access control.
2. Supply/configure `WHATCHIMP_WEBHOOK_SECRET` securely for the default complete backend deployment. Secret Manager still returned NOT_FOUND; no substitute was invented.
3. Complete authenticated reviewer upload, preview, publish, and withdraw acceptance against the deployed catalog workflow.
4. Exercise actual store purchase/restore/refund/subscription lifecycles, push delivery, and supported physical-device coverage before release certification. These are not proved by simulator/emulator tests.
5. Public fabricator chat still uses expanding history limits; its shared cursor-repository migration is not complete. Broader legacy screen/safe-area migration remains incremental work.
6. Native release-build and Android emulator outcomes must be recorded after completion. No store upload or new signed iOS distribution certification is claimed here.

No assertion of zero undiscovered defects is made.

## Additional Device-QA Finding: Promotion Proportions

The owner observed that Android's launch promotion was shorter than iPhone's. Its content-sized height depended on a headline wrapping into two versus three lines. The promotion now has a common 0.7 portrait card aspect ratio and explicit three-line headline, retaining the existing artwork, button, bottom-biased alignment, and scroll fallback.

All seven focused promotion widget tests pass, including both device viewport sizes and enlarged text on a small screen. Homeowner static analysis also passes with no issues. This change occurred after the full readiness rerun; the focused suite is the evidence for this final UI change. The updated iPhone simulator visually shows the three-line heading, portrait card, accessible close control, and Explore action. The Android ARM64 release rebuild passed (160.3 MB), installed successfully, and the same layout was visually verified in the homeowner app. Screenshots: `/tmp/get-estimates-ios-popup-fixed.png` and `/tmp/get-estimates-android-popup-fixed.png`.

The QA emulator temporarily displayed the separately installed professional app (Get Estimates +). It was returned to the homeowner app (`app.getestimates.hw`, Get Estimates), not renamed or replaced. During an intermediate emulator restart, Android System UI showed an unresponsive prompt and the emulator subsequently disconnected. After the native build finished, the emulator reopened and the homeowner release rendered successfully. This transient emulator issue is not counted as a passed application test.
