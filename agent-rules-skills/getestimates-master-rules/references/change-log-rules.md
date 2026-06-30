# Change Log Rules

## Purpose

Use `changelogs/` to keep a professional daily record of what changed and what the change means for real users of GetEstimates.

## Workflow Requirement

- Update changelogs at the end of every working session, including plan mode, agent mode, and simple agent mode.
- Update each affected app changelog folder when app-specific files or behavior changed.
- Update the repo-wide changelog when the change is shared, architectural, rules-related, or spans multiple apps.

## File Standard

- Use `changelogs/YYYY-MM-DD.md` for repo-wide or cross-app work.
- Use one app-specific folder per app with a `CHANGELOG.md` index and day-wise files named `YYYY-MM-DD.md`.
- If the user provides a specific date, use that exact date.
- If the daily file already exists, append a new entry instead of creating a duplicate file.
- Update the app `CHANGELOG.md` index whenever a new daily file is introduced for that app.

## App Folder Mapping

- `apps/homeowner-app` -> `changelogs/homeowner/`
- `apps/fabricator-app` -> `changelogs/fabricator/`
- `apps/admin-panel` -> `changelogs/adminpanel/`
- `apps/office_suite` -> `changelogs/office_suite/`
- `apps/website` -> `changelogs/website/`

## Folder Layout

```text
changelogs/
├── YYYY-MM-DD.md
├── homeowner/
│   ├── CHANGELOG.md
│   └── YYYY-MM-DD.md
├── fabricator/
│   ├── CHANGELOG.md
│   └── YYYY-MM-DD.md
├── adminpanel/
│   ├── CHANGELOG.md
│   └── YYYY-MM-DD.md
├── office_suite/
│   ├── CHANGELOG.md
│   └── YYYY-MM-DD.md
└── website/
    ├── CHANGELOG.md
    └── YYYY-MM-DD.md
```

## Required Sections

Every daily file must include these sections for each change entry:

1. `Summary`
2. `End-User Impact`
3. `Apps Affected`
4. `What Changed`
5. `Technical Notes`
6. `Verification`
7. `Follow-Up`

## Writing Rules

- Lead with what a homeowner, fabricator, admin, or operator will notice.
- Use plain language before technical language.
- Say `No direct end-user change` when the work is internal, then explain the user-facing benefit expected later.
- Write outcomes, not raw diffs. Prefer `Fabricators can now recover pending OTP verification after app resume` over `Added state restore helper`.
- Mention affected journeys when relevant, such as sign-up, bidding, verification, chat, payments, or admin review.
- Keep the entry factual. Do not overstate release readiness or production rollout status.
- If testing is partial or blocked, say so clearly in `Verification`.
- For app-specific daily files, list only the affected app in `Apps Affected`.
- For app-specific `CHANGELOG.md`, keep a short latest-entry index and a reminder of the folder scope.

## App Index Template

```md
# Homeowner App Changelog

This folder tracks day-wise changes for `apps/homeowner-app`.

## Latest Entries

- [2027-06-30](./2027-06-30.md) - Short summary of that day's change.

## Rules

- Update this folder whenever the homeowner app changes.
- Add new day files in `YYYY-MM-DD.md` format.
- Keep entries end-user first and verification-aware.
```

## Entry Template

```md
# 2027-06-30

## Entry 01 - Short Change Name

### Summary
One short paragraph describing the change.

### End-User Impact
- What users can do now
- What changed in behavior
- Or `No direct end-user change`

### Apps Affected
- Homeowner app
- Fabricator app
- Admin panel

### What Changed
- Functional change 1
- Functional change 2

### Technical Notes
- Architecture, Firebase, data model, or migration notes

### Verification
- Tests run
- Manual verification completed
- Anything not verified yet

### Follow-Up
- Remaining rollout, approval, or migration work
```

## Quality Bar

- A product manager or founder should be able to read the first two sections without opening the code.
- Another engineer should be able to understand verification status and technical risk from the last sections.
- The changelog should be useful for release notes, QA handoff, and future debugging.
