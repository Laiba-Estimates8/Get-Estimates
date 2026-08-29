# Role-Scoped Review OTP Identities

## Purpose

Provide deterministic Homeowner, Fabricator, and Designer/Architect review
credentials without sending a Meta WhatsApp message.

## Contract

| Requested role | Phone number | Review OTP |
| --- | --- | --- |
| `homeOwner` | `+923000000000` | `123456` |
| `fabricator` | `+923000000001` | `123456` |
| `architect` (Designer UI) | `+923000000002` | `123456` |

Each phone number is valid only for its matching normalized role. The legacy
`designer` request label continues to normalize to `architect`.

## Security Boundary

- Firebase App Check remains enforced on `requestHybridOtp` and
  `verifyHybridOtp`.
- The request callable creates a short-lived server-side session containing
  only a hash of the fixed OTP.
- Sessions remain one-time use, expire after ten minutes, and retain invalid
  attempt locking.
- Verification continues through the canonical phone/account resolver; the
  bypass does not directly approve a professional profile.
- Every other phone number continues through normal WhatsApp OTP delivery.

## Deployment

1. Build the shared Functions package.
2. Enable `ENABLE_OTP_REVIEW_TEST_LOGIN` only in the intended Firebase project.
3. Configure the three exact role-specific number variables and the review
   code in the project Functions environment.
4. Deploy `requestHybridOtp` and `verifyHybridOtp` to `get-estimates-pk`.
5. Verify one request per role reaches `review_test_ready` and does not emit a
   Meta delivery event.

## Rollback

Set `ENABLE_OTP_REVIEW_TEST_LOGIN=false` and redeploy the two OTP callables.
Existing unconsumed review sessions expire naturally within ten minutes; no
Firestore data backfill or destructive cleanup is required.

## Deployment Status

- Shared Functions TypeScript build passed on 2026-08-29.
- `requestHybridOtp` and `verifyHybridOtp` deployed successfully to
  `get-estimates-pk` in `us-central1` on 2026-08-29.
- The deployment loaded the project environment containing the enabled flag,
  three role-specific phone mappings, and fixed review code.
- Live App Check-enabled role-by-role login verification remains pending.
