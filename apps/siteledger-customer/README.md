# SiteLedger Customer

SiteLedger Customer is a standalone React Native / Expo app for construction clients. It has its own package name, application ID, startup screen, authentication UI and customer navigation. It does not import or open the Admin app.

## Customer flow

- Sign in with the phone number assigned by the project administrator. WhatsApp OTP uses the shared Get Estimates Firebase callable and App Check; customers can use Firebase Phone Auth SMS as a fallback. The SiteLedger API verifies the Firebase token and customer role before returning assigned project data.
- View project stage, progress, site address, budget summary, updates, delivery receipts and current delivery location.
- A delivery location is shown only while a team member is actively sharing it. The location API exposes the latest point for up to 90 seconds and does not retain a route history.
- Use the separate customer bottom navigation for Overview, Deliveries, Updates and Profile.

## Production API and map setup

The API defaults to the production SiteLedger Cloud Run service. For Android, provide a Google Maps Android SDK key through `GOOGLE_MAPS_ANDROID_API_KEY` at build time; the key must be restricted to the app's Android package, signing certificate and the Maps SDK for Android. `EXPO_PUBLIC_GOOGLE_MAPS_ANDROID_API_KEY` controls the app's map setup indicator. Do not commit a real key. With no key, the app explains that map setup is required instead of showing a fake map. iOS uses Apple Maps by default.

The project site pin is configured by the admin team. Current delivery GPS is shared from the admin Deliveries screen while that screen is active; the customer app refreshes the latest point periodically. Configure platform permissions and build a new native app binary after changing map keys or native plugins.

## Firebase OTP setup

The Android package `com.getestimates.siteledger.customer` and iOS bundle `com.getestimates.siteledger.customer` are registered in the existing `get-estimates-pk` Firebase project. Their downloaded app configs are in `firebase/android/google-services.json` and `firebase/ios/GoogleService-Info.plist`; `app.config.js` includes the native Firebase plugins when platform configs are present. The local Android debug signing SHA-1/SHA-256 fingerprints are registered. Before release, add the release signing fingerprints, enable/register Firebase Phone Authentication and App Check for both apps (Play Integrity on Android; App Attest with DeviceCheck fallback on iOS), and register the debug App Check token emitted by a debug install. The shared Cloud Functions role update and SiteLedger API Firebase-token exchange are source changes only and must be deployed before live sign-in works.

## Run

Install dependencies with `npm ci`, then run `npm start`. Expo can launch Android, iOS or web when the corresponding toolchain is available. For Android release builds, use the app's Expo/Gradle configuration and a release signing key. Building an iOS archive requires macOS and Xcode.
