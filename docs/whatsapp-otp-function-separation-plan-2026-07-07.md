# WhatsApp OTP Function Separation Plan

Date: 2026-07-07

## Goal

Split the current shared OTP backend into clearly named, debug-friendly flows so
each journey can be traced without mixing:

- Homeowner sign in
- Homeowner sign up
- Fabricator sign in
- Fabricator sign up
- WhatsApp OTP flows
- Firebase phone OTP follow-up flows

This file is a planning and test-reference document only. It does not yet
change the production function names.

## Current State

The current backend mixes multiple responsibilities across three callables:

- `requestHybridOtp`
- `verifyHybridOtp`
- `resolveOtpAuthResult`

Current behavior summary:

1. App requests OTP with `requestedRole` and `flow`.
2. Backend decides whether to use WhatsApp or tell the app to fall back to
   Firebase phone OTP.
3. For WhatsApp:
   - OTP is requested through `requestHybridOtp`
   - OTP is verified through `verifyHybridOtp`
   - auth/account resolution is then completed in shared logic
4. For Firebase phone OTP:
   - OTP sending/verification is handled by Firebase Auth SDK in the app
   - final account resolution happens through `resolveOtpAuthResult`

This works, but it is harder to debug because:

- one function handles both homeowner and fabricator
- one function handles both sign-in and sign-up
- one function handles both delivery logic and auth-resolution branching
- "hybrid" naming hides the real journey being executed

## Current Code Entry Points

Shared backend:

- [index.ts](/E:/Get-Estimates/backend/firebase/functions/src/index.ts:20)
- [whatsapp_otp.ts](/E:/Get-Estimates/backend/firebase/functions/src/whatsapp_otp.ts:403)
- [otp_auth.ts](/E:/Get-Estimates/backend/firebase/functions/src/otp_auth.ts:575)

Homeowner app:

- [start_homeowner_phone_verification_use_case.dart](/E:/Get-Estimates/apps/homeowner-app/lib/features/auth/application/use_cases/start_homeowner_phone_verification_use_case.dart:26)
- [submit_homeowner_otp_verification_use_case.dart](/E:/Get-Estimates/apps/homeowner-app/lib/features/auth/application/use_cases/submit_homeowner_otp_verification_use_case.dart:11)

Fabricator app:

- [start_phone_verification_usecase.dart](/E:/Get-Estimates/apps/fabricator-app/lib/features/auth/application/usecases/start_phone_verification_usecase.dart:22)
- [submit_otp_verification_usecase.dart](/E:/Get-Estimates/apps/fabricator-app/lib/features/auth/application/usecases/submit_otp_verification_usecase.dart:18)

## Recommended Function Split

### WhatsApp OTP Request Functions

Create separate request callables:

- `requestWhatsappHomeownerSigninOtp`
- `requestWhatsappHomeownerSignupOtp`
- `requestWhatsappFabricatorSigninOtp`
- `requestWhatsappFabricatorSignupOtp`

Each function should:

- normalize phone number
- enforce cooldown and attempt limits only for its own journey
- create the WhatsApp OTP session
- send the WhatsApp template
- return only request-stage data

Each request function should not:

- resolve account creation vs sign-in completion
- mint final auth tokens for app login
- contain unrelated role branching

### WhatsApp OTP Verify Functions

Create separate verify callables:

- `verifyWhatsappHomeownerSigninOtp`
- `verifyWhatsappHomeownerSignupOtp`
- `verifyWhatsappFabricatorSigninOtp`
- `verifyWhatsappFabricatorSignupOtp`

Each verify function should:

- validate session id and OTP
- create or reuse the temporary verified auth session if still required
- execute only the matching auth-resolution path
- return the final outcome for that single journey

Examples:

- `verifyWhatsappHomeownerSigninOtp`:
  - existing homeowner account -> sign in success
  - no account -> either explicit no-account response or guest profile
    continuation if that journey is intended

- `verifyWhatsappHomeownerSignupOtp`:
  - no account -> create homeowner account
  - existing account -> return phone-exists response

- `verifyWhatsappFabricatorSigninOtp`:
  - existing fabricator account -> sign in success
  - no account -> return no-account or verification continuation path

- `verifyWhatsappFabricatorSignupOtp`:
  - no account -> create base account
  - existing account -> return phone-exists response

## Recommended Phone OTP Separation

Important distinction:

- Firebase phone OTP sending and code verification is primarily done by the
  client SDK, not by Cloud Functions.

Because of that, we should not pretend there is a server-side "send phone OTP"
Cloud Function unless we intentionally add one.

Instead, separate the backend finalization logic for Firebase phone OTP into
journey-specific callables:

- `resolveHomeownerSigninAfterPhoneOtp`
- `resolveHomeownerSignupAfterPhoneOtp`
- `resolveFabricatorSigninAfterPhoneOtp`
- `resolveFabricatorSignupAfterPhoneOtp`

These functions should:

- trust only a recent verified Firebase phone session
- execute one exact role and flow
- return one exact auth result shape

This makes Firebase phone OTP debugging easier without inventing a fake server
OTP send step that Firebase Auth SDK already owns.

## App Check Recommendation

### WhatsApp Callables

Keep WhatsApp-specific request/verify callables separate from any stricter App
Check expectations.

Recommended stance for first separation pass:

- WhatsApp callables: explicit App Check relaxed or disabled if product needs
  them to work on current builds
- log invalid App Check tokens clearly
- keep abuse controls through cooldowns, OTP session expiry, and rate limits

### Firebase Phone Resolution Callables

For the `resolve*AfterPhoneOtp` callables, App Check can remain stricter if the
team wants, because:

- the phone verification itself already depends on Firebase Auth SDK flows
- these calls happen after a verified phone-auth step

Final decision should be made intentionally per callable rather than through one
shared "hybrid" surface.

## Proposed Response Shapes

Each callable should return a narrow response for its journey.

Examples:

### Request Function Response

```json
{
  "ok": true,
  "channel": "whatsapp",
  "sessionId": "abc123",
  "cooldownSeconds": 60,
  "resendAttempt": 1,
  "message": "We sent a WhatsApp OTP for your homeowner account."
}
```

### Verify Function Response

```json
{
  "ok": true,
  "status": "signin_success",
  "uid": "uid123",
  "phoneE164": "+923001112233",
  "customToken": "token-if-needed",
  "message": "WhatsApp OTP verified for your homeowner account."
}
```

Status values should remain explicit and stable:

- `signin_success`
- `signin_no_account`
- `signup_created`
- `signup_phone_exists`
- `legacy_migration_completed`
- `phone_conflict`

## Migration Approach

Recommended implementation order:

1. Add new function names alongside the current shared functions.
2. Move shared helper logic into internal reusable helpers.
3. Wire one app flow at a time to the new functions.
4. Keep old hybrid callables as compatibility wrappers during migration.
5. Remove old hybrid functions only after both apps are confirmed stable.

## Test Matrix

Run each of these separately after deployment.

### Homeowner WhatsApp Sign In

1. Existing homeowner account
2. No account exists
3. Legacy account requiring migration
4. Wrong OTP
5. Expired OTP
6. Resend after cooldown
7. Fallback to phone after WhatsApp attempts exhausted

Expected checkpoints:

- request function hit
- verify function hit
- correct sign-in or no-account result
- no fabricator branch logs

### Homeowner WhatsApp Sign Up

1. New phone number
2. Existing homeowner account on same phone
3. Wrong OTP
4. Expired OTP
5. Resend flow

Expected checkpoints:

- request signup function hit
- verify signup function hit
- account created only for new number
- existing phone returns explicit phone-exists status

### Fabricator WhatsApp Sign In

1. Existing fabricator account
2. No account exists
3. Pending verification account
4. Wrong OTP
5. Expired OTP

Expected checkpoints:

- no homeowner branch logs
- verification/approval route remains correct after sign-in

### Fabricator WhatsApp Sign Up

1. New fabricator number
2. Existing account
3. Wrong OTP
4. Expired OTP

Expected checkpoints:

- base account created only once
- verification route opens as expected

### Homeowner Firebase Phone OTP

1. Sign in existing account
2. Sign up new account
3. No account sign-in case
4. Existing phone on sign-up

Expected checkpoints:

- Firebase SDK handles OTP send/verify
- correct `resolveHomeowner*AfterPhoneOtp` callable hit

### Fabricator Firebase Phone OTP

1. Sign in existing account
2. Sign up new account
3. No account sign-in case
4. Existing phone on sign-up

Expected checkpoints:

- Firebase SDK handles OTP send/verify
- correct `resolveFabricator*AfterPhoneOtp` callable hit

## Logging Recommendation

Add one structured log line at the start and end of every new callable with:

- function name
- role
- flow
- channel
- phone tail
- session id tail when present
- result status
- whether App Check was valid, invalid, or missing

This will make Cloud Functions logs readable without searching through shared
branching noise.

## Recommended Next Step

Do not rename or split production functions blindly.

First approve:

1. final function names
2. whether WhatsApp callables should remain App Check-relaxed
3. whether guest no-account continuation is allowed for each of the four flows
4. whether old hybrid functions stay as wrappers during rollout

After that approval, implement the split in small steps.
