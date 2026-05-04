# Copilot Instructions for APP (Flutter)

## Quick Start
1. Run `flutter pub get`.
2. For desktop debug (Windows): `flutter run -d windows`.
3. For APK release: `flutter build apk --release`.
4. Firebase setup is conditional: `ENABLE_FIREBASE=true` + release mode + non-Windows (see `lib/data/services/firebase_initializer.dart`).

## Architecture Overview
- App entrypoint: `lib/main.dart` -> `ScreenUtilInit` -> `MyApp` from `lib/app/app.dart`.
- Route config is centralized in `lib/app/router/app_router.dart` with named constants and custom page transitions.
- UI is organized in `lib/presentation/pages/...` and shared widgets under `lib/presentation/widgets/...`.
- Theme/colors in `lib/core/theme/`; locale control in `lib/core/l10n/app_locale_controller.dart`.
- Data/services code lives under `lib/data/services/` (e.g., Firebase initialization and platform gating).

## Key Patterns to Follow
- Navigation uses `Navigator.pushReplacementNamed(...)` with `AppRouter` constants.
- Reusable components care about responsive sizing with `flutter_screenutil` and `ResponsivePageData` patterns (`sx`, `sy`, `sr`) (see `lib/presentation/widgets/home_owner_bottom_nav.dart`).
- Page args pass through `RouteSettings.arguments` (see `homeOwnerInspirationProductDetails` route in `lib/app/router/app_router.dart`).
- Use `ValueListenableBuilder` for locale updates to avoid global state frameworks.

## Developer Workflow Notes
- Keep `README.md` updated with functional changes before commit (project team rule in root README).
- Tests are Flutter unit/widget tests in `test/` (run `flutter test`).
- Lints use `flutter_lints` and `analysis_options.yaml`.
- For resource changes, update assets in `assets/images` and ensure paths are referenced in code.

## Project-Specific Gotchas
- Firebase is disabled on Windows by default and only initializes when `ENABLE_FIREBASE=true` and `kReleaseMode`.
- Many pages are route-driven; missing route constants or mismatched names can lead to fallback splash route.
- `home_owner` set of flows are the primary production path; there are removed/unreachable routes noted in README.

## What to Check Before Submit
- Ensure route names and arguments match in `AppRouter` and pages.
- Confirm UI uses shared theme colors from `lib/core/theme/app_colors.dart`.
- Keep bottom navigation state consistent using `HomeOwnerBottomNav` and `HomeOwnerNavTab`.

## Files to Reference First
- `lib/main.dart`
- `lib/app/app.dart`
- `lib/app/router/app_router.dart`
- `lib/presentation/widgets/home_owner_bottom_nav.dart`
- `lib/data/services/firebase_initializer.dart`
- `README.md`

> If anything in these instructions is unclear or missing for your current issue, tell me the gap and I’ll iterate the file immediately.