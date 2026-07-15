# Profile And Public Fabricator Audit

Date: 2026-07-14
Audit Number: 2026-07-14-02-02
Feature Group: Homeowner profile and public fabricator profile viewing
Scope: `apps/homeowner-app/lib/features/profile` plus public fabricator view dependencies

## Summary

This feature group covers two different trust zones: the Homeowner's own private profile and the public-safe fabricator profile that a Homeowner can view from chat, bids, and discovery surfaces. This boundary must stay explicit because it combines UX expectations with Firestore and Storage access control.

## Key Files Reviewed

- `features/profile/data/repositories/homeowner_profile_repository.dart`
- `features/profile/presentation/cubit/homeowner_profile_cubit.dart`
- `features/profile/presentation/cubit/homeowner_edit_profile_cubit.dart`
- `features/profile/presentation/pages/homeowner_profile_page.dart`
- `features/profile/presentation/pages/homeowner_edit_profile_page.dart`
- `features/profile/presentation/pages/homeowner_fabricator_profile_page.dart`
- `features/profile/domain/entities/homeowner_profile_data.dart`
- `features/profile/domain/entities/fabricator_profile_data.dart`

## Strengths

- The app models Homeowner profile and fabricator public profile as separate concepts.
- The public fabricator view is feature-owned instead of being bolted onto chat or bid pages.
- The current structure supports reading from a public-safe document model rather than exposing private user documents directly to the UI.

## Risks

- Profile image failures can be caused by missing field mirroring, blocked Storage access, stale `photoUrl` values, or reading the wrong collection.
- Public fabricator profile viewing should come from `fabricators/{uid}` and public past-project data, not from unrestricted reads against `users/{uid}`.
- Fallback dummy data can hide contract failures if it is shown without strong logging or placeholder labeling.
- Multi-role or phone-linked identities should resolve by UID and role-aware source rules, not by phone lookup only.

## Recommendations

- Formalize a public fabricator profile contract with required mirrored fields and public-safe project references.
- Keep Homeowner private profile reads owner-scoped and separate from public fabricator reads.
- Add debug logs for source collection, UID, selected image URL field, missing-field fallback, and Storage load failures.
- Verify that fabricator profile edits in the Fabricator app update the public mirror every time.

## Verification Checklist

- Homeowner profile loads only the signed-in user's private data.
- Homeowner can open a fabricator profile from chat and bid flows.
- Fabricator public profile image, about, business name, and category load from public-safe data.
- Missing optional public fields render safe placeholders instead of incorrect dummy business data.
- An unrelated homeowner cannot read another homeowner's private profile document.
