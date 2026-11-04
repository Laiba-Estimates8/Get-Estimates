# Homeowner App Changelog

This folder tracks day-wise changes for `apps/homeowner-app`.

## Latest Entries

- [2026-11-04](./2026-11-04.md) - Prepare patched Firebase TLS dependencies and minimum Flutter/Dart requirements; release rollout pending.

- [2026-10-20](./2026-10-20.md) - Publish premium layout UI source and verify the updated Android debug APK.

- [2026-10-19](./2026-10-19.md) - Published landscape layout generation and corrected the existing 35 x 70 ft request with a new latest drawing; old PDF preserved and live delivery verified. Premium animated Plan Your Layout screens and responsive flow verification.

- [2026-10-18](./2026-10-18.md) - Added consent-gated Meta App Events integration and removed the Homeowner SMS login entry; native/device verification recorded in the daily entry.

- [2026-10-15](./2026-10-15.md) - Passed hosted iOS release compilation in Codemagic; signed distribution and iPhone runtime testing remain pending.

- [2026-10-13](./2026-10-13.md) - Prepared a proportioned two-floor layout correction for review after the deployed drawing update; recovered both pending layouts and prepared SMS login for build 44. Revised planning candidate, mobile rollout, gallery sync and App Review account/screenshots remain pending.

- [2026-10-09](./2026-10-09.md) - Added Architecture layout requests with saved drafts, references, tracking and delivered PDF review; Firebase rules deployed, new app build pending.

- [2026-10-08](./2026-10-08.md) - Reproduced the six-design Safety Grills preview, added progressive catalog loading with retry guidance, and built universal test APK 1.5.3 (42).

- [2026-09-19](./2026-09-19.md) - Hardened Android startup against missing Flutter native-library failures.

- [2026-09-18](./2026-09-18.md) - WhatsApp bot redesign candidate; live activation pending.

- [2026-09-10](./2026-09-10.md) - Display live designer identity on product details.

- [2026-09-09](./2026-09-09.md) - Installed the latest iOS simulator build and aligned Android promotion geometry with iPhone.
- [2026-09-08](./2026-09-08.md) - Publish admin estimates to homeowners and display their original itemized amounts.

- [2026-09-08](./2026-09-08.md) - Aligned shared stories and Firebase policy with report, block, and account-deletion safety controls.
- [2026-09-07](./2026-09-07.md) - Show uploaded designer project photos on profile cards.

- [2026-09-01](./2026-09-01.md) - Added cache-first inspiration media and routed successful marketplace posts to My Projects through the new Find your fabricator action.
- [2026-08-31](./2026-08-31.md) - Aligned the Homeowner chatbot with the website, preserved support tickets and WhatsApp handoff, and restored Android OTP verification.
- [2026-08-29](./2026-08-29.md) - Added shared AI transcript and WhatsApp support handoff behavior, and simplified Homeowner launch profiles.
- [2026-08-27](./2026-08-27.md) - Registered the Homeowner debug app with Firebase App Check and verified protected OTP access for every public role.
- [2026-08-18](./2026-08-18.md) - Restored Homeowner production-readiness validation for release `1.5.2 (38)` and aligned Main Gates with the shared category contract.
- [2026-08-17](./2026-08-17.md) - Removed the active-product read cap from Homeowner Inspiration Gallery loading.
- [2026-08-10](./2026-08-10.md) - Restored clean analysis for Homeowner Space Designer and Ceilings after the stacked navigation layout update.
- [2026-08-06](./2026-08-06.md) - Prepared homeowner production release `1.5.1 (36)` without the invalid App Store routing coverage attachment and verified signed Android/iOS release packaging.
- [2026-08-05](./2026-08-05.md) - Fixed Firebase Storage profile photo permission rules (`[firebase_storage/unauthorized]`), enabled instant profile/avatar updates on Home header and Profile Settings, and added 8-picture progressive paginated loading to the Inspiration Gallery.
- [2026-08-05](./2026-08-05.md) - Chatbot Now Serves Real Inspiration Gallery Images by Category.
- [2026-08-05](./2026-08-05.md) - Updated Price & Estimation Handoff Flow to App & Support Team.
- [2026-08-04](./2026-08-04.md) - Updated the routing coverage upload to Apple's bare `MultiPolygon` GeoJSON format after App Store Connect rejected the wrapped feature collection.
- [2026-08-04](./2026-08-04.md) - Corrected the App Store routing coverage artifact to a single `MultiPolygon` GeoJSON file named `routing.geojson`.
- [2026-08-04](./2026-08-04.md) - Prepared Homeowner release build `1.5.1 (35)`, verified the Apple Distribution-signed iOS IPA, signed Android App Bundle, and packaged routing coverage GeoJSON.
- [2026-08-04](./2026-08-04.md) - Fixed the Homeowner home notification icon so it uses the same read-state logic as the notifications page.
- [2026-08-04](./2026-08-04.md) - Fixed Mark all as read so the Homeowner notification indicator clears for every unread notification, including hidden legacy duplicates.
- [2026-08-04](./2026-08-04.md) - Made Homeowner dropdown menus span the full input-field width.
- [2026-08-04](./2026-08-04.md) - Prevented duplicate Estimate Saved notifications across immediate cloud writes and offline sync.
- [2026-08-04](./2026-08-04.md) - Removed the unnecessary Aluminum Company input from Windows estimates while preserving internal pricing defaults.
- [2026-08-04](./2026-08-04.md) - Changed Windows summary brand prices to a compact two-column expandable grid.
- [2026-08-04](./2026-08-04.md) - Removed internal window-name overlays from Windows summary preview images.
- [2026-08-04](./2026-08-04.md) - Aligned Windows brand names top-left and prices bottom-right in the summary grid.
- [2026-08-04](./2026-08-04.md) - Removed excess spacing between Windows brand prices and the collapse control.
- [2026-08-04](./2026-08-04.md) - Restored complete Wardrobe Panels results, paginated the active Inspiration Gallery catalog, and removed cold-load grid refresh glitches.
- [2026-08-03](./2026-08-03.md) - Added the WhatChimp connector and separated visible inspiration tags from search-only keywords.
- [2026-08-01](./2026-08-01.md) - Replaced bright Ceiling and Space Designer room subcategory artwork with the approved warm architectural palette.
- [2026-07-30](./2026-07-30.md) - Updated Homeowner category artwork for Architecture, Railings, and Wardrobe Panels, and removed the home Inspiration Gallery carousel fallback image set.
- [2026-07-29](./2026-07-29.md) - Fixed Fabricator Profile back navigation, added review OTP support, reduced Inspiration Gallery memory pressure, suppressed transient Firebase Storage image-load noise in Crashlytics, and added iOS build 32 routing coverage GeoJSON.
- [2026-07-27](./2026-07-27.md) - Refreshed only the Homeowner homepage Main Gates category icon and aligned Verified Fabricator directory cards with the homepage card sizing.
- [2026-07-25](./2026-07-25.md) - Simplified login to WhatsApp-only OTP, retired the older multi-page authentication journey, restored selected home category icons, updated estimate dimension labels, aligned WhatsApp delivery with the Meta authentication template, and refined Windows estimate visuals and completion.
- [2026-07-23](./2026-07-23.md) - Aligned Inspiration Gallery routing with canonical category and Window filter tags.
- [2026-07-22](./2026-07-22.md) - Exported verified Android release packages and a signed App Store IPA for Homeowner version `1.5.1`.
- [2026-07-21](./2026-07-21.md) - Restored approved public Fabricators in the Homeowner dashboard row.
- [2026-07-20](./2026-07-20.md) - Refreshed My Profile, added Build and Renovation journeys, and aligned public Fabricator profiles with the private-contact policy.
- [2026-07-18](./2026-07-18.md) - Implemented the Homeowner Build Boards page layout and workflow, featuring centered and bottom-right "+" buttons and a step-by-step questionnaire design wizard.
- [2026-07-17](./2026-07-17.md) - Changed the homeowner home category panel to a 3-column, 4-row grid with larger icons.
- [2026-07-16](./2026-07-16.md) - Disabled homeowner story package initialization, added feet-plus-inches entry mode, refined home category icon spacing, changed home categories to a two-row horizontal scroller, and promoted estimate sub-categories to main home categories.
- [2026-07-15](./2026-07-15.md) - Added inspiration description HTML fallbacks, converted homeowner estimate choosers with PNG assets to stop hard-depending on SVGs, and deferred the homeowner story rails.
- [2026-07-14](./2026-07-14.md) - Rendered approved inspiration `descriptionHtml` headings in product details.
- [2026-07-13](./2026-07-13.md) - Normalized fallback marketplace scope labels across homeowner bid chat, project summary, and messaging surfaces.
- [2026-07-11](./2026-07-11.md) - Added a full homeowner offline-first master plan covering estimates, drafts, designs, assets, and the inspiration gallery.
- [2026-07-10](./2026-07-10.md) - Changed homeowner marketplace bid posts to store only one shared `FWC-*` routing code for fabricator matching.
- [2026-07-09](./2026-07-09.md) - Changed the homeowner product-details hero carousel to fit images by height instead of cropping with cover.
- [2026-07-08](./2026-07-08.md) - Added app-local OTP launch profiles for homeowner emulator, real-device, test-number, and real-number runs.
- [2026-07-07](./2026-07-07.md) - Corrected the homeowner migration docs to reflect the remaining core-boundary cleanup lane.
- [2026-07-06](./2026-07-06.md) - Started the homeowner estimates and remaining-features clean-architecture migration lane.
- [2026-07-05](./2026-07-05.md) - Enforced Architecture floor-plan locking in the homeowner inspiration detail viewer.
- [2026-07-04](./2026-07-04.md) - Aligned homeowner OTP finalization with the shared canonical phone identity contract.
- [2026-07-03](./2026-07-03.md) - Pointed the homeowner backend docs to the new shared Firebase contract tree and app-specific migration rules.
- [2026-07-02](./2026-07-02.md) - Completed homeowner OTP-only auth, guest-first browsing, login-first guest OTP sheets, and stricter resolver-backed homeowner session hardening.
- [2026-07-01](./2026-07-01.md) - Resynced the homeowner Firebase rule mirrors to the shared root project rules.
- [2026-06-30](./2026-06-30.md) - Reworked homeowner proposal review, accept and reject actions, and shared bid chat integration on the supported app path.
- [2027-06-30](./2027-06-30.md) - Introduced app-specific changelog tracking and aligned future work to the shared Flutter architecture rules.

## Rules

- Update this folder whenever homeowner app code, UX, or behavior changes.
- Add new day files in `YYYY-MM-DD.md` format.
- Keep entries end-user first and include verification status.

- [2026-09-05](./2026-09-05.md) - Consolidated bug report fixes and shared validation.
