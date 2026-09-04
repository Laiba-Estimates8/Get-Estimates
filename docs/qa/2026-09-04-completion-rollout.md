# Follow-Up Completion And Rollout - September 4, 2026

## Implemented

- Designer project uploads stage assets in app-managed storage and persist retry operations across restart. UID/session isolation, immutable snapshots, per-project conflict checks and atomic server receipts prevent duplicate or stale replay. Retry/discard controls use repository, use-case and Cubit boundaries.
- Workspace conflicts expose explicit cloud/device recovery with a local backup.
- New Designer KYC uploads use leases. The scheduled collector claims expired unsubmitted uploads transactionally, checks object metadata/generation and retains late-upload tombstones. Attached/reviewed and legacy evidence is excluded.
- Account cleanup claims deletion before destructive work. OTP cannot revive a claimed or expired deletion, and Auth failures preserve the processing record for retry.
- All published Designer media is retained for manual review. Private inventories and an IAM-authorized, revision/idempotency-checked operator acknowledgement tool do not release/delete media or alter purchaser references.
- Designer public identity completion derives from saved name/city while Office approval remains authoritative.
- Corrected the existing Storage admin-payment-proof helper to use the established admin role predicate, without expanding support access.

## Historical Data

The read-only audit found zero publications needing Designer owner-link repair,
zero payment requests needing proof reconciliation and no existing deletion-media
holds. One legacy trial anchor differed from Auth creation by 1.134 seconds,
exceeding the reconciliation tool's one-second tolerance. Initialization evidence
and the 91-day trial interval agree. No entitlement/payment change was performed;
the later user-document creation timestamp cannot establish who changed it.

## Production Rollout

Project: `get-estimates-pk`. Root indexes and rules remain authoritative.

- Deployed `syncDesignerPublicProjectionFromUser`, `syncDesignerPublicProjectionFromVerification`, `cleanupScheduledAccountDeletions`, `cleanupOrphanDesignerKycUploads`, `resolveOtpAuthResult` and `verifyHybridOtp`. All six are ACTIVE on Node.js 22.
- Preserved live WhatsApp review/test configuration and the `OTP_HASH_SECRET` binding; no secrets are committed or recorded here.
- Both lease cleanup indexes are READY. The cleanup scheduler is ENABLED, every 30 minutes UTC.
- Final live Firestore and Storage rule source matches the checked-in local source exactly.
- Reviewed profile backfill repaired three Designer projections; two Fabricator candidates required no change. No approval or financial status was changed.
- Post-execution dry run: zero changed projections across all three Designer and two Fabricator candidates.
- No new Admin/Office/Website frontend deployment was needed in this follow-up; the previous web rollout remains separate.

## Automated QA

- Full Fabricator/Designer Flutter suite: **232 passed**; analysis: **no issues**.
- Fresh full Homeowner Flutter suite: **129 passed**; analysis: **no issues**.
- Functions TypeScript build and unit/operator tests: **45 passed**.
- All **six** combined Firebase emulator suites passed, including actual deletion retries, retained publications, lease cleanup races, forged attachment denial, immutable project receipts, operator-review idempotency and admin payment-proof access.
- Emulator Auth metadata/deletion and external boundaries are stubbed where documented in the tests; this is not a real OTP or physical-device result.
- Evidence: `/tmp/ge-final-fabricator-tests.log`, `/tmp/ge-final-fabricator-analyze.log`, `/tmp/ge-final-backend-qa.log`, `/tmp/ge-final-firebase-qa-v2.log`.

## Device Smoke And Remaining Acceptance

A separate **Medium_Phone_QA** emulator preserves the existing emulator's app
data/signing state. Homeowner fresh installation opened onboarding, then guest
home; carousel thumbnails loaded and advanced. Opening a carousel product showed
its original image and formatted description, and the gallery grid populated.

Physical-phone OTP, Office review on two devices, interrupted uploads under real
network loss, push delivery and measured frame/network performance remain release
acceptance work. Passing unit/emulator tests is not production certification.
No Play Console/App Store work was performed. The Admin bundle warning and broad
legacy architecture migration are separate nonblocking maintenance items.

## Debug Builds

Both Android debug APKs built successfully and were installed on Medium_Phone_QA.
The Fabricator app opened onboarding and the correctly aligned Fabricator/Designer
role selector. These APKs use the Android Debug certificate, not release keys.
Selecting Designer opened its guest dashboard and a populated thumbnail carousel.
Existing app data on the original Medium_Phone emulator was not wiped to bypass
a signing mismatch.

- Homeowner: `/Users/safiullah/Downloads/GetEstimates-Homeowner-debug-2026-09-04.apk`
  SHA-256: `3aff5c66bf5fa628af6bb19a7035101f5c3024ff6d75cb2aa656452f96a34cfb`.
- Fabricator/Designer: `/Users/safiullah/Downloads/GetEstimates-Fabricator-debug-2026-09-04.apk`
  SHA-256: `e01ef1ac49b37ce6087faf2ddbed212dc00fe202268fe8c6a669baf46a49a8da`.

Debug App Check credentials remain device-specific; emulator guest smoke does
not certify protected OTP/upload requests on another phone. No WhatsApp delivery
or store release is implied by local export. Android builds warn that some plugin
Kotlin integration needs a future migration; both current builds succeeded.
