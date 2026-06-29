# Android Signing Checklist

## Current Status

- Android app bundle packaging passes.
- Android Play signing is not yet complete in this environment.
- Final signing will be handled later on the release PC with the existing upload keystore.

## Required Project Facts

- Application ID: `app.getestimates.hw`
- Release artifact target: Android App Bundle (`.aab`)

## Required Files On Release PC

| Item | Status | Notes |
| --- | --- | --- |
| Upload keystore file | Pending | Must exist on release PC |
| `android/key.properties` | Pending | Must point to upload keystore |
| Key alias | Pending | Required in `key.properties` |
| Store password | Pending | Required in `key.properties` |
| Key password | Pending | Required in `key.properties` |

## `android/key.properties` Template

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=YOUR_KEY_ALIAS
storeFile=/absolute/path/to/upload-keystore.jks
```

## Release PC Validation Steps

1. Place the upload keystore on the release PC.
2. Create or update `android/key.properties`.
3. Run:

```bash
flutter build appbundle --release
```

4. Confirm signed output exists at:

```text
build/app/outputs/bundle/release/app-release.aab
```

## Google Play Requirements

- Use the existing upload keystore intended for Play upload.
- If Play App Signing is enabled, confirm the upload key matches the Play Console configuration.
- If signing material changes, update any required SHA fingerprints in Firebase/Google services.

## Current Limitation

- Do not mark Android signing complete until the release PC produces the final signed `.aab`.
