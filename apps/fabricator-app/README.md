# APP (Flutter)

This repository contains the Flutter frontend for the APP project, including onboarding/auth flows and Home Owner role pages.

## Run

- Install dependencies:
  - `flutter pub get`
- Run on desktop (Windows):
  - `flutter run -d windows`
- Build release APK:
  - `flutter build apk --release`

## Main Home Owner Flows

- Home dashboard
- My Estimates / My Designs
- My Projects
- Notifications
- Profile / Edit Profile
- Help / Live Chat
- Let's Calculate category flows

## Recent Implemented Changes

### Business Overview

- The Fabricator homepage groups its heading, period filters, activity graph and summary counts in one card, without nested stat boxes.
- Summary totals use distinct blue, gold and purple accents with vertical-bar, donut and sparkle graphics.
- The top header restores the previous avatar, expandable gallery search, messages and notification layout while retaining the updated homepage below it.
- The header stays fixed at the top while homepage sections scroll beneath it.
- Find leads and Calculate use transparent 3D illustrations in emerald, ivory and gold. Inspiration uses the same white gallery SVG on green as the Homeowner app.


### Navigation And Routing

- Removed unreachable routes/pages:
  - `login_signup_page_two_choose_role.dart`
  - `fabricator_interface_page.dart`
  - `architect_interface_page.dart`
  - `onboarding_page_four.dart`
- Added and wired routes:
  - `homeOwnerEstimates`
  - `homeOwnerProjects`
  - `homeOwnerSpaceDesigner`

### New Pages

- Added `HomeOwnerEstimatesPage` with:
  - My Estimates / My Designs toggle
  - live search filtering
  - empty search state
- Added `HomeOwnerProjectsPage` (My Projects).
- Added `HomeOwnerSpaceDesignerPage` (from Figma node `2085:3839`) and wired from Let's Calculate -> Space Designer.

### UI/UX Fixes And Enhancements

- Help page: improved bottom layout and fixed bottom nav behavior on larger screens.
- Edit Profile: hide save/bottom nav when keyboard opens to prevent overlap.
- Vetting popup: prevented auto-opening dropdown on popup open.
- Splash screen assets updated:
  - logo -> `logo_page1.png`
  - circular background -> `Ellipse 12.png`
- Profile: Contact Support now opens Live Chat.
- Notification header aligned/style matched with Estimates/Projects header style.
- Back buttons improved to be reliable:
  - pop if route exists
  - fallback to Home when needed (Estimates/Projects/Notification headers)
- Logout now sends user to splash and clears route stack.
- Home estimate cards restyled to match My Estimates visual system.
- Home estimate cards responsiveness fixed (moved from fixed-aspect grid behavior to list pattern).
- On estimate selection pages, buttons are no longer preselected by default.
- Projects card budget text is now center aligned.

### Performance And Code Cleanup

- Removed dead imports and orphan image assets.
- Isolated text-input rebuild hotspots:
  - Live Chat input state
  - Change Password confirm button state
  - Phone Number screen unnecessary rebuild removal
- Standardized duplicated Home Owner bottom nav into reusable widget:
  - `lib/presentation/widgets/home_owner_bottom_nav.dart`

### APK Size Change

- Previous release APK: `65.14 MB`
- Current release APK: `64.85 MB`
- Reduction: `0.29 MB`

## Team Workflow Rule

- Before any GitHub commit, update `README.md` with the relevant latest changes first.
- Commit only after README is updated.

## Shared Firebase Backend

This app uses the shared GetEstimates Firebase backend.

- Shared schema, security model, index catalog, compatibility tracking, and backend migration rules are documented at:
  - `E:\Get-Estimates\backend\firebase\README.md`
  - `E:\Get-Estimates\backend\firebase\apps\fabricator-app.md`
- App-local Firebase bootstrap files may stay in this app for platform setup.
- Shared collections, Firestore schema, rules, indexes, Storage rules, and cross-app backend contracts are governed from the repo root first.
- Shared Firestore rules, shared Firestore indexes, and shared Storage rules are now managed only at the repo root to avoid drift.
- If backend contract changes are needed from this app, go back to the repo root and edit the authoritative shared file there first:
  - `E:\Get-Estimates\firebase.json`
  - `E:\Get-Estimates\.firebaserc`
  - `E:\Get-Estimates\firestore.rules`
  - `E:\Get-Estimates\firestore.indexes.json`
  - `E:\Get-Estimates\storage.rules`
  - `E:\Get-Estimates\storage.cors.json`
- Keep the change scoped to the shared contract your slice actually needs and do not mix in unrelated rule behavior for other apps.

Follow the clean Flutter architecture standard from `agent-rules-skills/architecture/ARCHITECTURE.md` when restructuring or migrating Flutter code in this app.

## Latest Cleanup And Stability Update

### Safe Code Cleanup

- Removed unused/orphan files from layout/theme and old data/pipeline modules.
- Removed export shim file `home_owner_window_estimate_page.dart` and routed directly to `home_owner_visualize_page.dart`.
- Kept UI/UX unchanged while reducing dead code and maintenance overhead.

### Navigation Safety Improvements

- Added shared route argument parser helper:
  - `lib/core/navigation/route_args.dart`
- Hardened route argument parsing in router and flow pages to avoid runtime cast crashes from invalid argument shapes.
- Added safe fallback parsing for strings, ints, bools, and list arguments.

### Runtime Robustness Fixes

- Replaced risky render object casts with guarded type checks before using `RenderBox`.
- Removed selected unsafe `value!` dropdown callbacks in estimate details flow.
- Improved localization key lookup fallback to avoid crashes on missing keys.

### Build Status

- Release testing APK exported to:
  - `Testing apk/Estimates[2026-03-19]test.apk`

## Backend Readiness Update

- Added full React scaffolds for future backend-connected surfaces:
  - `web-app` (customer website)
  - `admin-panel` (admin/support panel)
- Wired Firebase SDK in both apps (Auth + Firestore + Storage bootstrap files).
- Added starter Firebase service modules for:
  - inspiration gallery reads/uploads
  - bids listing
  - support thread read/create/status update
- Added per-app `.env.example` templates for web SDK configuration.
- Kept Hosting setup aligned with current Firebase config:
  - `web-app/dist` -> hosting target `website`
  - `admin-panel/dist` -> hosting target `admin`
- Added backend handoff guide:
  - `docs/backend-readiness.md`
- Added Firebase auth service wrappers for immediate integration:
  - `lib/data/services/firebase_auth_service.dart` (Flutter)
  - `web-app/src/firebase/auth.js` (Website)
