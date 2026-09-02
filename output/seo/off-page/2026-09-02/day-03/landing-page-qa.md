# Compressed Day 3 — Landing-page QA

**Run time:** 2 September 2026, Asia/Karachi  
**Purpose:** Prevent outreach to missing, empty, misleading, or unverified destinations.

| Destination | Evidence checked | Result | Outreach decision |
|---|---|---|---|
| `https://getestimates.pk/` | Public web result crawled today; title and homeowner planning content visible | Pass | May be used for brand/entity and association outreach |
| `https://getestimates.pk/inspiration-gallery/` | Public web result visible with the expected gallery title | Pass with freshness note | May be used for design/furniture collaboration drafts |
| `https://getestimates.pk/inspiration-gallery/doors-gate/main-gate/` | Public web result crawled today with the expected main-gate pricing title | Pass | May be used for relevant gate/design outreach |
| `https://getestimates.pk/resources/home-project-planning-checklist/` | Route, component, SEO metadata, fallback HTML and sitemap entry exist in current website source; direct production fetch could not be reproduced in this run | Hold | Do not send checklist-led outreach until a fresh raw and rendered production check passes |

## Hold rule

The checklist URL remains the intended primary linkable asset, but source-code existence is not production proof. Eight of the ten Priority A drafts therefore remain **Draft Prepared — Destination QA Hold**. They can move to approved-to-send only after the production URL returns the intended page and its rendered title, heading, canonical, indexability, body copy and primary links are checked.

## Pages excluded from outreach

Empty/thin routes, previews, filters, account/admin paths, legal pages and pages reporting `No designs found` are not outreach destinations.
