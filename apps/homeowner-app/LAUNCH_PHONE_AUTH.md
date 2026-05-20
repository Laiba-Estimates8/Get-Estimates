# Phone Auth — App Store / Play Store launch checklist

The app prefers **silent verification** (APNs on iOS, Play Integrity on Android). Visible reCAPTCHA is a fallback only.

## Firebase Console (manual)

### iOS — silent OTP via APNs

1. **Project settings → Cloud Messaging → Apple app configuration**
2. Upload your **APNs Authentication Key** (`.p8`), Key ID, and Team ID.
3. Confirm **Bundle ID** matches `app.getestimates.hw`.
4. `Info.plist` must include the **REVERSED_CLIENT_ID** URL scheme from `GoogleService-Info.plist` (already configured).

### Android — Play Integrity + SHA fingerprints

1. **Project settings → Your apps → Android** (`app.getestimates.hw`)
2. Add **SHA-1** and **SHA-256** for:
   - Local **upload keystore** (from `key.properties`)
   - **Google Play App Signing** certificate (Play Console → Setup → App signing)
3. **App Check → Apps → Android**: register the app, start in **Monitoring**, then **Enforce** after OTP works on internal testing.

### App Check (both platforms)

1. Register iOS and Android apps under **App Check**.
2. **Debug builds**: copy the debug token from Xcode/Android logcat and add it under **Manage debug tokens**.
3. **Release**: use Play Integrity (Android) and App Attest / Device Check (iOS) — activated in `FirebaseInitializer`.
4. Enable **Monitoring** first; switch to **Enforce** only after TestFlight / Play internal testing confirms OTP.

### Release signing (Android)

1. Create an upload keystore and `android/key.properties` (see comments in `android/app/build.gradle.kts`).
2. Until `key.properties` exists, release builds use **debug signing** — not valid for Play Store upload.

## Verify before launch

- [ ] OTP on a **real iPhone** via TestFlight (not simulator-only).
- [ ] OTP on a **real Android device** via Play internal testing.
- [ ] No `appVerificationDisabledForTesting: true` in production code.
- [ ] Store builds use `forceRecaptchaFlow: false` (`kDebugMode` only in debug).
