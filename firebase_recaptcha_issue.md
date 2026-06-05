# Firebase reCAPTCHA Issue - Detailed Report

## Issue Summary
Android app fails to complete phone authentication due to missing reCAPTCHA token, despite successful App Check configuration. iOS app works correctly with the same Firebase project.

---

## Environment Details

### Project Information
- **Firebase Project ID:** get-estimates-pk
- **Project Number:** 420021739984
- **Firebase Console:** https://console.firebase.google.com/project/get-estimates-pk

### Android App Details
- **App ID:** 1:420021739984:android:1d43ca7340efb16a1a99d5
- **Package Name:** app.getestimates.hw
- **SHA-256 Certificate Fingerprint:** `36:8D:4E:06:71:7A:23:F4:F8:AD:3E:18:73:47:CA:DE:4A:34:D1:F4:FB:A7:48:7F:FB:46:D4:55:6E:CC:19:1D`
- **Build Type:** Debug
- **Target SDK:** Android 17 (API 37)
- **Min SDK:** API 21

### iOS App Details (Working Correctly)
- **App ID:** 1:420021739984:ios:6472796df34f98e41a99d5
- **Bundle ID:** app.getestimates.hw
- **Build Type:** Debug
- **Status:** ✅ Phone authentication works with reCAPTCHA

### Flutter/SDK Versions
- **Flutter Version:** 3.24.0+
- **Dart Version:** 3.5.0+
- **firebase_auth:** 6.5.1
- **firebase_app_check:** 0.4.4+1
- **firebase_core:** 4.9.0

---

## Problem Description

### Current Behavior ❌
When attempting phone authentication on Android:
1. User enters phone number (+923097921253)
2. `FirebaseAuth.instance.verifyPhoneNumber()` is called
3. App Check token is successfully exchanged (visible in logs as `appCheckToken: eyJraWQiOiJr…`)
4. reCAPTCHA verification fails
5. Authentication fails with error: `[firebase_auth/missing-recaptcha-token] The request is missing a reCAPTCHA token.`

### Expected Behavior ✅
- Phone authentication should succeed
- reCAPTCHA token should be generated and exchanged
- User should receive SMS OTP verification code

### iOS Behavior (For Comparison)
- iOS app with same Firebase configuration works perfectly
- Phone authentication completes successfully
- reCAPTCHA token is properly generated

---

## Error Logs

### Firebase Auth Error
```
E/FirebaseAuth(11361): [GetAuthDomainTask] Error getting project config. 
Failed with INVALID_CERT_HASH 400

E/FirebaseAuth(11361): [SmsRetrieverHelper] SMS verification code request failed: 
unknown status code: 17201 reCAPTCHA token is missing

E/zza(11361): Failed to get reCAPTCHA token with error 
[There was an error while trying to get your package certificate hash.]
```

### Flutter Error
```
I/flutter(11361): [PhoneAuth][verifyPhoneNumber(verificationFailed)] FirebaseAuthException
I/flutter(11361):   plugin: firebase_auth
I/flutter(11361):   code: missing-recaptcha-token
I/flutter(11361):   message: The request is missing a reCAPTCHA token. 
[ reCAPTCHA token is missing ]
```

### App Check Status (Working)
```
D/com.google.firebase.appcheck.debug.internal.DebugAppCheckProvider(5347): 
Enter this debug secret into the allow list in the Firebase Console for your project: 
2faf66e4-c945-41e9-aa28-a83bd8f8be70

I/flutter(5347): [FirebaseInitializer] App Check activated (debug providers).
I/flutter(5347): appCheckToken: eyJraWQiOiJr… [Successfully exchanged]
```

---

## Configuration Checklist

### ✅ Completed
- [x] App Check configured and working (debug token registered)
- [x] reCAPTCHA Enterprise API enabled in Google Cloud Console
- [x] Firebase Authentication methods enabled (phone, email)
- [x] SHA-256 certificate fingerprint added to Android app settings
- [x] Google Play Services properly configured
- [x] Phone authentication code properly implemented

### ❓ Unclear/Need Verification
- [ ] reCAPTCHA Enterprise API key properly linked to Firebase project
- [ ] reCAPTCHA site settings configured for Android package name
- [ ] reCAPTCHA debug/test mode enabled
- [ ] Certificate hash validation timing (might need propagation time)

---

## Steps to Reproduce

1. Create Flutter app with Firebase Auth + Phone Authentication
2. Configure same Firebase project for iOS and Android
3. Set up App Check with debug tokens for both platforms
4. Register Android app SHA-256 certificate fingerprint in Firebase Console
5. On Android: Call `FirebaseAuth.instance.verifyPhoneNumber()`
6. **Expected:** Phone auth succeeds with reCAPTCHA
7. **Actual:** Error "The request is missing a reCAPTCHA token"

---

## What Has Been Tried

1. ✅ Upgraded all Flutter packages to latest versions
2. ✅ Cleaned all build caches and rebuilt from scratch
3. ✅ Uninstalled and reinstalled app multiple times
4. ✅ Added SHA-256 certificate fingerprint to Firebase Console
5. ✅ Waited for Firebase configuration to propagate (5+ minutes)
6. ✅ Verified App Check is working correctly on Android
7. ✅ Confirmed iOS works with same Firebase project configuration
8. ❌ reCAPTCHA token still missing on Android

---

## Additional Details

### iOS (Working) vs Android (Failing) Comparison

| Aspect | iOS | Android |
|--------|-----|---------|
| App Check | ✅ Working | ✅ Working |
| Phone Auth | ✅ Working | ❌ Failing |
| reCAPTCHA | ✅ Token exchanges | ❌ Token missing |
| Firebase Project | Same | Same |
| SDK Configuration | Same | Same |

### Hypothesis

The issue appears to be specifically with **Android's reCAPTCHA configuration** on the Firebase backend:
- App Check works fine (proves app-to-Firebase communication works)
- iOS phone auth works fine (proves Firebase project is configured correctly)
- Android phone auth fails on reCAPTCHA specifically (proves issue is Android+reCAPTCHA-specific)

This suggests:
- reCAPTCHA Enterprise might not be properly recognizing Android certificate hash
- reCAPTCHA might require additional Android-specific configuration
- There might be a propagation delay beyond normal Firebase sync times

---

## Requested Support Actions

1. **Verify reCAPTCHA Configuration:**
   - Confirm reCAPTCHA Enterprise API is properly linked to Firebase project get-estimates-pk
   - Check if Android app (package: app.getestimates.hw) is properly registered with reCAPTCHA

2. **Certificate Hash Validation:**
   - Verify SHA-256 fingerprint `36:8D:4E:06:71:7A:23:F4:F8:AD:3E:18:73:47:CA:DE:4A:34:D1:F4:FB:A7:48:7F:FB:46:D4:55:6E:CC:19:1D` is correctly registered
   - Check if there's a mismatch or validation issue on Firebase backend

3. **Debug/Test Mode:**
   - Confirm if reCAPTCHA needs specific debug configuration for Android
   - Check if additional API keys or site settings needed for Android app

4. **Logs Analysis:**
   - Check Firebase server logs for why INVALID_CERT_HASH error occurs
   - Verify Android certificate validation process

---

## Contact Information

- **Email:** safi.operationskhirki@gmail.com
- **Firebase Project:** get-estimates-pk
- **Firebase Support Ticket:** [To be assigned]

---

## Additional Notes

- The app is in active development and tested on Android emulator (API 37)
- Same Firebase project works perfectly for iOS
- All other Firebase features (Analytics, Firestore, Cloud Messaging) working normally
- This is blocking phone authentication feature on Android platform
- Issue persists across multiple clean builds and device resets

---

**Please advise on:**
1. Why reCAPTCHA token exchange fails on Android but succeeds on iOS
2. What additional configuration is needed for Android reCAPTCHA
3. How to validate if certificate hash is correctly registered
4. Whether there's a known issue with reCAPTCHA + Firebase Auth on Android
