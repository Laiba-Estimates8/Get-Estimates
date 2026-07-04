# Fabricator App Changelog

This folder tracks day-wise changes for `apps/fabricator-app`.

## Latest Entries

- [2026-07-04](./2026-07-04.md) - Enabled Android release shrinking for the fabricator app and added an app-level ProGuard rules file for future keep rules.
- [2026-07-03](./2026-07-03.md) - Refreshed the fabricator migration checklist and created an independent-agent prompt pack for the remaining clean-architecture work.
- [2026-07-02](./2026-07-02.md) - Migrated the fabricator app shell to `go_router`, added `GetIt`, removed the service layer, and moved the first auth and bid flows onto use cases.
- [2026-07-01](./2026-07-01.md) - Resynced the fabricator Firebase rule mirrors to the shared root project rules.
- [2026-06-30](./2026-06-30.md) - Implemented end-to-end phone auth, OTP recovery, Firestore account routing, and verification submission for fabricators.
- [2027-06-30](./2027-06-30.md) - Introduced app-specific changelog tracking and aligned future work to the shared Flutter architecture rules.

## Rules

- Update this folder whenever fabricator app code, UX, or behavior changes.
- Add new day files in `YYYY-MM-DD.md` format.
- Keep entries end-user first and include verification status.
