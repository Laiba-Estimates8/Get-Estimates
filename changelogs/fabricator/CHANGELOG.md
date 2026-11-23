# Fabricator App Changelog

This folder tracks day-wise changes for `apps/fabricator-app`.

## Latest Entries

- [2026-11-23](./2026-11-23.md) - Unified Business overview with colorful stats, pinned the restored search header, added 3D shortcuts and matched the Homeowner gallery icon.

- [2026-11-20](./2026-11-20.md) - Added a glassmorphic graph-based homepage in the existing app palette and installed it on Vivo Y21.

- [2026-11-04](./2026-11-04.md) - Prepare patched Firebase TLS dependencies and minimum Flutter/Dart requirements; release rollout pending.

- [2026-10-16](./2026-10-16.md) - Aligned dedicated reviewer verification to canonical approved status; public listing remains hidden.

- [2026-10-15](./2026-10-15.md) - Prepared iPad simulator App Review tests and a private dedicated Fabricator reviewer account; runtime result recorded in the daily entry.

- [2026-09-14](./2026-09-14.md) - Restored the local Fabricator Android release keystore and signing metadata path so the repo’s existing Gradle release gate can proceed to the next packaging step.

- [2026-09-10](./2026-09-10.md) - Delivered complete gallery loading, faster verification uploads, and reliable photo/video status workflows.
- [2026-09-09](./2026-09-09.md) - Removed the duplicate native logo frame, clarified professional role descriptions, moved WhatsApp OTP feedback inline, enabled simulator review login, aligned the shared inspiration journey, and matched Homeowner back-button styling.
- [2026-09-07](./2026-09-07.md) - Added Projects scroll clearance above the navigation bar; rechecked local image AI, which remains unreliable.

- [2026-09-01](./2026-09-01.md) - Unified Fabricator and Designer inspiration images behind a persistent thumbnail-first cache.
- [2026-08-29](./2026-08-29.md) - Simplified Fabricator and Designer launch profiles to Debug, Profile, and Release.
- [2026-08-29](./2026-08-29.md) - Distinguished WhatsApp code delivery from completed verification and made Fabricator/Designer number editing abandon stale OTP sessions.
- [2026-08-28](./2026-08-28.md) - Added shared nine-category Architect design uploads with conditional subcategories and typed draft metadata.
- [2026-08-27](./2026-08-27.md) - Connected Fabricator and Architect OTP requests to Firebase App Check while preserving production enforcement.
- [2026-08-26](./2026-08-26.md) - Routed Fabricator and Designer role choices directly to their guest dashboards while retaining action-gated login.
- [2026-08-26](./2026-08-26.md) - Refreshed the Fabricator and Designer role chooser, removed a redundant login popup, and fixed Android document selection.
- [2026-08-25](./2026-08-25.md) - Reused the Fabricator profile surface for Architect profiles with Architect-specific workspace data.
- [2026-08-25](./2026-08-25.md) - Audited Fabricator and Architect dashboard similarity, navigation, data loading, and architecture boundaries.
- [2026-08-25](./2026-08-25.md) - Restored current Android debug builds and emulator launch verification.
- [2026-08-17](./2026-08-17.md) - Updated Fabricator Inspiration Gallery cards to prefer optimized thumbnail assets.
- [2026-08-06](./2026-08-06.md) - Matched Fabricator inspiration gallery loading with Homeowner behavior and scoped filter tags to the selected category.
- [2026-08-04](./2026-08-04.md) - Made Fabricator estimate dropdown controls use the full field width.
- [2026-08-04](./2026-08-04.md) - Verified Wardrobe Panels gallery filtering for direct and compatible product records.
- [2026-08-03](./2026-08-03.md) - Separated visible inspiration tags from search-only keywords.
- [2026-07-30](./2026-07-30.md) - Added public lead chat images, a role-scoped app-review login, Homeowner-aligned empty gallery previews, and swipe or compact floating-button Fabricator status capture.
- [2026-07-27](./2026-07-27.md) - Updated the Fabricator homepage Bids action icon with the provided gavel artwork.
- [2026-07-25](./2026-07-25.md) - Aligned shared WhatsApp OTP delivery with the Meta authentication template.
- [2026-07-24](./2026-07-24.md) - Aligned the Fabricator inspiration gallery with the shared direct category and structured tag contract.
- [2026-07-23](./2026-07-23.md) - Aligned FlutterFire dependencies for iOS release resolution and hardened Android release-signing configuration.
- [2026-07-20](./2026-07-20.md) - Added the audit security and reliability remediation alongside the splash, OTP, gallery, profile, home, and registration-upload refinements.
- [2026-07-16](./2026-07-16.md) - Disabled fabricator story package initialization and commented the remaining story DI and notification hooks in place.
- [2026-07-15](./2026-07-15.md) - Restored the Fabricator subscription feature slice, reconnected subscription routes, brought back the profile subscription badge and payment flow, and deferred the fabricator story rail.
- [2026-07-13](./2026-07-13.md) - Moved the Fabricator edit-profile save action to the end of the form and added category and city details inside the edit screen.
- [2026-07-10](./2026-07-10.md) - Simplified the shared fabricator work-category contract so verification now stores only one authoritative `FWC-*` code.
- [2026-07-09](./2026-07-09.md) - Fixed fabricator logout guest routing, finished the remaining Fabricator go_router cleanup, changed support entry points to open a real messages inbox first, made Fabricator bid-chat threads load from real vendor message activity, aligned the Fabricator inbox and support chat UI with the Homeowner messaging style, and reordered the Fabricator profile page to match the Homeowner settings flow.
- [2026-07-08](./2026-07-08.md) - Added app-local OTP launch profiles for fabricator emulator, real-device, test-number, and real-number runs.
- [2026-07-07](./2026-07-07.md) - Documented the cross-app bid proposal flow completion plan and remaining fabricator submit/notification work.
- [2026-07-06](./2026-07-06.md) - Added WhatsApp-first OTP with third-attempt phone fallback and hybrid session persistence.
- [2026-07-04](./2026-07-04.md) - Enabled Android release shrinking, stabilized fabricator verification permissions, aligned shared Firebase ownership, and split fabricator support into its own support queue with a richer live chat entry flow.
- [2026-07-03](./2026-07-03.md) - Refreshed the fabricator migration checklist and created an independent-agent prompt pack for the remaining clean-architecture work.
- [2026-07-02](./2026-07-02.md) - Migrated the fabricator app shell to `go_router`, added `GetIt`, removed the service layer, and moved the first auth and bid flows onto use cases.
- [2026-07-01](./2026-07-01.md) - Resynced the fabricator Firebase rule mirrors to the shared root project rules.
- [2026-06-30](./2026-06-30.md) - Implemented end-to-end phone auth, OTP recovery, Firestore account routing, and verification submission for fabricators.
- [2027-06-30](./2027-06-30.md) - Introduced app-specific changelog tracking and aligned future work to the shared Flutter architecture rules.

## Rules

- Update this folder whenever fabricator app code, UX, or behavior changes.
- Add new day files in `YYYY-MM-DD.md` format.
- Keep entries end-user first and include verification status.

- [2026-09-05](./2026-09-05.md) - Consolidated bug report fixes and shared validation.
