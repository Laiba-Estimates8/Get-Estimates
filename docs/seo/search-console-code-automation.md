# Search Console Code Automation

## What the code does

- Measures exact-query clicks, impressions, CTR and average position for the five 30-day keyword targets.
- Filters performance to Pakistan web-search data and each keyword's canonical page.
- Reads Google's indexed-version status, crawl time, canonical selection, fetch state and sitemap discovery for every target URL.
- Submits `https://getestimates.pk/sitemap.xml` through the supported Search Console Sitemaps API on an authorized manual workflow run.
- Runs the read-only evidence report daily at 08:15 Pakistan time and retains each GitHub Actions artifact for 35 days.

## Supported commands

Run from `apps/website`:

```text
npm run seo:gsc:report:dry-run
npm run seo:gsc:submit-sitemap:dry-run
npm run seo:gsc:report
npm run seo:gsc:submit-sitemap
```

The dry-run commands validate the property, URLs and keyword mapping without authentication or external API changes.

## Authentication

The scripts accept one of these server-side credential methods:

1. `GSC_SERVICE_ACCOUNT_JSON`
2. `GSC_CLIENT_ID`, `GSC_CLIENT_SECRET` and `GSC_REFRESH_TOKEN`
3. A short-lived `GSC_ACCESS_TOKEN`

The scheduled workflow reuses the existing `FIREBASE_SERVICE_ACCOUNT_GET_ESTIMATES_PK` GitHub secret without exposing it to the Vite browser bundle. That service account must be added as a user of the `sc-domain:getestimates.pk` Search Console property. Read access supports reporting and inspection; owner or full-user permission is required for sitemap submission.

## Google limitation

The Search Console URL Inspection API reports the version in Google's index; it does not run Test Live URL or submit a general page for indexing. Google's Indexing API is restricted to pages containing `JobPosting` or `BroadcastEvent` inside `VideoObject`. Get Estimates category pages do not qualify, so the code does not misuse that API.

For these ordinary pages, the supported code path is:

1. Keep the production sitemap current.
2. Submit the sitemap through the Search Console Sitemaps API.
3. Monitor indexed status and query performance through the Search Console APIs.
4. Use Search Console's manual URL Inspection interface only when an individual Request Indexing action is necessary.

## Evidence interpretation

- Average position is an impression-weighted Search Console metric, not a fixed rank for every user or device.
- No returned row means there were no reported impressions for that exact keyword and page in the selected finalized-data window.
- Successful sitemap submission is not proof of indexing or ranking.
- Number-one status should be reported only after Search Console data and a neutral search check support it.

## Current rollout status

- Workflow run `34442900267` was manually dispatched from commit `557af13c` with sitemap submission enabled.
- GitHub did not start the job because the account has a recent payment failure or needs a higher Actions spending limit.
- No sitemap submission or Search Console API request occurred in that failed run.
- Search Console service-account permission remains unverified until GitHub Actions billing is restored and the workflow is rerun.
