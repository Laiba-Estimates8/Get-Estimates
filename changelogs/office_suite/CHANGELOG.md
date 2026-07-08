# Office Suite Changelog

This folder tracks day-wise changes for `apps/office_suite`.

## Latest Entries

- [2026-07-08](./2026-07-08.md) - Added the Office Suite logging prompt pack, documented migration progress, and continued the same-day vendor documents and backend access fixes.
- [2026-07-05](./2026-07-05.md) - Website chatbot support messages now flow into the shared Office Suite support queue.
- [2026-07-04](./2026-07-04.md) - Removed the duplicated Office Suite Firebase CLI config so shared backend deploys use the repo root only.
- [2026-07-03](./2026-07-03.md) - Pointed the Office Suite backend docs to the new shared Firebase contract tree and app-specific migration rules.
- [2026-07-02](./2026-07-02.md) - Fixed the attendance day rollover so yesterday's open shift no longer blocks today's check-in and check-out flow.
- [2026-07-01](./2026-07-01.md) - Aligned Office Suite local Firebase files with the shared root Firestore and Storage rules plus production project metadata.
- [2026-06-30](./2026-06-30.md) - Rewired fabricator approval and expanded shared Firestore multi-role compatibility for office staff using the production Firebase role model.
- [2027-06-30](./2027-06-30.md) - Introduced app-specific changelog tracking and aligned future work to the shared Flutter architecture rules.

## Rules

- Update this folder whenever office suite code, UX, or behavior changes.
- Add new day files in `YYYY-MM-DD.md` format.
- Keep entries end-user first and include verification status.
