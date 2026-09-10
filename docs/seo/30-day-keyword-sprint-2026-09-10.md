# Get Estimates 30-Day Keyword Sprint

## Objective

Improve qualified organic visibility for five existing estimate-intent pages between 10 September and 9 October 2026. Number-one ranking is a stretch outcome, not a guaranteed deliverable. Google Search Console is the measurement authority once access is available.

## Keyword-to-page map

| Priority | Primary keyword | Search intent | Target page | 30-day outcome |
| --- | --- | --- | --- | --- |
| 1 | room door price in Pakistan | Compare room-door costs and quotation scope | `/inspiration-gallery/doors-gate/room-door/` | Stretch: #1; operating target: top 3 |
| 2 | main gate price in Pakistan | Compare gate types, cost factors and quotations | `/inspiration-gallery/doors-gate/main-gate/` | Page one, with top 3 as stretch |
| 3 | false ceiling cost per sq ft in Pakistan | Understand area-based ceiling quotation scope | `/inspiration-gallery/ceilings/` | Page one, with top 3 as stretch |
| 4 | aluminium window price in Pakistan | Compare window specifications and quote inclusions | `/inspiration-gallery/windows/` | Page one, with top 3 as stretch |
| 5 | wardrobe cost in Pakistan | Compare built-in and sliding wardrobe quotation scope | `/inspiration-gallery/wardrobe-panels/` | Page one, with top 3 as stretch |

## Supporting keyword clusters

- Room doors: `wooden room door price in Pakistan`, `fibre door price in Pakistan`
- Main gates: `steel gate price in Pakistan`, `automatic gate cost in Pakistan`
- False ceilings: `gypsum ceiling price in Pakistan`, `POP ceiling cost in Pakistan`
- Windows: `UPVC window price in Pakistan`, `window price per square foot Pakistan`
- Wardrobes: `built in wardrobe price in Pakistan`, `sliding wardrobe cost in Pakistan`

## Selection rationale

- Every keyword maps to an existing service or estimate category and a single canonical page.
- Public search sampling surfaced the Get Estimates room-door page, making it the strongest immediate #1 experiment.
- Competing gate and window results currently provide detailed cost explanations, specifications and refreshed content. The selected pages therefore need useful quotation guidance rather than keyword repetition.
- No city pages are included because distinct city-level pricing, vendor or service evidence is not yet available. This avoids thin or duplicated local pages.
- No search-volume or difficulty claim is made. The historical keyword datasets did not include those metrics, and the current Search Console browser session could not be attached during this run.

## Measurement cadence

1. Record Search Console clicks, impressions, CTR and average position for each exact query and target page.
2. Inspect and request indexing for the five target URLs after deployment.
3. Review query and page movement on days 7, 14, 21 and 30.
4. Improve snippets for pages gaining impressions but weak CTR.
5. Expand content only from real Search Console queries and verified business data.
6. Count a #1 result only when a neutral rank check and Search Console evidence support it; public personalized search samples are directional only.

## Work completed in this implementation

- Added one unique primary keyword and two supporting terms to each target route.
- Added page-specific quotation FAQs without publishing invented market prices.
- Added crawler-visible fallback HTML for estimate routes.
- Added matching FAQ structured data and audit checks.
- Preserved the existing canonical URLs and internal related-category links.

## Next actions after release

- Use the code-based Search Console workflow to submit or refresh the sitemap and collect daily keyword/index-status evidence.
- Grant the existing CI service account access to the `sc-domain:getestimates.pk` property if Google returns a permission error.
- Use the manual Search Console interface only for individual Request Indexing actions because Google provides no supported general-page API for that action.
- Publish only verified rate tables when dated supplier or marketplace data becomes available.
- Build relevant editorial links to the exact target pages, subject to action-time recipient approval.
