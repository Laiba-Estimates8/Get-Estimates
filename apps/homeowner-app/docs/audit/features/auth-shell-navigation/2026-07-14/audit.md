# Auth, Shell, And Navigation Audit

Date: 2026-07-14
Audit Number: 2026-07-14-02-01
Feature Group: Auth, onboarding, shell, and route behavior
Scope: `apps/homeowner-app/lib/features/auth`, `onboarding`, and `shell`

## Summary

This feature group controls the app's first-run identity behavior, guest browsing model, protected action gating, shell state, tab navigation, and several of the route-return issues that directly affect Homeowner confidence. It is one of the highest-impact user-experience slices because even well-built downstream features feel broken when entry and return flows are inconsistent.

## Key Files Reviewed

- `features/auth/data/repositories/homeowner_auth_repository_impl.dart`
- `features/auth/data/datasources/homeowner_auth_local_data_source.dart`
- `features/auth/presentation/cubit/homeowner_phone_entry_cubit.dart`
- `features/auth/presentation/cubit/homeowner_otp_verification_cubit.dart`
- `features/auth/presentation/widgets/homeowner_guest_phone_auth_sheet.dart`
- `features/auth/presentation/widgets/homeowner_guest_profile_completion_sheet.dart`
- `features/onboarding/presentation/pages/homeowner_onboarding_page.dart`
- `features/shell/presentation/widgets/home_owner_main_shell.dart`
- `features/shell/presentation/widgets/homeowner_protected_route_gate.dart`
- `features/shell/presentation/pages/home_owner_home_page.dart`
- `features/shell/presentation/navigation/home_owner_shell_navigation.dart`

## Strengths

- Guest-first behavior is intentionally represented rather than accidentally tolerated.
- OTP flows are already split into dedicated Cubits and use cases.
- Protected route behavior is reusable and shell-aware.
- The app shell centralizes tab navigation instead of scattering it across feature pages.

## Risks

- Guest-to-user migration for drafts, saved estimates, cart state, and saved designs can become inconsistent if auth success only changes navigation and not owner-scope data handling.
- Back behavior from nested detail pages can wrongly restore another tab or previous route stack when route origin is not explicit.
- Logout can appear broken if the UI leaves the user on profile or another protected surface instead of re-entering the guest-safe Home flow.
- Auth-related local flags in `SharedPreferences` would be risky if treated as source-of-truth identity state.

## Recommendations

- Make route origin a first-class payload for Home, Gallery, Notifications, Profile, and Checkout entry points.
- Treat guest-to-user migration as a repository/persistence concern, not a widget concern.
- Add workflow tests for guest launch, OTP success, app restart during OTP, logout to guest, and protected action gating from Home.
- Ensure logout clears user-scoped business data and then routes through the same guest-home path every time.

## Verification Checklist

- Launch as guest and reach Home without auth blockers.
- Trigger a protected action and verify the guest auth sheet opens consistently.
- Complete OTP and verify the user returns to the intended target flow.
- Relaunch during a pending auth state and verify restoration is deterministic.
- Logout from profile and verify the app returns to guest-safe Home instead of staying on a protected route.
- Open detail from Home and verify back returns to Home rather than another shell tab.
