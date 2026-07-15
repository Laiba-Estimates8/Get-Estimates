# Fabricator Public Profile End-to-End Audit

## Audit Scope

- Fabricator share-link generation and slug lookup contract
- Anonymous website profile loading
- Published past-project loading and media rendering
- Public and verified homeowner review loading
- Public review form validation, submission, counters, and daily cap
- Failure handling, retry behavior, and partial-data rendering
- Firestore read/write rules and website-to-backend ownership

## Tested Profile

- Route: `/profile/fabricator/muhammad-sudais-exy913`
- Fabricator id: `7XR72vjzTaYa42U7g9LxfwEXy913`
- Public profile: enabled
- Public reviews: enabled
- Published past projects found: 2

## Findings And Resolution

### P0 - Public review limits were not enforced by website submissions

The website wrote reviews directly to Firestore. That write did not atomically increment `publicReviewsDailyReceived` or aggregate rating fields, so the configured daily limit could be bypassed and profile totals could drift.

Resolution:

- Added the public `submitFabricatorPublicReview` backend endpoint.
- The endpoint validates the public profile, slug, review state, field lengths, and rating.
- Review creation, daily intake count, and aggregate rating are committed in one transaction.
- Anonymous direct Firestore review creation is disabled; signed-in app review flows remain supported.

### P1 - One optional query could hide the entire profile

The profile, public reviews, homeowner reviews, and projects were loaded with one fail-fast promise. A temporary index, permission, or network issue in any secondary section produced a full-page generic error.

Resolution:

- The public profile remains the required request.
- Reviews and past projects now settle independently.
- A visible warning identifies unavailable sections while the rest of the profile remains usable.

### P1 - Generic backend errors were shown to visitors

Firestore status-only errors did not explain whether the profile was private, missing, offline, or delayed.

Resolution:

- Added timeout and network error classification.
- Added visitor-safe messages for private/missing profiles, timeouts, network failures, disabled reviews, and daily-limit responses.
- Added a `Try again` action to the unavailable-profile state.

### P2 - Broken remote media had no visual fallback

An expired or unavailable avatar/project download URL rendered as a broken image.

Resolution:

- Added reusable image failure handling.
- Avatars fall back to the fabricator initial and project covers fall back to the existing project placeholder.

## Verification Evidence

- Local route returned HTTP `200` from `127.0.0.1:5173`.
- Anonymous Firestore profile lookup returned the enabled profile for the exact slug.
- Anonymous nested past-project query returned 2 published projects.
- Public-review and homeowner-review queries returned successfully without requiring server-side ordering.
- Stored avatar and project cover values are Firebase download URLs.
- Website production build and SEO audit passed.
- Firebase Functions TypeScript build passed.
- Firebase Hosting and the custom `getestimates.pk` profile route both returned HTTP `200` with the same released JavaScript bundle.
- The hosted review endpoint returned correct CORS headers and visitor-safe `400`/`404` validation responses.
- No production review was created during automated verification, avoiding false public feedback and counter pollution.

## Residual Risks

- Public reviews are intentionally published immediately. Moderation/reporting and stronger abuse controls remain a product-policy follow-up.
- The public profile reads selected data from the main `fabricators` document. A dedicated public projection would reduce accidental field exposure risk as the private document grows.
- Full browser interaction automation was unavailable during this audit; HTTP/API/build verification covered the data path, while final visual and form-click smoke testing should be repeated after deployment.

## Release Checklist

- Completed: deployed `submitFabricatorPublicReview`.
- Completed: deployed Firestore rules that require sign-in for direct review creates.
- Completed: deployed website hosting so `/api/fabricator-public-review` resolves through Firebase Hosting.
- Open the shared link in an anonymous browser and submit one approved QA review, then remove it and reconcile counters if production data must remain clean.
