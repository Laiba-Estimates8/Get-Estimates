# Firebase Android signing certificates — Get Estimates Homeowner

**App ID:** `app.getestimates.hw`  
**Firebase project:** `get-estimates-pk` (verify in [Firebase Console](https://console.firebase.google.com))

Phone Auth, Google Sign-In, and Play Integrity all depend on Firebase knowing the **SHA-1** and **SHA-256** of every certificate that can sign an APK/AAB users install. You register **fingerprints only** in Firebase — you do **not** upload `.jks` / `.keystore` files to Firebase.

---

## Certificate fingerprint checklist

Register each row in **Firebase Console → Project settings → Your apps → Android (`app.getestimates.hw`) → Add fingerprint**.

| # | Certificate | Used when | SHA-1 | SHA-256 | Firebase status |
|---|-------------|-----------|-------|---------|-----------------|
| 1 | **Upload key** (`android/upload-keystore.jks`, alias `upload`) | `flutter build apk/aab --release` with `android/key.properties`; sideloaded release APKs | `BE:20:04:7F:E5:8E:73:3B:76:88:AF:81:5E:37:2B:4D:CF:C7:22:C9` | `C7:7F:20:0C:1F:01:B9:6A:26:A4:CA:DF:C9:DD:91:04:39:4A:32:DE:93:7F:AD:00:50:4B:95:80:C9:54:95:00` | ✅ Registered |
| 2 | Debug key (`~/.android/debug.keystore`, alias `androiddebugkey`) | `flutter run` on a physical device/emulator (debug build) | `17:3E:7F:F3:40:54:2C:F2:85:9E:AA:B7:8E:D8:67:D9:C4:6D:DB:58` | `71:4A:66:5E:8D:F7:12:55:78:CF:23:D6:48:4A:48:05:89:25:EC:43:DB:DB:C6:E7:92:0D:08:64:86:75:BD:2A` | ⏳ Add to Firebase |
| 3 | **Play App Signing key** (Google-managed; no local keystore) | Play internal / closed / open testing and production installs from Play Store | `C4:6D:64:92:E7:36:A4:30:01:80:B0:C5:A5:1E:64:87:DA:8D:31:29` | `72:F0:F3:CA:E3:42:2E:D0:05:57:E9:1F:88:D7:12:38:7C:0C:74:64:7C:AC:10:8C:F3:DC:60:6C:B7:67:35:19` | ⏳ Add SHA-1 + SHA-256 to Firebase |

**Play Console sources:** App signing key certificate + Digital Asset Links JSON (same SHA-256).

---

## Firebase Console verification steps

1. Open [Firebase Console](https://console.firebase.google.com) → your project → **Project settings** (gear).
2. Under **Your apps**, select Android **Get Estimates** / `app.getestimates.hw`.
3. Scroll to **SHA certificate fingerprints**.
4. Confirm these appear (SHA-1 and SHA-256 each count as one line; Firebase may show both):

   - [x] Upload key — SHA-256 `C7:7F:20:0C:...:95:00`
   - [ ] Debug key — SHA-256 `71:4A:66:5E:...:BD:2A`
   - [ ] Play App Signing — SHA-1 `C4:6D:64:92:...:31:29` and SHA-256 `72:F0:F3:CA:...:35:19`

5. After adding Play fingerprints, wait **5–10 minutes** before retesting phone OTP on a Play-installed build.

**Optional:** In [Google Cloud Console](https://console.cloud.google.com) → **APIs & Services → Credentials**, open the **Android** OAuth 2.0 client for this package and confirm the same SHA-1 entries (Google Sign-In uses that list).

---

## Which certificate applies to each scenario

| Scenario | Command / install source | Signing certificate | Keystore file on disk? |
|----------|--------------------------|---------------------|-------------------------|
| Local dev on device/emulator | `flutter run` | **Debug** | Yes — `~/.android/debug.keystore` |
| Local release APK/AAB (sideload, internal file share) | `flutter build apk --release` / `appbundle` with `key.properties` | **Upload** | Yes — `android/upload-keystore.jks` |
| Play internal / closed / open / production | Install from Play Store (Google re-signs) | **Play App Signing** | **No** — Google holds the private key |
| Play “upload key” mismatch | You upload AAB signed with upload key; Google re-signs with app signing key | Upload signs **upload**; users run **app signing** cert | Upload: `upload-keystore.jks` |

**Rule:** Firebase must list every cert that can appear on a device. Missing **Play App Signing** SHAs is the usual cause of phone auth / reCAPTCHA failures on Play testing while sideloaded release builds work.

---

## Keystore files vs Firebase registration

| Question | Answer |
|----------|--------|
| Do I upload keystores to Firebase? | **No.** Only SHA-1 / SHA-256 fingerprints. |
| Do I need the keystore files locally? | **Yes**, for **building** signed artifacts (upload + debug). Play App Signing has **no** local keystore. |
| What must stay secret / backed up? | `upload-keystore.jks`, `android/key.properties` (passwords), and Play Console access. Store backups offline; never commit passwords. |
| What about `android/app/homeowner-release.keystore`? | Separate file; **not** referenced in `key.properties` today. Release builds use `upload-keystore.jks`. If unused, archive or document its password separately. |

---

## Extract fingerprints (reference commands)

**Upload key** (password from `android/key.properties`):

```bash
cd apps/homeowner-app/android
keytool -list -v -keystore upload-keystore.jks -alias upload
```

**Debug key** (default Android debug credentials):

```bash
keytool -list -v \
  -keystore ~/.android/debug.keystore \
  -alias androiddebugkey \
  -storepass android -keypass android
```

**Play App Signing** — read only from Play Console (you cannot run `keytool` on Google’s key).

---

## Related docs

- [LAUNCH_PHONE_AUTH.md](./LAUNCH_PHONE_AUTH.md) — APNs, App Check, Play Integrity, OTP troubleshooting
- `android/key.properties.example` — release signing layout (real `key.properties` is gitignored)

---

## Quick troubleshooting

| Symptom | Likely cause |
|---------|----------------|
| OTP works on sideloaded release APK, fails on Play internal track | **Play App Signing** SHA-1/256 not in Firebase |
| OTP works on emulator/USB debug, fails on nothing else | Missing **upload** or **Play** fingerprints |
| `invalid reCAPTCHA token` on Play build | Same as above + confirm App Check / Play Integrity linked |
| OTP fails immediately after adding SHA | Wait 5–10 min; uninstall app; reinstall from same source |

**Last updated:** 2026-06-02 — Play App Signing SHA-256 confirmed from Play Console / Digital Asset Links JSON.

### Copy-paste for Firebase (Play App Signing only)

```
SHA-1:   C4:6D:64:92:E7:36:A4:30:01:80:B0:C5:A5:1E:64:87:DA:8D:31:29
SHA-256: 72:F0:F3:CA:E3:42:2E:D0:05:57:E9:1F:88:D7:12:38:7C:0C:74:64:7C:AC:10:8C:F3:DC:60:6C:B7:67:35:19
```

Upload key SHA-256 (already registered): `C7:7F:20:0C:1F:01:B9:6A:26:A4:CA:DF:C9:DD:91:04:39:4A:32:DE:93:7F:AD:00:50:4B:95:80:C9:54:95:00`
