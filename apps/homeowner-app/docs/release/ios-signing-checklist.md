# iOS Signing Checklist

## Current Status

- Native packaging issue from RecaptchaEnterpriseSDK has been fixed.
- Final IPA export is still blocked by Apple account/provisioning on the release Mac.

## Required Project Facts

- Bundle ID: `app.getestimates.hw`
- Target: `Runner`
- Release entitlements include:
  - `aps-environment`
  - `com.apple.developer.applesignin`

## Required Actions On Release Mac

| Item | Status | Notes |
| --- | --- | --- |
| Apple Developer account added in Xcode | Pending | Required on the release Mac |
| Correct team selected in Runner signing | Pending | Expected team: `Z22AC4CUSG` |
| App ID `app.getestimates.hw` exists | Pending | Confirm in Apple Developer |
| Sign in with Apple capability enabled for App ID | Pending | Required because Apple sign-in exists in app |
| Provisioning profile refreshed | Pending | Must include Sign in with Apple entitlement |
| Automatic signing or manual profile setup validated | Pending | Must succeed for Release config |

## Provisioning Requirements

- Provisioning profile must include `com.apple.developer.applesignin`
- Provisioning profile must match `app.getestimates.hw`
- Signing must apply to Runner Release configuration

## Validation Steps

1. Open [Runner.xcworkspace](/Users/safiullah/Get-Estimates/apps/homeowner-app/ios/Runner.xcworkspace).
2. Select `Runner` target.
3. Confirm Release configuration uses:
   - correct team
   - bundle ID `app.getestimates.hw`
   - Sign in with Apple capability
4. Refresh/download provisioning profiles.
5. Run:

```bash
flutter build ipa --release
```

## Expected Outcome

- Xcode archive succeeds
- IPA export succeeds
- Exported IPA path is produced under `build/ios/ipa/`

## Current Blocker

- The local Mac used in the last run did not have a valid Apple account/profile setup for this app and failed signing after archive.
