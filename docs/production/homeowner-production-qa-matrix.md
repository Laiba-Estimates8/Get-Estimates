# Homeowner Production QA Matrix
Use a staging Firebase project cloned from production structure. Seed synthetic users and products only. Production verification is read-only unless a separately approved migration/runbook exists.

For every row, record build number, platform/device, user UID/role, timestamp, result, screenshot/video, Firestore document IDs, and defect link.

## Authentication And Account Lifecycle

| Scenario | Required result |
| --- | --- |
| Guest launch and browse | Home, categories, gallery, legal content, and profile settings work without a fabricated email or profile. |
| New homeowner WhatsApp OTP | One Auth user and one canonical `users/{uid}` record are created with `homeOwner`, phone, name, and city. |
| New homeowner SMS fallback | Fallback appears only when allowed; completion creates the same canonical profile contract. |
| Existing homeowner login | Resolves the existing UID; no duplicate user/profile/phone-index record. |
| Sign-in phone has no account | Profile-completion path is offered only when intended and completes as signup. |
| Existing phone used for signup | Explicit account-exists state; temporary Auth user is cleaned up. |
| Legacy account migration | Phone is attached, index updated, temporary user removed, custom-token session restored. |
| Phone conflict | Login is blocked with a recoverable support-facing error; no data is overwritten. |
| Resend/cooldown | Limits, WhatsApp-to-SMS fallback, background/foreground restoration, and expired sessions behave consistently. |
| Logout/login | User-scoped local data is isolated; guest data is not leaked into another account. |
| Account deletion | Request enters recovery state, login cancels during recovery, scheduled cleanup removes owned data after expiry. |
| Multi-role account | Existing roles are preserved and the requested public role is appended canonically. |

## Home, Profile, Messaging, And Fabricators

| Scenario | Required result |
| --- | --- |
| Home category grid | Exactly 12 categories, correct icons/labels/order, light/dark mode, no clipping. |
| Avatar/profile identity | Home avatar and Profile Settings show the same signed-in user image/name; guest state has no fake email/About content. |
| Verified fabricators | Initial list renders promptly, stays at the intended scroll position, filters by working category, and opens profile/message correctly. |
| Fabricator profile | Verified badge, story ring/status, rating, portfolio, message action, and privacy-safe fields are correct. |
| Messages list | Cached list appears immediately, remote refresh merges without duplicate or late-jump rows, avatar/name actions follow contract. |
| Notifications | Badge placement/count, foreground/background open, deep link, read state, and duplicate prevention pass. |
| Floating back | Present on required pages, fixed while scrolling, borderless in both themes, and returns to the correct route. |

## Category Routing And Estimates

Run each estimate in normal My Estimates mode and, where enabled, Build Board mode.

| Category | Required result |
| --- | --- |
| Main Gates | Gallery -> dimensions -> pillar/automation -> summary; product-specific automation/with-pillar/without-pillar rate selected correctly. |
| Entrance Doors | Gallery -> one dimensions input per axis -> summary; product Price/SFT x area. |
| Room Doors | Same as Entrance Doors with correct category filtering and product rate. |
| Windows | Gallery tags preselect operation/glazing/panels; Aluminum only; single default; double enables four Georgian designs; Sliding Mesh, Hinged Zigzag Fly Mesh, Fixed no panel selector; V2 formula total is reproducible. |
| Railings | Gallery -> dimensions -> summary; correct product Price/SFT x area and no cross-category products. |
| Safety Grills | Gallery -> dimensions -> summary; correct product Price/SFT x area and no cross-category products. |
| Wardrobe Panels | Gallery -> dimensions -> summary; product Price/SFT x area; no Pricing V2 panel dependency. |
| Ceilings | Gallery -> dimensions -> summary; product Price/SFT x area. |
| Kitchen Cabinets | Browse/save only; no estimate CTA or manage-price eligibility. |
| Clothing Wardrobe | Browse/save only; no estimate CTA or manage-price eligibility. |
| Space Designer | Browse/save only; no estimate CTA or manage-price eligibility. |
| Architecture Home | Plot-size gallery, product details, asset pricing/purchase, transaction history; excluded from generic inspiration entry point where specified. |

For every priced estimate, compare the app result to an independently calculated fixture. Missing required product price must fail closed with a useful message rather than silently using a generic rate.

## Build Boards And Renovation

| Scenario | Required result |
| --- | --- |
| Create/rename/duplicate/delete board | App-styled dialogs, confirmation for deletion, immediate UI update, no overflow/assertion. |
| Build from Scratch folders | Architecture, Main Gate, Entrance Door, Room Door, Window, Railing, Safety Grills, Ceilings, Estimation in approved order. |
| Board estimate creation | Product selection and measurements lead to summary with Save in your board and Download & Share only; shell nav hidden. |
| Board estimate persistence | Saved only to the board; absent from My Estimates, profile count, home shortcut, Firestore sync queue, and duplicate notifications. |
| Board estimate completion | Returns immediately to the source board/category; edit, delete, download, and share work. |
| Reused dimensions | Prior dimensions are loaded only for the intended board/category/estimate and never bleed to another user/category. |
| Estimation widget | Shows total board budget, expands to accurate per-category details, and updates after edit/delete. |
| Renovation & Designs | All 12 category galleries are view/save-only; no estimate CTA. |
| Renovation design persistence | Saved only inside the renovation board; absent from My Designs and unrelated user scopes. |

## Cross-App And Firebase

| Actor/system | Required result |
| --- | --- |
| Admin | All 12 main modules and exact category/subcategory filters; published products appear only in canonical category. |
| Admin MA&G | Access to all main category modules and all inspiration products; role-specific dashboard uses real catalog metrics. |
| Admin pricing | Manage Prices table only for eligible categories; Main Gate has three rates, other eligible non-Windows categories Price/SFT, Windows uses V2; update state persists. |
| Draft publishing | Required category metadata enforced; Window subcategory/glazing/Georgian/panel contract enforced before publish. |
| Fabricator app | Public profile, working categories, stories, messaging, bids/projects, and privacy projection interoperate with homeowner reads. |
| Office Suite | Assigned role can read/write only approved operational collections; actions are visible to admin/homeowner where expected. |
| Firestore rules | Guest/homeowner/fabricator/MA&G/finance/admin allow/deny matrix matches tests. |
| Storage rules | Upload/read/delete ownership and public-projection behavior match tests; no cross-user overwrite. |
| Offline/reconnect | Cached content appears promptly; queued supported writes sync once; conflicts do not duplicate records. |

## Performance And Reliability

| Check | Exit criterion |
| --- | --- |
| Cold start | No blank/red screen; usable shell appears within the agreed device/network budget. |
| Home/gallery | Cached content paints first; large collections paginate; no full-collection blocking load. |
| Image memory | Thumbnails use bounded decode/cache sizes; long gallery scroll does not terminate on representative low-memory Android. |
| Navigation soak | Repeated category/product/back cycles do not leak overlays, subscriptions, controllers, or listeners. |
| Network degradation | Offline, timeout, 2G/3G simulation, dropped upload, and retry produce actionable UI without data loss. |
| Crash/error telemetry | Crashlytics symbols/mapping files, nonfatal context, callable errors, and release version are visible. |
| Accessibility | Text scaling, semantics, contrast, touch targets, keyboard focus, and screen reader critical paths pass. |
| Theme/device matrix | Light/dark/system theme; small Android, large Android, iPhone, and iPad layouts have no overlap/clipping. |

## Release Evidence

- [ ] Automated full readiness gate output attached
- [ ] Android signed AAB and Play pre-launch report attached
- [ ] iOS signed archive and TestFlight processing result attached
- [ ] Staging Firebase test run attached
- [ ] Production read-only parity report attached
- [ ] Data Safety and App Privacy responses reviewed
- [ ] Credential-rotation confirmation attached
- [ ] Rollback owner and monitoring dashboard confirmed
- [ ] Internal testing sign-off
- [ ] Staged rollout approval
