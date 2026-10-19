# Meta app measurement

Meta App ID: `28612880348299663` (GET ESTIMATES, supplied by owner).
The `facebook_app_events` Flutter bridge installs native Meta App Events SDKs
on Android/iOS. It does not add Facebook Login or advertisements to the app.

## Configure a measurement-enabled build

1. Copy `config/meta-app-events.example.json` to
   `config/meta-app-events.local.json` (ignored by Git).
2. Enter this Meta app's **Client Token** from Meta Developers → App settings →
   Advanced. Do not use an App Secret, access token, Firebase key or Pixel ID.
3. From `apps/homeowner-app`, run:

   ```sh
   dart run tool/configure_meta_app_events.dart
   flutter build appbundle --release --dart-define-from-file=config/meta-app-events.build.json
   # On macOS:
   flutter build ipa --release --dart-define-from-file=config/meta-app-events.build.json
   ```

   CI can supply `META_APP_ID` and `META_CLIENT_TOKEN` through its existing
   environment secret configuration before running the same preparation command.
   Keep the generated Android properties, iOS local xcconfig and Dart flag file
   private. They are ignored by Git. The client token is embedded in mobile
   binaries by SDK design; never put an App Secret in this integration.

Ordinary builds leave measurement disabled. Automatic native initialization,
automatic events and advertising ID collection are disabled in native config.
Android keeps its existing AD_ID permission removal. The token-less build is
usable and must not be reported as live Meta integration verification.

## Consent and verification

- Home prompts for optional ad measurement before the launch promotion;
  onboarding/login/deep links remain available. Profile Settings → Ad measurement
  lets guests and signed-in users change the choice.
- Only explicit consent permits SDK initialization. iOS additionally requires
  ATT authorization; denied/restricted/undetermined states send no app events.
- Consent is stored locally. Only SDK install/activation/session measurement is
  requested: no account ID, phone, email, profile or business event is supplied.
  Android advertising identifiers remain disabled. No purchase events are added.
- Android explicitly logs and flushes `fb_mobile_activate_app` once per process
  after consent, because the SDK lifecycle activation path requires automatic
  event logging. Automatic logging remains disabled; iOS uses `activateApp`.
- Check **Events Manager → Test Events** on real Android and iOS devices using
  the configured build. Check allow, decline, relaunch and iOS ATT denial.
  Verify app activation and install attribution separately; simulator, static
  analysis and mocked-channel tests do not prove event delivery or attribution.
- Before store release, reconcile store privacy/data-safety disclosures, privacy
  policy, registered package/bundle identities, Meta app/store linkage and any
  platform attribution requirements with the actual shipped configuration.

Sources: [plugin setup and deferred initialization](https://pub.dev/packages/facebook_app_events),
[Apple ATT](https://developer.apple.com/documentation/apptrackingtransparency).
