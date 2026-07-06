# WhatsApp OTP Implementation Checklist - 2026-07-06

## Objective
Implement and verify a shared OTP flow where:
- Attempt 1 uses WhatsApp OTP with a 1 minute resend lock
- Attempt 2 uses WhatsApp OTP with a 1 minute resend lock
- Attempt 3 uses phone OTP with a 3 minute resend lock
- The checklist is updated after each meaningful implementation or test try

## Sensitive Inputs
- Meta test WhatsApp number provided by user
- Phone Number ID provided by user
- WhatsApp Business Account ID provided by user
- Access token provided by user

Technical note:
- Do not write the raw access token into repo files, docs, logs, or committed config.
- Use Firebase Secret Manager or local shell environment only.

## Affected Areas
- Shared Firebase Functions
- Homeowner app OTP flow
- Fabricator app OTP flow
- Shared backend documentation and migration notes

## Implementation Plan
- [x] Read repo rules and current OTP architecture
- [x] Inspect current homeowner, fabricator, and shared backend OTP flows
- [x] Design shared WhatsApp-first OTP contract and persistence model
- [x] Implement shared backend WhatsApp OTP request and verification flow
- [x] Implement resend attempt tracking and cooldown policy
- [x] Implement phone OTP fallback after two WhatsApp attempts
- [x] Wire homeowner app to the shared hybrid OTP flow
- [x] Wire fabricator app to the shared hybrid OTP flow
- [x] Add or update backend contract documentation and migration notes
- [x] Run targeted verification
- [x] Update changelogs

## Retry Policy To Implement
- Attempt 1
  - Channel: WhatsApp
  - Resend lock: 60 seconds
- Attempt 2
  - Channel: WhatsApp
  - Resend lock: 60 seconds
- Attempt 3
  - Channel: Phone
  - Resend lock: 180 seconds

## Shared Contract Snapshot
- `requestHybridOtp`
  - Input: `phoneE164`, `flow`, `requestedRole`
  - Result on attempt 1 or 2: `channel=whatsapp`, `sessionId`, `cooldownSeconds=60`, `resendAttempt`
  - Result on attempt 3: `channel=phone`, `cooldownSeconds=180`, `resendAttempt`
- `verifyHybridOtp`
  - Input: `sessionId`, `otp`
  - Result: `customToken`, `phoneE164`, success message
- App persistence requirements
  - Store `channel`, `sessionId`, `verificationId`, `cooldownSeconds`, `resendAttempt`, and `phoneFallbackUnlocked`
  - Restore either a WhatsApp session or Firebase phone verification after app resume
- Account finalization requirement
  - Reuse the shared `resolveOtpAuthResult` callable after either WhatsApp verification or Firebase phone verification succeeds

## Test Attempt Log

### Try 01 - Discovery and current-state audit
- Status: Completed
- Result:
  - Confirmed the repo already uses shared OTP account finalization through `resolveOtpAuthResult`
  - Confirmed homeowner currently uses screen-driven Firebase phone auth
  - Confirmed fabricator currently uses Cubit/use-case driven Firebase phone auth
  - Confirmed no existing WhatsApp OTP implementation exists in shared functions
- Next:
  - Implement a shared backend contract first so both apps can follow the same channel sequence

### Try 02 - Shared backend implementation
- Status: Completed
- Result:
  - Added `requestHybridOtp` and `verifyHybridOtp` Firebase callable functions
  - Added Firestore-backed OTP session and resend-state tracking
  - Implemented WhatsApp attempt 1 and 2 with 60 second cooldown
  - Implemented phone fallback unlock from attempt 3 with 180 second cooldown
  - Updated `resolveOtpAuthResult` to accept a verified WhatsApp custom-token session, not only direct Firebase phone auth
- Verification:
  - `npm run build` completed successfully once after the backend implementation landed
- Next:
  - Wire the app flows to the new backend contract

### Try 03 - Fabricator app persistence and auth wiring
- Status: Completed
- Result:
  - Extended pending OTP session persistence to remember channel, session ID, cooldown, resend attempt, and phone fallback state
  - Added new fabricator auth models and use cases for hybrid OTP request and verification
  - Wired fabricator OTP start, resend, verify, and guest-auth flows to support WhatsApp-first then phone fallback behavior
- Verification:
  - Ran targeted `dart analyze` across the touched fabricator auth files
  - Analyzer returned `No issues found!`
- Next:
  - Mirror the same hybrid flow in homeowner auth entry and OTP screens

### Try 04 - Homeowner app hybrid OTP wiring
- Status: Completed
- Result:
  - Wired homeowner sign-up phone entry, sign-in phone entry, OTP verification, and guest-auth sheet to the shared hybrid OTP backend
  - Added WhatsApp-first session restore support so pending auth can resume from either a WhatsApp session ID or a Firebase phone verification ID
  - Updated homeowner resend messaging and cooldown behavior to match the 60s WhatsApp plus 180s phone fallback policy
- Verification:
  - Ran targeted `dart analyze` across the touched homeowner auth files
  - Analyzer returned `No issues found!`
- Next:
  - Run final targeted verification across backend plus both app slices

### Try 05 - Targeted verification sweep
- Status: Completed
- Result:
  - Re-ran backend build verification after the shared WhatsApp OTP function changes
  - Re-ran targeted analyzer checks across homeowner and fabricator support files, repositories, use cases, Cubits, and auth widgets touched by the hybrid flow
- Verification:
  - Ran `npm run build` in `backend/firebase/functions`
  - Ran targeted `dart analyze` on the touched homeowner files
  - Ran targeted `dart analyze` on the touched fabricator files
  - All targeted checks returned success with no analyzer issues
- Next:
  - Session changelog updates completed in the repo-wide, homeowner, and fabricator changelog folders

### Try 06 - Testing-mode runtime override
- Status: Completed
- Result:
  - Added a backend testing-mode switch so WhatsApp OTP functions can read plain environment variables when `WHATSAPP_OTP_TESTING=true`
  - Kept Firebase Secret Manager as the default source of truth when testing mode is disabled
  - Avoided storing the provided Meta token in repo files while still allowing local or temporary runtime injection for testing
- Verification:
  - Ran `npm run build` in `backend/firebase/functions`
  - TypeScript build completed successfully
- Next:
  - Run the functions in testing mode with local shell environment variables or a local untracked env file

### Try 07 - Delay phone-auth check until SMS fallback
- Status: Completed
- Result:
  - Removed the phone-auth verification dialog from the initial WhatsApp OTP request path in homeowner auth screens and the homeowner guest OTP sheet
  - Updated the fabricator phone-entry state so the initial WhatsApp request uses a neutral loading state instead of the phone-auth check state
  - Kept the phone-auth verification dialog and underlying Firebase phone verification behavior on the SMS fallback path only
- Verification:
  - Ran targeted `dart analyze` on the updated homeowner and fabricator OTP UI files
  - Analyzer returned `No issues found!`
- Next:
  - Manually validate that WhatsApp attempt 1 and 2 no longer trigger the Google/Firebase phone-auth verification window before SMS fallback

### Try 08 - Remove remaining fabricator page-level verification dialog on WhatsApp
- Status: Completed
- Result:
  - Removed the app-installation verification dialog from the main fabricator phone entry page while it is only requesting a WhatsApp OTP
  - Removed the same dialog from the main fabricator OTP resend page unless the resend has already switched to the phone channel
- Verification:
  - Ran targeted `dart analyze` on the updated fabricator phone page, OTP page, and related Cubits
  - Analyzer returned `No issues found!`
- Next:
  - Manually validate the fabricator main auth pages on device for WhatsApp attempt 1, WhatsApp attempt 2, and SMS fallback

### Try 09 - Track project-specific Firebase functions env file in git
- Status: Completed
- Result:
  - Created a project-specific functions env file for the remote testing configuration
  - Left the repo-wide ignore rules unchanged, then force-added the env file to git history on explicit user request
  - Preserved the testing-mode runtime path that reads the deployed env values when `WHATSAPP_OTP_TESTING=true`
- Verification:
  - Confirmed the repo-wide ignore rule would normally ignore `.env.*`
  - Confirmed the env file can still be force-added intentionally for tracking
- Next:
  - Deploy functions to the selected Firebase project and test the WhatsApp-first OTP flow against the tracked remote config

### Try 10 - Log the real Meta response and align the test template payload
- Status: Completed
- Result:
  - Confirmed the deployed function was still hiding the real Meta error body behind a generic `WhatsApp OTP delivery failed.` response
  - Confirmed the active test template example expects 3 body parameters while the backend was only sending 1
  - Updated the shared WhatsApp OTP sender to log the request metadata plus the real Meta response body and HTTP status
  - Updated the sender to use 3 template parameters for `jaspers_market_order_confirmation_v1`: recipient label, OTP code, and expiry label
  - Moved the Graph API call to `v25.0` to match the provided Meta curl example
- Verification:
  - Ran `npm run build` in `backend/firebase/functions`
  - TypeScript build completed successfully
- Next:
  - Deploy `requestHybridOtp`
  - Re-test the OTP request and inspect `firebase functions:log --only requestHybridOtp --project get-estimates-pk` for the exact Meta API response

### Try 11 - Align the tracked env file with the active Meta test message setup
- Status: Completed
- Result:
  - Confirmed `.env.get-estimates-pk` is the active testing source because `WHATSAPP_OTP_TESTING=true`
  - Fixed the tracked business-account env key typo from `WHATSAPP_BUISNESS_TEST_PHONE_NUMBER_ID` to `WHATSAPP_TEST_BUSINESS_ACCOUNT_ID`
  - Added `WHATSAPP_TEST_RECIPIENT_NAME=John Doe` so the active test template can receive the expected first body parameter from env instead of a hardcoded string
  - Updated the shared WhatsApp sender to log whether it is using `env` or `secrets` and to use the env-driven recipient label in test mode
- Verification:
  - Ran `npm run build` in `backend/firebase/functions`
  - TypeScript build completed successfully
- Next:
  - Deploy `requestHybridOtp`
  - Trigger a fresh OTP request and inspect the new `Sending WhatsApp OTP` log for `configSource: env`

### Try 12 - Remove Secret Manager bindings from the WhatsApp OTP callables
- Status: Completed
- Result:
  - Confirmed Firebase was still prompting for `WHATSAPP_ACCESS_TOKEN` during deploy because the callables still declared `defineSecret(...)` bindings and `secrets: [...]` in code
  - Removed the Secret Manager bindings from both WhatsApp OTP callables so they now read env values only
  - Kept the env-driven logging and template parameter behavior unchanged while making deploy stop asking for secret values
- Verification:
  - Ran `npm run build` in `backend/firebase/functions`
  - TypeScript build completed successfully
- Next:
  - Deploy `requestHybridOtp` again
  - Confirm the deploy no longer prompts for WhatsApp secrets and the next OTP request logs `configSource: env`

### Try 13 - Re-enable Secret Manager bindings for the WhatsApp OTP callables
- Status: Completed
- Result:
  - Reintroduced `defineSecret(...)` bindings for the WhatsApp OTP runtime values
  - Restored callable `secrets: [...]` declarations so Firebase can mount the WhatsApp configuration through Secret Manager again
  - Kept the testing-mode env path intact so the function can still prefer env-driven test values when `WHATSAPP_OTP_TESTING=true`
- Verification:
  - Ran `npm run build` in `backend/firebase/functions`
  - TypeScript build completed successfully
- Next:
  - Grant `roles/secretmanager.secretAccessor` to the Cloud Functions runtime service account if not already granted
  - Deploy `requestHybridOtp` again and verify the next Meta call uses the intended token source

### Try 14 - Personalize WhatsApp OTP payload by app role
- Status: Completed
- Result:
  - Confirmed live WhatsApp delivery is now working and the remaining gap is message personalization
  - Updated the shared WhatsApp payload so the recipient label now uses the active app role plus the provided display name when available
  - Added masked phone fallback text when the display name is missing
  - Removed the testing-only generic recipient override so testing and normal sends now use the same role-aware payload
  - Updated the shared send, fallback, and verify success messages to mention the active account type
- Verification:
  - Ran `npm run build` in `backend/firebase/functions`
  - TypeScript build completed successfully
- Next:
  - Deploy `requestHybridOtp`
  - Send one homeowner OTP and one fabricator OTP to verify the first template parameter text in the delivered WhatsApp message

### Try 15 - Fix WhatsApp OTP submit gating and identify verify-time IAM failure
- Status: Completed
- Result:
  - Confirmed the fabricator WhatsApp OTP screen was incorrectly requiring a Firebase `verificationId`, which kept the Verify button disabled for WhatsApp sessions
  - Updated the fabricator OTP state so WhatsApp sessions use `sessionId` readiness instead
  - Pulled live `verifyHybridOtp` logs and confirmed the homeowner `INTERNAL` failure is caused by missing `iam.serviceAccounts.signBlob` permission while creating the post-verification custom token
  - Added a clearer shared backend error for this token-signing permission failure so the app no longer receives an opaque internal error
- Verification:
  - Ran `dart analyze apps/fabricator-app/lib/features/auth/presentation/cubit/otp_verification_cubit.dart`
  - Analyzer returned `No issues found!`
  - Ran `npm run build` in `backend/firebase/functions`
  - TypeScript build completed successfully
- Next:
  - Grant `roles/iam.serviceAccountTokenCreator` to `420021739984-compute@developer.gserviceaccount.com`
  - Redeploy `verifyHybridOtp`
  - Re-test both homeowner and fabricator WhatsApp OTP verification

## Open Decisions
- [ ] Keep WhatsApp OTP limited to the Meta test recipient path during initial verification
- [ ] Store WhatsApp configuration in Firebase function secrets instead of repo config
- [ ] Reuse current canonical phone-account resolution logic for both phone and WhatsApp verification success paths
