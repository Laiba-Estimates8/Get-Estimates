# Fabricator Profile And Public Mirror Workflow Audit

Date: 2026-07-14
Audit ID: FAB-AUDIT-2026-07-14-005
Feature Scope: `features/profile`

## Status

Overall status: **Amber**

## Strengths

- Profile load is properly cache-first: local cache, remote cache, then server.
- The feature supports watch, edit, photo update, photo removal, sign-out, and deletion request flows.
- Public-safe profile mirroring into `fabricators/{uid}` is already wired into the feature, which helps cross-app profile visibility.

## Findings

### 1. Public mirror sync is procedural, not authoritative

The app maintains the public profile mirror from the client side. That works, but it leaves consistency dependent on app behavior instead of one backend-owned canonical sync path.

### 2. Profile reads can trigger mirror writes

Owner profile load and owner profile watch both call `_syncPublicProfileFromCurrentState(...)`. That can create write amplification during ordinary reads.

### 3. Local persistence is one of the stronger slices

Unlike some other Fabricator features, the profile workflow already has restart-safe local cache through `SharedPreferences`.

## Workflow Read

This is a strong user-facing feature that mostly needs consistency hardening rather than redesign.

## Recommended Next Actions

1. Keep the current cache-first repository pattern.
2. Reduce mirror write amplification on ordinary reads.
3. Consider moving public-profile sync into a backend-owned or event-driven canonical path later.

## Evidence

- `apps/fabricator-app/lib/features/profile/data/repositories/profile_repository_impl.dart`
- `apps/fabricator-app/lib/features/profile/data/datasources/profile_remote_datasource.dart`
- `apps/fabricator-app/lib/features/profile/data/datasources/profile_local_datasource.dart`
