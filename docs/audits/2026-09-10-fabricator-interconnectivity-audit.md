# Fabricator Aur Designer Interconnectivity Audit

Date: 2026-09-10

Latest status: the [post-fix re-audit](./2026-09-10-fabricator-post-fix-reaudit.md) found remaining authorization, subscription, retry, cache and local-write defects. The remediation matrix below describes changes implemented, not production sign-off.

## Remediation Update - No UI Redesign

The original findings below are preserved as audit evidence. Subsequent authorized remediation status:

| Finding | Status |
| --- | --- |
| F01 | Backend Auth/App Check, role-specific KYC and restricted-account checks added; emulator positive/negative coverage. |
| F02 | Bidirectional blocks enforced on inquiries/messages/summary writes; historical reads retained. New block/report UI deferred under the no-UI constraint. |
| F03 | Signed Apple and verified Play lifecycle handlers added. Store console/IAM wiring, historical reconciliation and real signed lifecycle QA remain release gates. No periodic reconciliation job added. |
| F04 | Store-bound account identifier, original/replacement ownership and account-switch guards added; app-scoped purchase listener. Emulator receipt-state tests are not actual store purchases. |
| F05 | Account restriction precedence, role-specific approval, fail-closed forced refresh and stale-session route rejection added. No new permission screens. |
| F06 | Bid and chat creation atomic; retries repair historical missing chat summaries without replacing newer messages. |
| F07 | Project open/expiry and profile eligibility reread in the response transaction. Concurrent transaction mechanics rely on Firestore; closed-project regression covered. |
| F08 | Push identifiers preserved; allowlisted routes and typed bid-chat arguments added. Exact Designer inquiry/product-detail navigation remains limited to existing workspace/gallery routes. |
| F09 | Shared catalog freshness signal and background refresh added to both apps; owner withdrawals persisted locally; creator source errors retry without blanking the last identity. |
| F10 | Saved estimates/projects scoped per UID; legacy unowned data is not assigned automatically. |
| F11 | Deferred: Fabricator has no existing public Designer Profile page. No new page or navigation UX introduced. |
| F12 | Default emulator suite now includes listing deletion and interconnectivity regressions. |

Deployment and compatibility details: [Professional Interconnectivity Contract](../../backend/firebase/professional-interconnectivity-contract.md).
No deployment, commit, app rebuild or store purchase was performed during remediation. Previous creator/footer and library UI edits in the working tree predate this no-UI remediation request.

### Remediation Verification
- Full Fabricator Flutter suite: 297 passed; full analysis clean.
- Backend unit suite: 47 passed; all eight configured emulator regression scripts passed.
- Shared creator package: four passed. Focused Homeowner catalog/cache suite: two passed; affected Homeowner source analysis clean.
- Earlier test failures caused by the new fetched-at mock argument and stricter approved/App Check fixtures were corrected; final runs passed.
- Live FCM, store signatures/console setup and device runtime remain unverified. See the rollout contract before release.

## Natija

Current working tree ko abhi production sign-off nahi dena chahiye. Functional
tests green hain, lekin server authorization aur cross-feature lifecycle mein
gaps hain. Is audit mein application/backend implementation change nahi ki gayi.
Pehle se maujood uncommitted fixes ko baseline ka hissa samajh kar audit kiya gaya.

## Scope Aur Evidence

- Fabricator app ke tamam 12 top-level feature areas ka integration review.
- Homeowner, Admin, shared packages aur root Firebase contracts ke relevant consumers/producers trace kiye.
- Flutter 3.47.0 / Dart 3.13.0; BLoC/Cubit, GetIt, GoRouter, Hive/SharedPreferences aur FlutterFire stack inspect ki.
- Backend TypeScript / Node 22 target aur v1/v2 callable boundaries inspect kiye.
- Full Fabricator analysis: no issues. Full Fabricator suite: 293 tests passed.
- Root Firestore/Storage suite ke 6 configured scripts passed: security, professional, publishing, projection, lifecycle, KYC cleanup.
- Synthetic Firestore emulator probes ne unauthorized bidding, blocked designer chat writes aur incomplete bid retry repair reproduce kiya.
- Production records, deployed function inventory, real store purchases, FCM delivery aur physical-device UI journeys verify nahi kiye. Koi real bid ya paid purchase nahi ki.
- Codebase Memory MCP available nahi tha. Registry read ki; stale graph par bharosa karne ke bajaye targeted source tracing use hui. Yeh har source line ya har runtime state ki exhaustive certification nahi hai.

## Findings

### F01 [P1] Bid server approval aur role enforce nahi karta

`submitFabricatorBid` Auth UID check karta hai, phir city/trade matching. Actual
Fabricator role, rejected/suspended account aur verification approval check nahi
hoti. Admin SDK write Firestore client rules se protected nahi hoti. Callable
handler mein App Check assertion bhi nahi, jabke chat send handler mein hai.

Evidence: [bid access](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_bid_submission.ts:202), [submit entry](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_bid_submission.ts:447), [marketplace entry](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_bid_marketplace.ts:191).

Emulator: rejected Fabricator aur rejected Homeowner-role synthetic accounts ne
matching city/work category ke saath bid create ki; dono responses persisted.
Handler context mein App Check absent tha. Yeh deployed endpoint attack test nahi tha.

Fix: root-owned shared access policy ko listing/context/submission par enforce
karein; role, account restriction aur KYC authoritative hon. Subscription gating
ka business rule alag explicitly define karein. Negative callable tests add hon.

### F02 [P1] Designer chat global block policy ignore karta hai

`user_blocks` helper doosre messaging/story paths mein hai, lekin
`architect_inquiries` create/message rules mein nahi. Existing blocked pair ke
dono participants message bhej sakte hain. Designer chat UI mein corresponding
report/block controls bhi wired nahi mile.

Evidence: [shared block helper](/Volumes/ExternalDisk/Development/Get-Estimates/firestore.rules:37), [designer message rules](/Volumes/ExternalDisk/Development/Get-Estimates/firestore.rules:1521), [designer chat](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/architect_workspace/presentation/pages/architect_inquiry_chat_page.dart:124).

Emulator: block document present hone ke bawajood Homeowner aur Architect dono
ke message writes accepted. Fix: inquiry creation, messages aur UI ko same
bidirectional block contract par laayein; read-history policy alag rakhein.

### F03 [P1] Store renewal/refund lifecycle backend se continuously connected nahi

Store receipt verify hone par `currentPeriodEndAt` write hota hai. Inspected
backend mein App Store notification / Play RTDN renewal, refund aur revocation
handler nahi mila. Client purchase listener subscription page load hone par
start hota hai, app bootstrap par nahi. App band ho to billing changes ka reliable
server reconciliation path nahi dikh raha.

Evidence: [purchase stream initialization](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/subscription/data/repositories/fabricator_store_billing_repository_impl.dart:20), [receipt-only entitlement write](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_store_billing.ts:147).

Impact: renewed payer ka period stale reh sakta hai; refund/revocation stored
access mein waqt par reflect nahi hogi. Fix: verified server notifications,
reconciliation, idempotency aur renewal/refund tests. External store configuration
aur any separately deployed handler is audit mein confirm nahi hua.

### F04 [P1] Purchase ko initiating app account se bind nahi kiya gaya

Purchase request sirf ProductDetails bhejti hai. Receipt callback current Firebase
session ke callable se verify hota hai; initiating UID/session generation capture
nahi. Backend first claimant ko purchase assign karta hai. Apple ownership key
individual transactionId hai, subscription-chain identity nahi.

Evidence: [purchase request](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/subscription/data/repositories/fabricator_store_billing_repository_impl.dart:65), [callback](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/subscription/data/repositories/fabricator_store_billing_repository_impl.dart:108), [ownership key](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_store_billing.ts:165).

Impact: interrupted purchase/account-switch recovery wrong signed-in account ko
entitlement assign kar sakti hai; renewal transaction ke saath original account
binding verify nahi hoti. Fix: account-bound purchase intent, store-side account
identifier verification, stable subscription-chain binding aur session-switch tests.
Yeh source-confirmed missing guard hai; real store transaction reproduce nahi ki.

### F05 [P2] Admin account restriction aur mobile access decision disagree karte hain

Access mapper pehla recognized verification value return karta hai. Purani
verification `approved` ho aur users.accountStatus `suspended`, `disabled` ya
`pending_deletion` ho to approved pehle return ho jata hai. Public projection
explicitly restricted account ko hide karti hai, is liye directory aur app gate
alag natija dete hain. Offline forced refresh bhi cached approval return kar sakta hai.

Evidence: [role access mapper](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/auth/data/datasources/professional_access_remote_datasource.dart:122), [designer mapper](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/auth/data/datasources/designer_access_remote_datasource.dart:112), [public restriction](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/professional_visibility.ts:8).

Fix: account restrictions ko approval se pehle evaluate karein; cached read-only
access aur fresh privileged-write access ko separate karein.

### F06 [P2] Bid retry missing chat summary repair nahi karta

Response transaction ke baad vendor chat summary separate write hai. Agar second
write fail ho jaye, same operation retry existing response dekh kar early success
return karta hai. Chat summary missing reh jati hai.

Evidence: [early replay](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_bid_submission.ts:487), [separate chat write](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_bid_submission.ts:568).

Emulator partial-commit simulation: saved response rakha, summary remove ki,
same operation retry ki; `idempotentReplay: true`, `chatRepaired: false`.
Fix: response/summary atomic transaction ya durable repairable event.

### F07 [P2] Project close/accept aur bid submission atomic nahi

Open-project check transaction se pehle hota hai. Final response transaction
sirf response read karta hai, project state nahi. Homeowner isi darmiyan project
accept/close kare to late bid phir bhi commit ho sakta hai.

Evidence: [pre-transaction project check](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_bid_submission.ts:499), [response-only transaction](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_bid_submission.ts:538).

Fix: same transaction mein authoritative project read aur expiry/accepted status
check; concurrent close/submit emulator regression add karein. Race code se
identified hai; concurrent runtime schedule reproduce nahi kiya.

### F08 [P2] Notification producer aur router payload contracts mismatch hain

FCM builder action/IDs bhejta hai, lekin route/deepLink nahi. Fabricator router
sirf route/deepLink samajhta hai aur baqi sab inbox bhejta hai. StoryId/ownerId
bhi generic push builder mein drop hote hain. Inbox tap story actions ke ilawa
sirf mark-read karta hai; bidding/project destination IDs model mein nahi rehte.

Evidence: [FCM payload](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/notification_push.ts:11), [destination resolver](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/notifications/application/notification_destination.dart:2), [inbox tap](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/notifications/presentation/pages/fabricator_notification_page.dart:141).

Fix: typed cross-app action payload aur role-aware resolver; cold-start,
foreground, background aur inbox taps ke contract tests. FCM network delivery
is audit mein execute nahi hui.

### F09 [P2] Publication/deletion gallery cache invalidation se connected nahi

Complete gallery cache 6 ghantay fresh samjhi jati hai. New designer publication
ya owner withdrawal is cache ko invalidate nahi karta. Live creator detail
withdrawn status dikhata hai lekin tile aur category/search results refresh tak
purane rehte hain. Missing source/profile error state bhi creator Cubit mein
null ho jati hai, retry UI nahi milti.

Evidence: [cache TTL](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/inspiration_gallery/data/repositories/inspiration_gallery_repository_impl.dart:17), [refresh skip](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/inspiration_gallery/data/repositories/inspiration_gallery_repository_impl.dart:91), [creator error](/Volumes/ExternalDisk/Development/Get-Estimates/packages/get_estimates_catalog/lib/src/product_creator_cubit.dart:28).

Fix: catalog revision/tombstone invalidation, owner delete ke baad local eviction,
explicit creator loading/error/retry states. Complete catalog dobara har page
open par download karna zaroori nahi.

### F10 [P2] Saved estimates/projects account-scoped nahi

Wishlist UID-scoped hai lekin saved estimates aur saved projects global
SharedPreferences keys aur in-memory caches use karte hain. Shell local projects
ko signed-in user's submitted bids ke saath merge karta hai. Legacy saved data
shared device par next account ko nazar aa sakta hai.

Evidence: [estimates key](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart:10), [projects key](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/estimates/shared/data/datasources/saved_projects_local_datasource.dart:9), [shell merge](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/shell/data/repositories/fabricator_shell_projects_repository_impl.dart:175).

Fix: UID-scoped storage, switch/logout invalidation, conservative legacy migration.
Estimate creation routes currently disabled hain, lekin saved routes aur persisted
legacy state abhi present hain. Isay sab users ka current active calculator bug
samajhna theek nahi hoga.

### F11 [P2] Creator footer ki profile-navigation parity adhoori hai

Shared footer component use hota hai lekin Fabricator `onOpenProfile` pass nahi
karta. Homeowner callback deta hai. Fabricator mein designer name/avatar tap
profile nahi kholta; visual parity ko full behavior parity nahi keh sakte.

Evidence: [Fabricator footer](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/inspiration_gallery/presentation/pages/fabricator_inspiration_product_details_page.dart:643), [shared tap contract](/Volumes/ExternalDisk/Development/Get-Estimates/packages/get_estimates_catalog/lib/src/product_creator_view.dart:31).

Fix: role-safe public designer profile route aur callback wire karein; own/private
designer workspace ko public creator profile route ke tor par use na karein.

### F12 [P2] Default backend test command new deletion regression nahi chalata

`designer-listing-deletion.test.js` existing hai, lekin rules-tests `npm test`
script mein include nahi. Is liye default green build newest owner-delete
contract ko verify nahi karta. Callable role/approval aur blocked Designer chat
negative probes bhi existing green suite mein covered nahi thay.

Evidence: [test script](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/rules-tests/package.json:7).

Fix: all intended regression entrypoints CI mein include karein, aur is audit ke
negative scenarios ko permanent tests banayein. Audit probes temporary files
mein thay; application test suite modify nahi ki gayi.

## Feature Coverage Matrix

| Area | Trace Kiya Gaya Connection | Natija / Baqi QA |
| --- | --- | --- |
| Auth / roles | selected role, profile identity, verification, guards, App Check | F01/F05; release App Check provider debug-only branch se separate hai |
| Verification | Fabricator document preparation/upload, Designer lease/attach, Admin projection | Existing KYC/rules tests pass; real slow-network upload timing nahi mapa |
| Profile | private user record, public projection, name/photo, verification badge | Public restriction logic exists; F05/F11 mismatch |
| Inspiration | preview, full catalog, local stream, filters, detail hydration | F09; same loading approach hai, magar entire UI/data implementation shared nahi |
| Designer workspace | current/legacy drafts, publish, rejected tab, delete callable | Recent delete ownership tests previous task mein pass; F09/F12 remain |
| Bids | Homeowner project, city/trade, vendor response, chat, status | F01/F06/F07 production risks |
| Messaging | public lead, designer inquiry, support callable, pagination/read/retry | F02; Designer shared conversation has session invalidation, public lead stream captures UID once |
| Notifications | Firestore inbox, token lifecycle, generic FCM, destination | F08; real APNs/FCM not tested |
| Stories | native permissions, capture, compression, shared repository, reactions/cleanup | Flutter/rules tests pass; no physical camera/video/network runtime in this audit |
| Subscription | Fabricator store purchase/restore, Designer Office-managed subscription | F03/F04; Designer page status-only by current design, not a store purchase flow |
| Past projects | upload outbox, owner collection, public profile preview, indexes | Existing tests pass; watcher captures current UID once; account switch while page retained needs QA |
| Estimates / shell | disabled calculator routes, saved storage, submitted-bid merge | F10; old saved-project mapper still contains placeholder PKR 120,000/Today |

## Architecture Aur Stack Notes

- Feature folders, Cubits/usecases/repositories aur root-owned Firebase policy ka
  base maujood hai. Is liye complete rewrite ki zaroorat evidence se justify nahi hoti.
- Presentation se direct Firebase access abhi role selection, pending approval,
  designer profile aur public past-project preview mein rehta hai. Incremental
  extraction chahiye; current green analyzer architecture compliance prove nahi karta.
- Shared chat/media/stories/catalog packages useful hain, lekin creator DI
  factory Firebase singleton use karti hai aur gallery loaders duplicate hain.
- `FabricatorRoleGate` comment enforcement claim karta hai lekin build child
  return karta hai. Privileged route gates doosri jagah hain; is no-op ko auth
  protection samajh kar reuse karna risky hai.
- Unmounted legacy Admin ArchitectDesignDraftsReview sirf status update karta hai,
  canonical publish nahi. Current route mein reference nahi mila; active approval
  bug declare nahi kiya, magar re-enable se pehle remove/reconcile karna chahiye.
- Account deletion current product_drafts purge karta hai; legacy drafts owner
  query missing hai. Published media hold 90-day cleanup policy purchased assets
  ke expected lifetime se explicitly reconcile honi chahiye.
- Signed release artifacts, deployed backend version, Store product catalog,
  sandbox accounts aur actual store webhook configuration verify nahi hui.

## Suggested Fix Order

1. F01/F02: server authorization aur block enforcement, negative tests ke saath.
2. F03/F04: billing lifecycle/account binding; real store sandbox QA ke baghair sign-off nahi.
3. F05/F06/F07: account restrictions aur transaction/retry correctness.
4. F08/F09/F10/F11: cross-app navigation, catalog freshness, cache ownership aur creator profile.
5. F12: default regression coverage; phir dono roles ka device end-to-end checklist.

## Runtime Sign-Off Checklist

- Fresh install -> role choose -> test login -> KYC -> Admin approve/reject -> app refresh.
- Designer upload -> Admin publish -> dono galleries -> creator profile -> owner delete -> fresh/stale caches.
- Homeowner post -> matching Fabricator bid -> accept/reject -> correct project/chat -> blocked-user behavior.
- Purchase, restore, auto-renew, refund, account switch, interrupted app and offline recovery.
- Notification tap cold/background/foreground, story reply, photo/video upload and playback.
- Account deletion, legacy drafts, public visibility aur existing purchased media access.

In checklist ke physical-device/store steps is source/emulator audit mein complete nahi kiye gaye.
