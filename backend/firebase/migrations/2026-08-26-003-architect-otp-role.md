# Architect OTP Role Support

## Problem

The shared WhatsApp OTP backend normalized every role except `fabricator` to
`homeOwner`. Architect login sessions were therefore verified as the wrong
role after logout, which could produce an account-role conflict instead of
restoring the approved Architect account.

## Contract Change

- Treat `architect` as a first-class public OTP role.
- Preserve the Architect role in OTP delivery state and OTP session records.
- Resolve verified Architect phone sessions through the existing canonical
  phone-account index without creating Fabricator role documents.
- Keep existing Homeowner and Fabricator behavior unchanged.
- Treat the legacy `designer` label as an Architect input alias.

## Security Boundary

OTP role selection does not approve an Architect. Approval remains controlled
by `architect_verification/{uid}` and the Office Suite review flow. The OTP
resolver only restores the canonical authenticated identity for the phone
number and records role membership using the existing account merge rules.

## Deployment

- Build the shared Firebase Functions package.
- Deploy only `requestHybridOtp` and `verifyHybridOtp` from the repo root.
- Retest approved Architect logout and OTP login on the target device.

## Deployment Status

- Shared Functions TypeScript build passed on 2026-08-26.
- `requestHybridOtp` and `verifyHybridOtp` deployed successfully to
  `get-estimates-pk` in `us-central1` on 2026-08-26.
