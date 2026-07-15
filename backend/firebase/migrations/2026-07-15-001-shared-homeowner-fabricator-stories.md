# Shared Homeowner And Fabricator Stories

Date: 2026-07-15
Schema version: `2026.07.15.1`
Firestore rules version: `2026.07.15.1`
Storage policy version: `2026.07.15.1`

## Expand

- Add story, view, reaction, reply, report, and per-user seen-marker rule paths.
- Add owner-scoped `stories/{ownerId}/{storyId}/{fileName}` Storage policy.
- Add scheduled recursive expiry cleanup and story reply/reaction notification triggers.
- Add the shared Flutter stories package and consume it from homeowner and fabricator dashboards.

## Data Migration

No backfill is required. All collections are additive and are populated when users publish or view their first story.

## Index Review

The active feed uses one range/order field (`expiresAt`). Viewer and marker queries use one order field (`seenAt`). No composite Firestore index is required.

## Rollout

1. Build and test shared Functions.
2. Compile and emulator-test Firestore and Storage rules with JDK 21+.
3. Deploy rules and Storage policy from the repository root.
4. Deploy shared Functions from the repository root.
5. Release homeowner and fabricator clients after backend deployment.

## Forward Fix

If the clients must be paused, remove or feature-gate the dashboard strip while leaving the additive backend paths deployed. Existing story data expires and is removed by the cleanup function.
