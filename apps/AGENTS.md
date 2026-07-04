# Apps Workspace Rules

Treat this folder as client-surface code only.

## Shared Firebase Authority

If you are working anywhere under `apps/` and need to change shared Firebase behavior, stop and step back to the repo root first.

The only shared Firebase authority files are:

- `E:\Get-Estimates\firebase.json`
- `E:\Get-Estimates\.firebaserc`
- `E:\Get-Estimates\firestore.rules`
- `E:\Get-Estimates\firestore.indexes.json`
- `E:\Get-Estimates\storage.rules`
- `E:\Get-Estimates\storage.cors.json`
- `E:\Get-Estimates\backend\firebase\functions`
- `E:\Get-Estimates\backend\firebase\README.md`

## Do Not Create App-Local Firebase Authority

Do not create, restore, or treat any of the following as app-owned shared backend sources:

- `apps/**/firebase.json`
- `apps/**/.firebaserc`
- `apps/**/functions/` for shared Firebase backend logic
- app-local copies of shared Firestore rules, indexes, Storage rules, or Storage CORS policy

## What Can Stay App-Local

These are still allowed inside app folders:

- `firebase_options.dart`
- `google-services.json`
- `GoogleService-Info.plist`
- app-specific Firebase initialization code
- platform manifest wiring and capability setup

## Workflow

1. Read the root `AGENTS.md`.
2. Read `agent-rules-skills/MASTER_RULES.md`.
3. Read `backend/firebase/README.md` plus the relevant file under `backend/firebase/apps/`.
4. Change shared Firebase files only at the repo root or in `backend/firebase/functions`.
5. Update the affected app changelog and `changelogs/2026-07-04.md` when shared Firebase governance changes.

## Reminder

The apps share one interconnected Firebase project. Do not solve a local app problem by creating a second Firebase config, duplicate shared rules, or another shared Functions home under `apps/`.
