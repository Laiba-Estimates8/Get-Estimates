# Fabricator and Architect / Designer: detailed source review

Reviewed: 9 September 2026. Scope: local Get Estimates checkout, primarily `apps/fabricator-app/lib`, its manifest, and selected root Firebase backend files. This is a product and implementation inventory, not a live production certification or exhaustive security audit. No application code was changed, tests run, APK installed, purchase made, or production data queried. The configured graph service returned no indexed projects, so inspection used direct source reads. Old memory supplied research leads; current source overrides it.

## 1. Product identity

Both experiences are in one Flutter application: `apps/fabricator-app`. Fabricator serves fabrication businesses; Architect/Designer serves design professionals and studios. The UI commonly says Designer while backend role keys, route names and collections use architect. The professional role model accepts architect and designer as the Designer role. Manifest version: `1.0.829+3`; Dart SDK constraint: `^3.11.0`. These values describe the checkout, not an installed or store release.

## 2. Access and onboarding

- Splash, onboarding, role selection, phone entry, OTP verification, sign-in, reset-password and change-password surfaces exist.
- The old standalone sign-up form route is commented out in the router; a source file alone does not mean a reachable flow.
- Authentication calls `requestHybridOtp` and `verifyHybridOtp`, supports custom-token sign-in, and includes App Check retry handling.
- Shared access decisions distinguish guest, unavailable account data, wrong role, incomplete identity, verification required, approval pending, rejection and approval.
- Complete identity means nonempty full name and city in the shared professional access model.
- Public destinations allow browsing. Profile-view/authenticated-only policies still check authentication, role and identity. Verified-only destinations additionally require approval.
- Architect dashboard, inspiration and settings have guest-readable entry paths. Catalogue, projects and other actions use protected access. Architect profile-view destinations have a separate policy.
- Architect sign-out preserves the architect role choice and clears its active workspace session.

## 3. Verification

Fabricator form: company name, company person name, NTN number, fabricated work category, contact person name, contact mobile, business location, and registration/license documents. It supports multiple selected documents and draft restoration. Verification data is read from `fabricators_verification`.

Architect form: full name or studio name, professional registration number, years of experience, contact phone and credential document. The repository schema also contains studioName, qualification and location, but the inspected form currently sends these three values empty. Do not describe them as separate completed form inputs.

Architect credential files must be nonempty and at most 10 MB. The repository maps PDF, PNG and JPEG content types. A server-recorded upload lease precedes upload; a transaction attaches the lease to a pending verification submission. Revision checks prevent overwriting a changed submission. Existing submitted/approved applications cannot simply be resubmitted; rejected/not_submitted states are eligible. Root backend includes orphan lease cleanup. The app cannot grant its own approval.

## 4. Fabricator home and navigation

The home screen includes profile access, story/status entry, notifications/messages entry points, inspiration content, Bids on Estimate, and Let's Calculate. Shared navigation has Home, Estimates, Bids, Projects and Profile concepts. Main functional areas include project opportunities, submitted bids, customer chat, saved estimates/designs, project records, profile, past projects, subscription and support.

Let's Calculate currently opens a coming-soon sheet. The route guard explicitly redirects 17 calculation routes: category selection, doors/gates, wardrobe panels, aluminum panel steps, space designer, safety-grill steps, main-gate calculation and window calculation steps. Treat these as dormant implementation, not a released calculator suite.

## 5. Fabricator bidding

Open opportunities and submitted bids use Firebase callable endpoints. Marketplace source requires city and work category for matching. Project context can include title, customer, size, quantity, frame/openable/material specifications, budget and an existing response. The actual fields shown depend on the project data.

Submission includes project ID, quoted PKR amount, proposal text and an operation ID. Backend requires a positive amount and nonempty proposal. The UI recommends 50 description characters; this recommendation is not the same as a 50-character backend minimum. The submitted-proposal surface is read-only. Bid chat is scoped to project/vendor identity and checks the signed-in provider. Report/block pathways are present. Outbox support and pending-sync feedback distinguish queued work from confirmed delivery.

Key endpoints: listFabricatorOpenBidProjects, getFabricatorBidProjectContext, submitFabricatorBid, listFabricatorSubmittedBidProjects, getFabricatorBidChatMessages and sendFabricatorBidChatMessage.

## 6. Fabricator profiles and past work

Profile data includes name, phone, email, city, about text, profile image, work category, verification, public slug/share URL and review aggregates. Separate public and homeowner review data exist. Profile settings provide subscription, conditional payment details, FAQ, support, privacy, terms, deletion information, logout, deletion request and Light/Dark/Auto themes.

Past-project records contain title, summary, detailed description, location, start/completion dates, price label, tags, images, display order and a publish-on-profile flag. List, detail, editing and reordering implementations exist. They use `fabricators/{uid}/past_projects`.

## 7. Estimates and inspiration

Inspiration supports gallery browsing, product details, full-screen images, wishlist operations, cached content and pagination. Saved-estimate structures contain design identity, title, dates, folder icon and window estimate data. Estimate preview has fallback imagery and example window labels when real detail is unavailable.

Important: `fabricator_estimates_page.dart` appends fixed sample estimates and sample design titles to saved data, including examples such as Villa Windows and Office Renovation. A visible record is therefore not automatically a real customer record.

The estimate-save data source writes `saved_estimates` and a notification. Its `publishSavedProject` method only creates a notification saying a project was posted; that method itself does not write a marketplace listing. Do not use this notification as proof of publication.

## 8. Fabricator subscription and payment

The plan UI supports monthly/yearly intervals, configured plan prices/product IDs, store-localized prices, purchase and restore, subscription/trial dates and status messaging. UI text refers to a three-month trial; actual entitlement must be read from authoritative subscription data. The default selection is silver_monthly, not evidence of every currently available commercial plan.

Store receipts are submitted to `verifyFabricatorStoreSubscription`; a failed verification shows that no access was granted. A separate payment-proof path reads payment configuration, accepts proof submission through `submitFabricatorSubscriptionPaymentRequest`, and exposes request history and resubmission. The data layer also supports cancel-at-period-end preference updates. An app preference update should not be assumed to cancel a store-managed subscription without verifying its platform flow.

Relevant collections: fabricator_subscriptions, fabricator_subscription_payment_requests and app_config. Current prices, enabled products, actual payment-account details, successful store purchases and live entitlement activation were not queried.

## 9. Architect workspace

The shell contains dashboard, homeowner messages, projects, profile/settings, Portfolio Studio, Catalogue, services/rates, design upload, inspiration gallery and a professional profile view. Bottom navigation renames Estimates to Catalogue; Leads is explicitly hidden as a bottom tab, while homeowner messages remain accessible through other entry points. The drawer includes dashboard, portfolio, catalogue, inspiration, upload, coming-soon calculation and settings.

Architect profile reuses shared Fabricator profile/settings surfaces with role-specific data. Workspace data contains identity/profile information, specialties, service rates, portfolio documents, projects and designs. It persists locally and under `users/{uid}.architectWorkspace`; server projection code maintains `architect_public_profiles` using user and verification state.

## 10. Architect catalogue and design upload

- Create/edit a design with 1–12 pictures and a cover image.
- Required title and description; rich description HTML also persists.
- Main category, applicable subcategory, category-specific tags and search keywords.
- Validation rejects unknown category/subcategory combinations and tags outside the selected taxonomy.
- Draft records use `product_drafts`, with owner/role, title, ordered images, cover/thumbnail aliases, storage paths and category metadata.
- Catalogue and upload UI distinguish submission/review from approved content. A draft is not proof of publication.
- Edit, description update, preview and deletion implementations exist.
- Submission journals and deterministic upload paths support retry without treating every retry as a new design.

Current taxonomy has 12 categories:

| Category ID | Label | Subcategories |
|---|---|---|
| main_gate | Main Gates | None |
| entrance_door | Entrance Doors | None |
| room_door | Room Doors | None |
| windows | Windows | Sliding, Open Hinged, Fixed; optional |
| railings | Railings | None |
| safety_grills | Safety Grills | None |
| kitchen_cabinets | Kitchen Cabinets | None |
| clothing_wardrobe | Clothing Wardrobe | None |
| wardrobe_panels | Wardrobe Panels | None |
| space_designer | Space Designer | Room type required |
| ceilings | Ceilings | Room type required |
| architecture | Architecture | 5 Marla, 8 Marla, 10 Marla, 1 Kanal, 2 Kanal; optional |

Room options: Kitchen, Living Room, Bedroom, Home Office, Bathroom, Dining Room, Study Room, Restaurant, Gaming Room, Office, Attic and Toilet. The generated taxonomy source contains the complete category-specific tag vocabulary. Earlier seven-category notes are obsolete for this checkout.

## 11. Architect projects, portfolio and rates

Projects support title, client/location, status, plain/rich description, and up to eight visuals in the current form. Search, editing, deletion, pull-to-refresh and pending-upload UI exist. Display status groups are Pending, Active and Closed, with normalization of older labels. Deleting a project also removes its presentation entry in the workspace.

Uploads are queued with operation IDs, staged files, captured user sessions and cloud receipts. Retry/discard controls exist. Cloud conflict detection preserves local work instead of overwriting a changed project. Workspace recovery has dedicated use cases, Cubit and widgets.

Portfolio Studio lists imported portfolio documents, supports search, title editing and deletion, and previews PDFs inside the app. Non-PDF documents have a limited preview message recommending PDF for homeowner presentation.

Services allow adding/editing/deleting named offerings with starting-rate text, such as 3D interior visualization. Workspace also retains complete-design and drawings rate fields. These are service/profile rates, not proof of a functional automated calculator or customer checkout.

## 12. Architect homeowner inquiries and subscription

Inquiries are read from architect_inquiries filtered to architectUid and sorted by last-message/creation time. Records include homeowner identity, project title/type, location, description, optional area, status, timestamps and unread state. Tapping an inquiry opens chat directly. This is a separate flow from Fabricator bid marketplace chat.

Architect subscription UI reads architect_subscriptions and shows membership/trial status and dates. It directs users to Office Suite/support/account management for trial or activation. It is not the same purchase interface as Fabricator store billing.

## 13. AI, stories and notifications

Architect image analysis uses local Ollama, default model gemma3:4b, through localhost port 11434. It is explicitly blocked outside debug builds. It generates a description, visible features and specifications to confirm; it is not a production cost estimator. Source limits downloaded/local images to 20 MB and resizes images before inference. Actual model connectivity was not tested.

Fabricator story/status capture integrates shared stories/media packages, camera and media picking. The inspected recent-gallery service returns an empty thumbnail result, resolves asset IDs to null and has an empty openSettings method; its native picker is implemented. Therefore a complete recent-media strip cannot be inferred from the camera page alone.

Notifications use Firebase Messaging, local notifications, per-user token persistence, notification documents, read-state updates and destination routing. Notification routes explicitly allow Architect. Device permission prompts and delivery were not exercised.

## 14. Backend and architecture

Feature-first Flutter code uses presentation pages/Cubits, domain contracts/use cases, data repositories and data sources. Dependencies include Flutter BLoC, GetIt, GoRouter, Firebase Auth/Firestore/Functions/Storage/Messaging/App Check, Hive and SharedPreferences. Shared chat/media/stories packages connect the roles. ArchitectWorkspaceStore still has substantial singleton/ChangeNotifier responsibilities, so migration is mixed rather than universally complete.

Root firestore.rules, firestore.indexes.json and storage.rules govern shared backend access. Principal data areas include users, fabricators, fabricators_verification, architect_verification, designer_kyc_upload_leases, architect_public_profiles, product_drafts, architect_inquiries, bid_projects and vendor chats, fabricator_public_threads, support_threads, saved_estimates, notifications, subscriptions, payment requests and review collections.

## 15. Source-confirmed concerns and validation limits

1. Calculator entry is coming soon and calculation routes are disabled.
2. Fixed sample estimates/designs are mixed into the saved-items screen.
3. Local AI is debug-only.
4. Recent-gallery helper methods are partly placeholders.
5. Support history reads ascending createdAt with a limit of 200 and no request cursor; this can exclude newer messages after a long history.
6. Reading support calls ensureSupportThread, which sets status=open; viewing a closed thread can reopen it.
7. Support role resolution chooses Fabricator first if that role or a fabricator document exists; it does not accept the currently selected role, so dual-role accounts can route unexpectedly.
8. Account-deletion source explicitly deletes homeowner support roots, while provider support roots are not included in the inspected cleanup paths. Provider cleanup requires a focused regression before claiming complete deletion.
9. Architect naming differs between UI and backend, and some legacy surfaces still say Architect.
10. Several integration claims require runtime proof: OTP, approval refresh, catalogue publication, uploads across restart/account switch, customer chat, push, payments, restore/expiry, deletion and Android/iOS visuals.

Unit/widget test files cover authentication/access, routing, bids/chat, profile, subscriptions, gallery, notifications, outbox, uploads, taxonomy, rich descriptions and recovery. Their presence is not a passing result. No test suite was executed for this read-only review.

## 16. Primary evidence files

- apps/fabricator-app/pubspec.yaml
- apps/fabricator-app/lib/core/router/route_names.dart
- apps/fabricator-app/lib/core/router/route_guards.dart
- apps/fabricator-app/lib/core/router/app_router.dart
- apps/fabricator-app/lib/features/auth/domain/usecases/resolve_professional_access_usecase.dart
- apps/fabricator-app/lib/features/auth/presentation/pages/fabricator_verification_page.dart
- apps/fabricator-app/lib/features/auth/data/repositories/architect_verification_repository.dart
- apps/fabricator-app/lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart
- apps/fabricator-app/lib/features/architect_workspace/presentation/pages/architect_workspace_shell_page.dart
- apps/fabricator-app/lib/features/architect_workspace/data/architect_workspace_store.dart
- apps/fabricator-app/lib/features/architect_workspace/domain/architect_design_taxonomy.dart
- apps/fabricator-app/lib/features/architect_workspace/domain/design_upload.dart
- apps/fabricator-app/lib/features/architect_workspace/domain/project_uploads.dart
- apps/fabricator-app/lib/features/architect_workspace/data/ollama_image_analysis_repository.dart
- apps/fabricator-app/lib/features/estimates/saved_estimates/presentation/pages/fabricator_estimates_page.dart
- apps/fabricator-app/lib/features/estimates/shared/data/datasources/estimate_publish_remote_datasource.dart
- apps/fabricator-app/lib/features/subscription/presentation/pages/fabricator_subscription_plans_page.dart
- apps/fabricator-app/lib/features/subscription/data/repositories/fabricator_store_billing_repository_impl.dart
- apps/fabricator-app/lib/features/subscription/data/repositories/architect_subscription_repository_impl.dart
- apps/fabricator-app/lib/features/stories/data/services/fabricator_recent_gallery_service.dart
- backend/firebase/functions/src/fabricator_bid_marketplace.ts
- backend/firebase/functions/src/fabricator_bid_submission.ts
- backend/firebase/functions/src/fabricator_support.ts
- backend/firebase/functions/src/designer_public_projection.ts
- backend/firebase/functions/src/account_deletion.ts

The companion source inventory lists every local Dart file, test file, and route constant found during this review. Inventory inclusion only means a file/constant exists, not that its feature is reachable or complete.
