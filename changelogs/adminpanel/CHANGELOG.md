# Admin Panel Changelog

This folder tracks day-wise changes for `apps/admin-panel`.

## Latest Entries

- [2026-10-13](./2026-10-13.md) - Fix seven reported admin issues and add material price alerts with an updated verification report.

- [2026-10-08](./2026-10-08.md) - Load Inspiration Gallery designs progressively and limit initial card rendering.

- [2026-09-12](./2026-09-12.md) - Preserve catalog withdrawal behavior during calculator merge integration.

- [2026-09-11](./2026-09-11.md) - Added configurable gauge and weight product pricing with saved calculations.

- [2026-09-10](./2026-09-10.md) - Load linked product prices on Inspiration Gallery cards.

- [2026-09-08](./2026-09-08.md) - Publish admin estimates to homeowners and display their original itemized amounts.

- [2026-09-07](./2026-09-07.md) - Added promotional push notification composer, recipient selection, and phone preview.

- [2026-09-05](./2026-09-05.md) - Simplified Aluminum base pricing by removing brand controls while preserving brand-specific discounts and compatibility rows.

- [2026-09-01](./2026-09-01.md) - Preserved real generated thumbnail metadata across Inspiration publishing and replacement flows.
- [2026-09-01](./2026-09-01.md) - Loaded the complete Drafts review queue with accurate fetched and displayed totals.

- [2026-08-25](./2026-08-25.md) - Deployed the current admin panel build to Firebase Hosting.

- [2026-08-22](./2026-08-22.md) - Simplified discount entry to positive percentage values.
- [2026-08-21](./2026-08-21.md) - Consolidated aluminum section and color add-on pricing into one editable table.
- [2026-08-18](./2026-08-18.md) - Patched the Admin panel React Router production vulnerability and cleared the production lint gate.
- [2026-08-17](./2026-08-17.md) - Accelerated Inspiration Gallery grid loading and fixed thumbnail-only preview rows.
- [2026-08-08](./2026-08-08.md) - Sorted Drafts and Inspiration Gallery lists alphabetically by design title.
- [2026-08-04](./2026-08-04.md) - Simplified Windows Draft editing to require only the Georgian Bar Yes/No selector.
- [2026-08-04](./2026-08-04.md) - Removed legacy Georgian Bar style parsing and tag generation from Admin Panel Windows metadata.
- [2026-08-04](./2026-08-04.md) - Removed retired Georgian Bar design pricing controls from Material Pricing V2 while preserving the Windows upload metadata flow.
- [2026-08-03](./2026-08-03.md) - Added category-specific display-tag selectors from the approved tag document.
- [2026-08-02](./2026-08-02.md) - Standardized all bold description section headings to one preview style.
- [2026-08-01](./2026-08-01.md) - Added bulk draft deletion and complete HTML description rendering without Markdown asterisks.
- [2026-07-30](./2026-07-30.md) - Kept Search keywords internal and normalized missing or plain-text description section headings.
- [2026-07-24](./2026-07-24.md) - Enforced canonical Homeowner category metadata at the Admin Firebase upload boundary.
- [2026-07-23](./2026-07-23.md) - Unified canonical Homeowner category tags and operation-specific Window filter metadata.
- [2026-07-22](./2026-07-22.md) - Corrected Wardrobe Panels routing and normalized canonical Homeowner category tags across admin save flows.
- [2026-07-21](./2026-07-21.md) - Aligned Drafts with all 12 Homeowner categories and removed Architecture plot sizes from the filter.
- [2026-07-20](./2026-07-20.md) - Fixed Drafts and Inspiration Gallery image fetching across backend image fields.
- [2026-07-17](./2026-07-17.md) - Fixed Drafts edit saves and hero photo replacement persistence.
- [2026-07-15](./2026-07-15.md) - Backfilled gallery `descriptionHtml` from plain descriptions during admin reads and writes.
- [2026-07-14](./2026-07-14.md) - Verified and fixed Drafts/live gallery handling for rich `descriptionHtml` content.
- [2026-07-10](./2026-07-10.md) - Improved Blog Manager draft fetching from Firebase.
- [2026-07-08](./2026-07-08.md) - Fixed homeowner category module loading and safer category list handling in the admin panel.
- [2026-07-07](./2026-07-07.md) - Added bold section headings to admin product preview descriptions.
- [2026-07-05](./2026-07-05.md) - Added website blog publishing and defaulted Architecture layout-plan uploads to locked for homeowner purchase gating.
- [2026-07-04](./2026-07-04.md) - Added remaining reporter permission path unblock, mood board upload loading ring, scoped Social Planner rules unblock, reporter planner permission reload fix, Social Tracking QA final-comment control cleanup, reporter role permission mapping, monthly deliverables graph, calendar filter, and details toggle, removed selected-date summary card, submission tabs, dynamic submission progress targets, reporter idea edit workflow, reporter module name alignment, reporter tab add button, multi-picture mood boards, clickable previews, reporter calendar day types, admin read-only calendar labels, reporter image removal, final-comment-based progress, full comment history with final highlighting, border-traced compact progress pills, Firestore/Storage reporter permission deployment, save gating, reporter edit fallback, admin review-only planner permissions, refined count pill sizes, and fabricator support queue recognition in the support inbox.
- [2026-07-03](./2026-07-03.md) - Restored admin-panel builds, redesigned Social Media Tracking, refreshed Dashboard with live metrics, fixed reporter planner permissions, and pruned Bid Eye.
- [2026-07-02](./2026-07-02.md) - Audited Drafts and Inspiration Gallery access, confirmed existing superadmin coverage, and reverted the temporary admin-panel auth tweak.
- [2026-07-02](./2026-07-02.md) - Prepared the admin panel for Firebase Hosting deployment; deploy is blocked pending Firebase CLI authentication.
- [2026-07-01](./2026-07-01.md) - Improved draft image ordering, previews, and Drafts review polish in the admin panel.
- [2026-06-30](./2026-06-30.md) - Restored admin-panel Firebase access for elevated roles and Drafts queue data.

## Rules

- Update this folder whenever admin panel code, UX, or behavior changes.
- Add new day files in `YYYY-MM-DD.md` format.
- Keep entries end-user first and include verification status.
