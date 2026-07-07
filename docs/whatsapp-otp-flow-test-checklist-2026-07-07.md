# WhatsApp OTP Flow Test Checklist

Date: 2026-07-07

Use this checklist after the OTP function split is implemented and deployed.

## Shared Setup

- Confirm Cloud Functions are deployed to `get-estimates-pk`
- Confirm IAM token-signing permission is fixed for the Functions runtime
- Confirm the latest Android builds are installed
- Confirm test numbers and expected existing/new-account data are known before testing

## Homeowner WhatsApp Sign In

- Existing homeowner account receives WhatsApp OTP
- Correct OTP signs into the existing account
- Wrong OTP shows invalid-code behavior
- Expired OTP shows expired-session behavior
- No-account sign-in returns the expected no-account or profile-completion path
- Logs show only homeowner sign-in WhatsApp functions

## Homeowner WhatsApp Sign Up

- New phone number receives WhatsApp OTP
- Correct OTP creates the homeowner account
- Existing phone returns explicit phone-exists behavior
- Wrong OTP shows invalid-code behavior
- Expired OTP shows expired-session behavior
- Logs show only homeowner sign-up WhatsApp functions

## Fabricator WhatsApp Sign In

- Existing fabricator account receives WhatsApp OTP
- Correct OTP signs into the existing account
- Pending-verification account lands on the expected post-auth route
- Wrong OTP shows invalid-code behavior
- Expired OTP shows expired-session behavior
- Logs show only fabricator sign-in WhatsApp functions

## Fabricator WhatsApp Sign Up

- New fabricator number receives WhatsApp OTP
- Correct OTP creates the base account
- Existing phone returns explicit phone-exists behavior
- Wrong OTP shows invalid-code behavior
- Expired OTP shows expired-session behavior
- Logs show only fabricator sign-up WhatsApp functions

## Homeowner Firebase Phone OTP

- Existing homeowner sign-in works through Firebase phone verification
- New homeowner sign-up works through Firebase phone verification
- No-account sign-in path returns the expected outcome
- Existing phone sign-up path returns phone-exists outcome
- Logs show the correct homeowner phone-resolution function only

## Fabricator Firebase Phone OTP

- Existing fabricator sign-in works through Firebase phone verification
- New fabricator sign-up works through Firebase phone verification
- No-account sign-in path returns the expected outcome
- Existing phone sign-up path returns phone-exists outcome
- Logs show the correct fabricator phone-resolution function only

## Debug Log Checklist

For every test case, capture:

- exact function name hit
- phone tail
- role
- flow
- channel
- final status
- whether App Check was valid, invalid, or missing

## Sign-Off

Do not remove old hybrid compatibility functions until:

- all eight main flows above pass
- logs are clean and easy to follow
- the user confirms the new flow names and rollout behavior are acceptable
