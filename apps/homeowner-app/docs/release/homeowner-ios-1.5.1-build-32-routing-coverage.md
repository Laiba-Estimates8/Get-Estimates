# Homeowner iOS Routing Coverage - Version 1.5.1 Build 32

## Release Identity

| Field | Value |
| --- | --- |
| App | Homeowner app |
| Platform | iOS |
| Bundle ID | `app.getestimates.hw` |
| Release version | `1.5.1` |
| Release build | `32` |
| Coverage date | `2026-07-29` |
| Route source | `apps/homeowner-app/lib/app/router/app_router.dart` |
| Release evidence | `changelogs/homeowner/2026-07-27.md` Entry 13 |

This file records the route coverage expected for the previous iOS release build `1.5.1 (32)`. The current working tree may contain later build metadata, but the navigation surface remains documented from the centralized Homeowner router so App Store QA and regression checks can compare against the release build.

## Router Model

- The app uses a centralized `GoRouter` with the root path `/` and a legacy catch-all path `/:legacyPath(.*)`.
- Actual screen selection is handled by `AppRouter._buildRouteChild`.
- Route transitions are intentionally instant through zero-duration custom transitions.
- Protected routes are wrapped by `HomeownerProtectedRouteGate`.
- Guest users are redirected through the Homeowner OTP gate with the intended route preserved in route arguments.
- Route logging is enabled through `HomeownerRouteLoggingCoordinator` and `HomeownerLogger`.

## Coverage Summary

| Route Area | Count | Notes |
| --- | ---: | --- |
| Public startup and browsing routes | 11 | Splash, onboarding, Home, gallery, product details, helper flows |
| Protected homeowner account routes | 16 | Build Boards, saved estimates, projects, profile, notifications, checkout, chats |
| Estimate and summary routes | 13 | Main Gate, Safety Grills, Ceilings, Windows, Wardrobe/Aluminum Panels |
| Fabricator compatibility routes | 5 | Legacy/embedded fabricator entry points inside the Homeowner app |
| Debug-only routes | 1 | Test watermark route is guarded by `kDebugMode` |

## Route Inventory

| Route | Screen / Widget | Access | Coverage Expectation |
| --- | --- | --- | --- |
| `/` | `SplashPage` | Public | App launch resolves startup state without auth prompts. |
| `/debug/test-watermark` | `TestWatermarkScreen` | Debug only | Returns Splash in release mode. |
| `/onboarding-2` | `OnboardingPageTwo` | Public | Second onboarding screen opens directly. |
| `/onboarding-3` | `OnboardingPageThree` | Public | Third onboarding screen opens directly. |
| `/role/home-owner` | `HomeOwnerMainShell(initialTabIndex: 0)` | Public / guest aware | Home tab opens with category grid, gallery shortcut, fabricator slider, build cards, and bottom nav. |
| `/role/home-owner/page-2` | `HomeOwnerLetsCalculatePage` | Public | Legacy estimate-category landing route remains available. |
| `/role/home-owner/page-2-doors-gate` | `HomeOwnerLetsCalculateDoorsGatePage` | Public | Main Gate/door estimate input flow can open from category routes. |
| `/role/home-owner/page-2-wardrobe-panels` | `HomeOwnerWardrobePanelsPage` | Public | Wardrobe Panels route starts its gallery-to-dimensions estimate path. |
| `/role/home-owner/page-2-aluminum-panels` | `HomeOwnerAluminumPanelsPage` | Public | Aluminum/Wardrobe Panel estimate selector opens. |
| `/role/home-owner/page-2-aluminum-panels-details` | `HomeOwnerAluminumPanelsDetailsPage` | Public | Aluminum Panel dimensions/details page opens. |
| `/role/home-owner/page-2-aluminum-panels-design` | `HomeOwnerAluminumPanelsDesignPage` | Public | Aluminum Panel design selection page opens. |
| `/role/home-owner/page-2-aluminum-panels-summary` | `HomeOwnerAluminumPanelsSummaryPage` | Public | Summary consumes route args for design, image, dimensions, saved-estimate, and board-estimate state. |
| `/role/home-owner/page-2-space-designer` | `HomeOwnerSpaceDesignerPage` | Public | Space Designer inspiration-only route opens. |
| `/role/home-owner/page-2-exterior-plot-sizes` | `HomeOwnerExteriorPlotSizesPage` | Public | Architecture plot-size route opens. |
| `/role/home-owner/page-2-ceilings` | `HomeOwnerCeilingsPage` | Public | Ceilings flow opens and preserves Build Board estimate mode when provided. |
| `/role/home-owner/page-2-ceilings-dimensions` | `HomeOwnerCeilingsDimensionsPage` | Public | Ceilings dimensions page opens. |
| `/role/home-owner/page-2-ceilings-estimate` | `HomeOwnerCeilingsEstimatePage` | Public | Ceilings summary consumes dimensions, selected design, material rate, saved-estimate, and board-estimate args. |
| `/role/home-owner/page-2-safety-grills` | `HomeOwnerSafetyGrillsPage` | Public | Safety Grills estimate start page opens. |
| `/role/home-owner/page-2-safety-grills-dimensions` | `HomeOwnerSafetyGrillsDimensionsPage` | Public | Safety Grills/Railing dimensions page opens. |
| `/role/home-owner/page-2-safety-grills-estimate` | `HomeOwnerSafetyGrillsEstimatePage` | Public | Safety Grills/Railing summary consumes dimensions, product rate, selected design, saved-estimate, and board-estimate args. |
| `/role/home-owner/page-2-main-gate-estimate` | `HomeOwnerMainGateEstimatePage` | Public | Main Gate/Entrance Door/Room Door summary consumes dimensions, pillar/automation options, product rate, saved-estimate, and board-estimate args. |
| `/role/home-owner/page-2-inspiration-gallery` | `HomeOwnerInspirationGalleryPage` | Public | Gallery opens from Home and category routes with filters handled by route arguments/state. |
| `/role/home-owner/page-2-inspiration-product-details` | `HomeOwnerInspirationProductDetailsPage` | Public | Product details opens with gallery/design route arguments and can continue to estimate routes where supported. |
| `/role/home-owner/build-boards` | `HomeownerBuildBoardsPage` | Protected | Guest users see OTP prompt; signed-in users can manage Build Boards. |
| `/role/home-owner/build-boards/categories` | `HomeownerBuildCategoriesPage` | Public route, mode aware | Build and Renovation modes open from route args; existing folder state is preserved through route args. |
| `/role/home-owner/build-boards/category-folder` | Not switched in router | Not covered | Constant exists, but no case is registered in `_buildRouteChild`; this path falls back to Splash if navigated directly. |
| `/role/home-owner/page-2-window-estimate` | `HomeOwnerWindowEstimatePage` | Public | Window estimate design entry opens. |
| `/role/home-owner/page-2-window-estimate-details` | `HomeOwnerWindowEstimateDetailsPage` | Public | Window dimensions/details page opens. |
| `/role/home-owner/page-2-window-estimate-type` | `HomeOwnerWindowEstimateTypePage` | Public | Window aesthetics/type page opens. |
| `/role/home-owner/page-2-window-estimate-summary` | `HomeOwnerWindowEstimateSummaryPage` | Public | Window summary consumes design, multi-window estimates, material, selected index, saved-estimate, and board-estimate args. |
| `/role/home-owner/estimates/preview` | `HomeOwnerEstimatePreviewPage` | Public | Saved estimate preview opens with design, title, image, and date args. |
| `/role/home-owner/notification` | `HomeownerNotificationPage` | Protected | Guest users see OTP prompt; signed-in users see notifications. |
| `/role/home-owner/estimates` | `HomeOwnerMainShell(initialTabIndex: 1)` | Protected | Saved tab opens with optional highlighted estimate and saved-tab argument. |
| `/role/home-owner/projects` | `HomeOwnerMainShell(initialTabIndex: 2)` | Protected | Projects tab opens after auth. |
| `/role/home-owner/profile` | `HomeOwnerMainShell(initialTabIndex: 3)` | Protected | Profile tab opens after auth and supports profile/settings flows. |
| `/role/home-owner/profile/edit` | `HomeownerEditProfilePage` | Protected | Edit Profile opens after auth. |
| `/role/home-owner/profile/my-profile` | `HomeownerMyProfilePage` | Protected | My Profile opens after auth. |
| `/role/home-owner/profile/subscription` | `HomeownerSubscriptionPlansPage` | Protected | Subscription plans open after auth. |
| `/role/home-owner/help` | `HomeOwnerHelpPage` | Public | Help page opens without account gate. |
| `/role/home-owner/help/ai-chat` | `HomeOwnerAiChatPage` | Public | AI chat page opens without account gate. |
| `/role/home-owner/help/live-chat` | `HomeOwnerLiveChatPage` | Protected | Live support chat requires OTP auth. |
| `/role/home-owner/messages` | `HomeOwnerChatThreadsPage` | Protected | Messages list requires OTP auth. |
| `/role/home-owner/projects/bids` | `HomeOwnerProjectBidsPage` | Protected | Bid list requires OTP auth. |
| `/role/home-owner/projects/bids/vendor-chat` | `HomeOwnerBidVendorChatPage` | Protected | Vendor bid chat requires OTP auth. |
| `/role/home-owner/fabricators/profile` | `FabricatorProfilePage` | Protected | Fabricator profile requires OTP auth and supports back/button gesture fallback. |
| `/role/home-owner/projects/bids/fabricator-profile` | `FabricatorProfilePage` | Protected legacy alias | Legacy fabricator profile route still resolves to the current profile page. |
| `/role/home-owner/fabricators/verified` | `HomeownerVerifiedFabricatorsPage` | Public | Verified Fabricators directory opens with search/filter UI. |
| `/role/home-owner/fabricators/past-project` | `FabricatorPastProjectDetailsPage` | Protected | Fabricator portfolio detail requires OTP auth. |
| `/role/home-owner/fabricators/chat` | `HomeownerPublicFabricatorChatPage` | Protected | Fabricator public chat requires OTP auth. |
| `/role/home-owner/checkout` | `HomeOwnerCheckoutPage` | Protected | Checkout requires OTP auth. |
| `/role/home-owner/checkout/payment-proof` | `HomeOwnerCheckoutPaymentProofPage` | Protected | Payment proof upload requires OTP auth and route args. |
| `/role/fabricator` | `FabricatorInterfacePage` | Compatibility | Embedded fabricator interface route remains available inside Homeowner router. |
| `/role/fabricator/main-gate` | `HomeOwnerInspirationGalleryPage` | Compatibility | Fabricator Main Gate route maps to Homeowner gallery. |
| `/role/fabricator/windows-estimate` | `HomeOwnerWindowEstimatePage` | Compatibility | Fabricator Windows route maps to Window estimate entry. |
| `/role/fabricator/safety-grills` | `HomeOwnerSafetyGrillsPage` | Compatibility | Fabricator Safety Grills route maps to Safety Grills entry. |
| `/role/fabricator/wardrobe-panels` | `HomeOwnerWardrobePanelsPage` | Compatibility | Fabricator Wardrobe Panels route maps to Wardrobe Panels entry. |

## Main Category Routing Coverage

| Home Category | Expected Entry | Product Browsing | Estimate Path | Notes |
| --- | --- | --- | --- | --- |
| Main Gates | Home category tile | Inspiration Gallery filtered by `home_category:main_gate` | Product Details -> Main Gate dimensions -> Main Gate summary | Uses Main Gate product-specific price slots when supplied. |
| Entrance Doors | Home category tile | Inspiration Gallery filtered by `home_category:entrance_door` | Product Details -> dimensions -> Main Gate summary engine | Uses product-specific square-foot pricing. |
| Room Doors | Home category tile | Inspiration Gallery filtered by `home_category:room_door` | Product Details -> dimensions -> Main Gate summary engine | Uses product-specific square-foot pricing. |
| Windows | Home category tile | Inspiration Gallery using `window_type:*` and related Window tags | Product Details -> Window details/type -> Window summary | No `home_category:*` tag required for Windows. |
| Railings | Home category tile | Inspiration Gallery filtered by `home_category:railings` | Product Details -> dimensions -> Safety Grills/Railing summary | Uses product-specific square-foot pricing. |
| Safety Grills | Home category tile | Inspiration Gallery filtered by `home_category:safety_grills` | Product Details -> dimensions -> Safety Grills summary | Uses product-specific square-foot pricing. |
| Kitchen Cabinets | Home category tile | Inspiration Gallery filtered by `home_category:kitchen_cabinets` | Design browsing only in current router coverage | Excluded from Manage Pricing when no estimate model applies. |
| Clothing Wardrobe | Home category tile | Inspiration Gallery filtered by `home_category:clothing_wardrobe` | Design browsing unless product-specific flow is enabled | Must not inherit Wardrobe Panel uploads. |
| Wardrobe Panels | Home category tile | Inspiration Gallery filtered by `home_category:wardrobe_panels` | Product Details -> dimensions -> Aluminum/Wardrobe Panel summary | Product-specific per-square-foot pricing managed in Inspiration Gallery. |
| Space Designer | Home category tile | Inspiration Gallery using `space_room:*` | Design save only | No `home_category:*` tag required. |
| Ceilings | Home category tile | Inspiration Gallery using `ceiling_room:*` | Product Details -> dimensions -> Ceilings summary | Uses product-specific square-foot pricing. |
| Architecture | Home category tile | Inspiration Gallery using `exterior_plot:*` | Design save / architecture flow | Architecture is not shown from the generic Home gallery button. |

## Critical Flow Coverage

| Flow | Route Chain | Expected Result |
| --- | --- | --- |
| Fresh launch | `/` -> onboarding or `/role/home-owner` | App starts without blank screen and routes to the correct first screen. |
| Guest category browse | `/role/home-owner` -> gallery -> product details | Guest can browse designs without forced login. |
| Protected account action | Any protected route | OTP bottom sheet appears and resumes the intended route after successful auth. |
| Build Board estimate | Build Boards -> categories -> product/dimensions -> summary | Board-mode summaries do not write to My Estimates and hide the app nav on summary. |
| Renovation & Designs | Build categories with `mode=renovation` -> gallery/detail | Designs can be saved inside Renovation only and do not write to My Designs. |
| Window multi-item estimate | Window product -> details -> type/aesthetics -> summary | Window 2+ can continue without reselecting design. |
| Fabricator browse | Home -> Verified Fabricators -> Fabricator profile | Directory opens publicly; profile details require auth. |
| Checkout proof | Checkout -> payment proof | Auth gate appears for guests; signed-in users can upload proof. |
| Legacy route recovery | `/:legacyPath(.*)` | Known legacy paths map through the same route switch; unknown paths fall back to Splash. |

## Known Coverage Notes

- `homeOwnerBuildCategoryFolder` is declared as a constant but is not currently handled in `_buildRouteChild`; direct navigation to that path falls back to `SplashPage`.
- `testWatermark` is intentionally debug-only and must not expose debug UI in release builds.
- Public gallery and product detail pages are guest-accessible by design; downstream actions that require an account must use the Homeowner auth gate.
- This file covers route registration and expected navigation behavior. It is not a substitute for final manual device QA on the archived `1.5.1 (32)` iOS build.

## Suggested QA Pass For Build 32

1. Install iOS build `1.5.1 (32)` from TestFlight/App Store Connect.
2. Start from a clean app install and verify Splash, onboarding recovery, and Home.
3. Open every Home category and confirm gallery filters match the category tag contract.
4. Open one product per estimate-capable category and complete the estimate summary route.
5. Confirm Build Board summaries use board-only save actions and do not create My Estimates entries.
6. Confirm protected routes trigger the OTP sheet and return to the intended route after login.
7. Open Verified Fabricators, Fabricator Profile, portfolio details, and chat paths.
8. Use iOS back gesture and visible back buttons on profile/detail/summary pages.
9. Force-close and relaunch after login to confirm session route recovery.
10. Verify unknown legacy links fall back safely to Splash instead of showing a blank page.
