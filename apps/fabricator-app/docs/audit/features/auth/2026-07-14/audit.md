# Fabricator Auth And Verification Workflow Audit

Date: 2026-07-14
Audit ID: FAB-AUDIT-2026-07-14-001
Feature Scope: `features/auth`

## Scope

This audit covers:

- splash and startup target resolution
- onboarding handoff
- phone entry and OTP recovery
- guest access gating
- verification-required, approval-pending, and approval-rejected handling
- KYC submission and supporting writes

## Status

Overall status: **Amber**

- OTP and session recovery are in strong shape
- KYC submission is real and operationally serious
- Access enforcement is still split across multiple layers

## Strengths

- Auth is use-case driven and cleaner than many other legacy areas.
- Pending phone auth recovery is explicitly persisted and resumed.
- Verification submission writes the right canonical records:
  `users/{uid}`, `fabricators/{uid}`, and `fabricators_verification/{uid}`.
- KYC upload logic includes diagnostics, token refresh attempts, and fallback storage strategies.

## Findings

### 1. Router-level access enforcement is not active

`AppRouteGuards.redirect()` currently returns `null`, so global route protection is not actually centralized there.

### 2. Access control responsibility is split

The effective workflow is shared between:

- startup target resolution
- `FabricatorProtectedRouteGate`
- `FabricatorAuthGate`
- shell-level post-frame sheets

This makes behavior harder to reason about and increases the chance of inconsistent blocking rules.

### 3. Non-approved users still land on the main shell

Several non-approved access states are routed to `fabricatorInterface`, then blocked by sheets. That is workable, but not as strong as explicit route segregation.

### 4. KYC flow is complete but operationally complex

The verification repository has clearly been hardened around real storage/runtime issues. That is good for resilience, but it also means maintenance cost is higher.

## Workflow Read

This is not a weak feature area. In fact, it is one of the stronger backend-connected slices in the app. The audit concern is mostly about control-plane clarity rather than form submission completeness.

## Recommended Next Actions

1. Move approval/auth enforcement into a real router policy layer.
2. Keep the current auth and KYC repository structure, but simplify runtime access ownership.
3. Preserve the current diagnostic depth in KYC, because this slice is clearly exposed to operational edge cases.

## Evidence

- `apps/fabricator-app/lib/core/router/route_guards.dart`
- `apps/fabricator-app/lib/features/auth/domain/usecases/resolve_startup_target_usecase.dart`
- `apps/fabricator-app/lib/features/auth/presentation/widgets/fabricator_auth_gate.dart`
- `apps/fabricator-app/lib/features/auth/presentation/widgets/fabricator_protected_route_gate.dart`
- `apps/fabricator-app/lib/features/auth/data/repositories/firestore_auth_route_repository.dart`
- `apps/fabricator-app/lib/features/auth/data/repositories/fabricator_verification_repository_impl.dart`
