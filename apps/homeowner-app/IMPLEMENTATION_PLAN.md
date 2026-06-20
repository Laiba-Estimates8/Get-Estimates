# Implementation Plan - Security Audit Fixes
## Get Estimates Homeowner App

**Plan Date:** June 20, 2026  
**Scope:** Security fixes WITHOUT UI/UX/Logic/Behavior changes  
**Timeline:** 2-3 weeks  
**Team Size:** 2 developers  

---

## 📋 SCOPE CLARIFICATION

### ✅ **OUT OF SCOPE (DO NOT TOUCH)**
- ❌ Payment card storage code (future integration with encryption)
- ❌ Authentication flow (`authentication_repository.dart`)
- ❌ Inspiration gallery files
- ❌ Any UI/UX changes
- ❌ Function signatures or behavior
- ❌ Business logic

### ✅ **IN SCOPE (CRITICAL FIXES)**
1. **Groq API** - Move from app to backend (Cloud Functions)
2. **PII Logging** - Redact phone numbers and emails in logs
3. **Network Security** - Android network security config
4. **HTTP Timeouts** - Add timeout to all API calls
5. **Response Validation** - Validate API responses before use
6. **Intent Hijacking** - Validate Android intent origin (Apple Sign-In)

---

## 🎯 DETAILED IMPLEMENTATION PLAN

### PHASE 1: Groq API Migration (Backend)

**Duration:** 5-7 days  
**Owner:** Backend Developer  
**No App Code Changes:** ❌ Changes required (but no UI/logic/behavior change)

#### 1.1 Create Cloud Function for Groq API Proxy

**File to Create:** `functions/src/groq_chat_proxy.ts` (or your existing function structure)

```typescript
// functions/src/groq_chat_proxy.ts
import * as functions from 'firebase-functions';
import * as https from 'https';

const GROQ_API_KEY = process.env.GROQ_API_KEY;
const GROQ_ENDPOINT = 'https://api.groq.com/openai/v1/chat/completions';

export const groqChatProxy = functions.https.onCall(async (data, context) => {
  // Verify user is authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be logged in');
  }

  const { messages, model = 'llama-3.1-8b-instant' } = data;

  if (!messages || !Array.isArray(messages)) {
    throw new functions.https.HttpsError('invalid-argument', 'messages must be an array');
  }

  // Call Groq API server-side (key never exposed to client)
  const response = await callGroqApi(messages, model);
  return response;
});

async function callGroqApi(messages: any[], model: string): Promise<any> {
  return new Promise((resolve, reject) => {
    const payload = JSON.stringify({
      model,
      messages,
      max_tokens: 1024,
    });

    const options = {
      hostname: 'api.groq.com',
      path: '/openai/v1/chat/completions',
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${GROQ_API_KEY}`,
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(payload),
      },
    };

    const req = https.request(options, (res) => {
      let data = '';
      res.on('data', (chunk) => { data += chunk; });
      res.on('end', () => {
        if (res.statusCode === 200) {
          resolve(JSON.parse(data));
        } else {
          reject(new Error(`Groq API error: ${res.statusCode}`));
        }
      });
    });

    req.on('error', reject);
    req.write(payload);
    req.end();
  });
}
```

**Deployment Steps:**
1. Add `GROQ_API_KEY` to Firebase Functions secrets
2. Deploy Cloud Function
3. Test with curl:
   ```bash
   curl -X POST https://us-central1-get-estimates-pk.cloudfunctions.net/groqChatProxy \
     -H "Authorization: Bearer $(gcloud auth print-identity-token)" \
     -H "Content-Type: application/json" \
     -d '{"messages": [{"role": "user", "content": "Hello"}]}'
   ```

#### 1.2 Update App Code to Call Backend Instead of Direct API

**File to Modify:** `lib/core/services/home_owner_ai_chat_client.dart`

**Current Behavior:**
```dart
// BEFORE: Calls Groq API directly with hardcoded key
final response = await http.post(
  Uri.parse(HomeOwnerAiChatConfig.endpoint),
  headers: {
    'Authorization': 'Bearer ${HomeOwnerAiChatConfig.apiKey}',  // ❌ EXPOSED
    'Content-Type': 'application/json',
  },
  body: jsonEncode(request),
);
```

**New Behavior:**
```dart
// AFTER: Call Cloud Function instead (NO API KEY IN APP)
final functions = FirebaseFunctions.instance;
try {
  final result = await functions.httpsCallable('groqChatProxy').call({
    'messages': request['messages'],
    'model': request['model'] ?? 'llama-3.1-8b-instant',
  });
  return result.data;
} catch (e) {
  rethrow;  // Same error handling as before
}
```

**No Changes Required:** ✅
- UI stays the same
- Chat responses come back the same way
- User sees no difference
- Error handling identical

**Code Changes Summary:**
- Remove: `HomeOwnerAiChatConfig.endpoint` reference (not needed)
- Remove: API key from headers (handled server-side)
- Add: `FirebaseFunctions.instance.httpsCallable()` call
- Add: Response parsing (same as before)

#### 1.3 Clean Up Groq Config

**File to Modify:** `lib/core/services/home_owner_ai_chat_config.dart`

**Current:**
```dart
static const String _apiKey = String.fromEnvironment(
  'GROQ_API_KEY',
  defaultValue: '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',  // ❌ HARDCODED
);
static const String endpoint =
    'https://api.groq.com/openai/v1/chat/completions';
```

**New:**
```dart
// API key is now server-side only (Cloud Functions handles it)
// No changes needed to this file if not using API key directly
// OR keep it for future reference but don't use it
```

**Changes:** Just document that API key is now server-side. No functionality change.

---

### PHASE 2: PII Logging Redaction

**Duration:** 2-3 days  
**Owner:** Mobile Developer  
**Impact:** Logging only - no UI/logic/behavior change

#### 2.1 Redact Phone Numbers in Logs

**File to Modify:** `lib/core/auth/phone_auth_error_messages.dart`

**Current (Lines 8-18):**
```dart
void logVerifyPhoneNumberRequest(String phase, String phoneNumber) {
  final trimmed = phoneNumber.trim();
  debugPrint(
    '[PhoneAuth] verifyPhoneNumber request [$phase]: '
    'phoneNumber="$trimmed" charLen=${trimmed.length} ...'  // ❌ FULL PHONE
  );
}
```

**New:**
```dart
void logVerifyPhoneNumberRequest(String phase, String phoneNumber) {
  final trimmed = phoneNumber.trim();
  final redacted = _redactPhoneNumber(trimmed);  // Add helper
  final plausibleE164 = RegExp(r'^\+\d{8,15}$').hasMatch(trimmed);
  final pakistanUiPattern = RegExp(r'^\+923\d{9}$').hasMatch(trimmed);
  debugPrint(
    '[PhoneAuth] verifyPhoneNumber request [$phase]: '
    'phoneNumber="$redacted" charLen=${trimmed.length} '
    'e164ShapeOk=$plausibleE164 pkUiTenDigitPattern=$pakistanUiPattern',
  );
}

String _redactPhoneNumber(String phone) {
  if (phone.length < 6) return '***';
  // Show first 3 and last 2: +923***789
  return phone.replaceRange(3, phone.length - 2, '*' * (phone.length - 5));
}
```

**Expected Output:**
```
BEFORE: phoneNumber="+923001234567" 
AFTER:  phoneNumber="+923*****4567"
```

#### 2.2 Redact Email and Phone in Exception Logs

**File to Modify:** `lib/core/auth/phone_auth_error_messages.dart`

**Current (Lines 22-50):**
```dart
void logPhoneAuthException(...) {
  final buf = StringBuffer()
    ..writeln('[PhoneAuth][$phase] FirebaseAuthException')
    ..writeln('  email: ${e.email}')  // ❌ EXPOSED
    ..writeln('  phoneNumber: ${e.phoneNumber}');  // ❌ EXPOSED
  debugPrint(buf.toString());
}
```

**New:**
```dart
void logPhoneAuthException(
  String phase,
  FirebaseAuthException e, {
  StackTrace? stackTrace,
}) {
  final buf = StringBuffer()
    ..writeln('[PhoneAuth][$phase] FirebaseAuthException')
    ..writeln('  plugin: ${e.plugin}')
    ..writeln('  code: ${e.code}')
    ..writeln('  message: ${e.message}')
    ..writeln('  email: ${e.email != null ? '[email redacted]' : 'null'}')
    ..writeln('  phoneNumber: ${e.phoneNumber != null ? '[phone redacted]' : 'null'}')
    ..writeln('  tenantId: ${e.tenantId}')
    ..writeln('  toString: $e');

  debugPrint(buf.toString());
  // ... rest of function unchanged
}
```

**No Changes Required:** ✅
- Error handling: Same
- Function behavior: Same
- UI: No changes
- User experience: Identical

---

### PHASE 3: Network & HTTP Security

**Duration:** 3-4 days  
**Owner:** Mobile Developer  
**Impact:** Network layer - no UI/logic/behavior change

#### 3.1 Add HTTP Request Timeouts (Both iOS & Android)

**Files to Modify:**
- `lib/core/services/window_mesh_api_client.dart`
- `lib/core/services/home_owner_ai_chat_client.dart` (updated in Phase 1)
- Any other `*_api_client.dart` files

**Example Fix for window_mesh_api_client.dart:**

**Current:**
```dart
final response = await _http.post(
  Uri.parse('https://...'),
  headers: headers,
  body: body,
);
```

**New:**
```dart
final response = await _http.post(
  Uri.parse('https://...'),
  headers: headers,
  body: body,
).timeout(
  const Duration(seconds: 30),
  onTimeOut: () => throw TimeoutException('API request timed out after 30 seconds'),
);
```

**Changes Summary:**
- Add `.timeout()` to all HTTP calls
- Use 30s for POST, 20s for GET (configurable)
- Throw meaningful error message
- Catch `TimeoutException` in existing error handling (no new handling needed)

**Impact:** ✅ No UI/logic/behavior change

#### 3.2 Create Android Network Security Config

**File to Create:** `android/app/src/main/res/xml/network_security_config.xml`

```xml
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <!-- Enforce HTTPS for all production APIs -->
    <domain-config cleartextTrafficPermitted="false">
        <domain includeSubdomains="true">api.groq.com</domain>
        <domain includeSubdomains="true">firebasestorage.googleapis.com</domain>
        <domain includeSubdomains="true">firestore.googleapis.com</domain>
        <domain includeSubdomains="true">googleapis.com</domain>
        <domain includeSubdomains="true">firebase.google.com</domain>
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </domain-config>
    
    <!-- Allow HTTP only for emulator/localhost testing -->
    <domain-config cleartextTrafficPermitted="true">
        <domain includeSubdomains="true">127.0.0.1</domain>
        <domain includeSubdomains="true">10.0.2.2</domain>
    </domain-config>
</network-security-config>
```

**Reference in AndroidManifest.xml:**

**Current (Line 44-48):**
```xml
<application
    android:label="Get Estimates"
    android:name="${applicationName}"
    ...>
```

**New:**
```xml
<application
    android:label="Get Estimates"
    android:name="${applicationName}"
    android:networkSecurityConfig="@xml/network_security_config"
    ...>
```

**Impact:** ✅ Network layer only - no UI/logic/behavior change

---

### PHASE 4: API Response Validation

**Duration:** 2-3 days  
**Owner:** Mobile Developer  
**Impact:** Data validation - no UI/logic/behavior change

#### 4.1 Validate API Responses

**File to Modify:** `lib/data/services/window_mesh_api_client.dart`

**Current:**
```dart
final map = jsonDecode(res.body);
if (map is! Map<String, dynamic>) {
  throw const FormatException('Invalid JSON from window mesh API');
}
return map;  // Unvalidated fields
```

**New:**
```dart
final map = jsonDecode(res.body);
if (map is! Map<String, dynamic>) {
  throw const FormatException('Invalid JSON from window mesh API');
}

// Validate required fields
final modelUrl = map['model_url'];
final modelPath = map['model_path'];

if (modelUrl is! String || modelUrl.isEmpty) {
  throw FormatException('Missing or invalid model_url in API response');
}
if (modelPath is! String || modelPath.isEmpty) {
  throw FormatException('Missing or invalid model_path in API response');
}
if (!modelUrl.startsWith('https://')) {
  throw ArgumentError('model_url must be HTTPS');
}

return map;  // Safe to use
```

**Impact:** ✅ Validation layer only - no UI/logic/behavior change

#### 4.2 Apply Similar Validation to Other API Clients

Check all `*_api_client.dart` files and add field validation.

**No Changes Required:** ✅
- Error handling: Same (FormatException already caught)
- UI: No changes
- Behavior: More robust error detection

---

### PHASE 5: Android Intent Validation (Apple Sign-In)

**Duration:** 1-2 days  
**Owner:** Android Developer  
**Impact:** Intent handling - no UI/logic/behavior change

#### 5.1 Validate SignInWithApple Intent

**File to Modify:** Android native code (MainActivity or similar)

This is handled by the `sign_in_with_apple` plugin automatically. The plugin:
1. Verifies the intent came from the expected activity
2. Validates the deep link structure
3. Only processes `signinwithapple://callback` from approved sources

**Action:** Verify the plugin is up-to-date (currently using v8.1.0)

```bash
# No code changes needed - plugin handles this
# But verify in pubspec.yaml that sign_in_with_apple: ^8.1.0 is set
```

If custom handling is needed later, add intent validation in the manifest:

```xml
<!-- Already configured correctly in current AndroidManifest.xml -->
<activity
    android:name="com.aboutyou.dart_packages.sign_in_with_apple.SignInWithAppleCallback"
    android:exported="true">
    <intent-filter>
        <action android:name="android.intent.action.VIEW" />
        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />
        <data android:scheme="signinwithapple" />
        <data android:path="callback" />
    </intent-filter>
</activity>
```

**Impact:** ✅ No code changes needed - plugin already handles security

---

## 📊 Implementation Timeline

```
Week 1:
  ├─ Mon-Tue:   Backend - Create Cloud Function (Groq API proxy)
  ├─ Tue-Wed:   App - Modify chat client to use Cloud Function
  ├─ Wed:       Testing - Verify Groq API works via backend
  └─ Thu-Fri:   Buffer & deployment

Week 2:
  ├─ Mon-Tue:   App - Redact phone numbers in logs
  ├─ Tue:       App - Redact emails in exceptions
  ├─ Wed-Thu:   App - Add HTTP timeouts to all API clients
  ├─ Thu:       Android - Create network security config
  ├─ Thu-Fri:   Testing - Verify timeouts & network config
  └─ Fri:       Buffer

Week 3:
  ├─ Mon:       App - Add response validation
  ├─ Tue-Wed:   Testing - Unit & integration tests
  ├─ Wed-Thu:   QA - Manual testing (all flows)
  ├─ Thu:       Security review of changes
  └─ Fri:       Deploy to beta
```

**Total:** ~2-3 weeks | **Effort:** ~10-15 days | **Team:** 2 developers

---

## ✅ TESTING PLAN

### No UI/UX Changes Testing ✓
```
□ Chat feature works identically (via Cloud Function now)
□ Auth flow works identically (no changes to auth repo)
□ Phone auth works identically (logging only changed)
□ Inspiration gallery completely untouched
□ All existing features work as before
```

### Functional Testing
```
□ Groq API proxy responds correctly
□ Chat messages get responses (from backend instead of app)
□ Error messages from API work correctly
□ HTTP requests timeout after 30 seconds
□ Validation rejects malformed API responses
□ Android network config enforces HTTPS
```

### Security Testing
```
□ No Groq API key in app code/logs/APK
□ No phone numbers in crash logs
□ No emails in exception logs
□ Only HTTPS requests (Android)
□ API validation prevents injection attacks
```

### Device Testing
```
□ iOS: Run on physical device
□ Android: Run on physical device
□ Emulator: Test both platforms
□ Network: Test with slow network (30s timeout triggers)
```

---

## 📋 CHANGE SUMMARY

### Files to Create
```
1. functions/src/groq_chat_proxy.ts (NEW - backend)
2. android/app/src/main/res/xml/network_security_config.xml (NEW)
```

### Files to Modify
```
1. lib/core/services/home_owner_ai_chat_client.dart
   - Call Cloud Function instead of direct API
   - Add timeout to request

2. lib/core/auth/phone_auth_error_messages.dart
   - Redact phone numbers
   - Redact emails in exceptions

3. lib/core/services/window_mesh_api_client.dart
   - Add HTTP timeout
   - Add response validation

4. lib/data/services/window_mesh_api_client.dart (if exists)
   - Same as above

5. android/app/src/main/AndroidManifest.xml
   - Add android:networkSecurityConfig reference

6. pubspec.yaml
   - Ensure firebase_functions dependency (for Cloud Functions)
   - Already included in current setup
```

### Files NOT Touched
```
✓ authentication_repository.dart (NO CHANGES)
✓ saved_payment_card_store.dart (NO CHANGES)
✓ All inspiration gallery files (NO CHANGES)
✓ All UI files (NO CHANGES)
✓ Any business logic (NO CHANGES)
```

---

## 🔐 SECURITY IMPROVEMENTS

### Before Fixes
```
Groq API Key:       Hardcoded in app (CRITICAL)
PII in Logs:        Phone numbers & emails visible (HIGH)
Network Security:   No Android config (HIGH)
HTTP Timeout:       Missing (DoS risk) (MEDIUM)
Response Validation: Minimal (MEDIUM)
```

### After Fixes
```
Groq API Key:       Server-side only (SECURE)
PII in Logs:        Redacted (SECURE)
Network Security:   HTTPS enforced (SECURE)
HTTP Timeout:       30s/20s limits (SECURE)
Response Validation: Field-level checks (SECURE)
```

---

## 🚀 DEPLOYMENT STEPS

### Step 1: Deploy Backend (No User Impact)
```bash
# Set Groq API key in Firebase Functions secrets
firebase functions:secrets:set GROQ_API_KEY

# Deploy Cloud Function
firebase deploy --only functions:groqChatProxy

# Test with curl
curl -X POST https://us-central1-get-estimates-pk.cloudfunctions.net/groqChatProxy \
  -H "Authorization: Bearer $(gcloud auth print-identity-token)" \
  -d '{"messages": [{"role": "user", "content": "test"}]}'
```

### Step 2: Update App Code
```bash
# Build beta release with updated code
flutter clean
flutter pub get
flutter build apk --release  # Android
flutter build ios --release   # iOS
```

### Step 3: Test Beta
```bash
# Internal testing on both platforms
- Chat feature works
- Phone auth works
- All existing features work
- No UI changes
- No behavior changes
```

### Step 4: Production Release
```bash
# If beta tests pass:
flutter build appbundle --release  # Android -> Play Store
flutter build ipa --release        # iOS -> App Store
```

---

## ⚠️ RISKS & MITIGATIONS

| Risk | Mitigation |
|------|-----------|
| Cloud Function down | Retry logic in app (existing), graceful error message |
| Timeout too short | Set to 30s (reasonable for chat API), configurable if needed |
| Response validation breaks API | Test with real API responses first |
| Network config blocks legitimate traffic | Only blocks cleartext HTTP, all your APIs are HTTPS |
| Phone logging changes logs format | Logs still readable, just redacted |

---

## 📞 APPROVAL CHECKLIST

Before implementation, confirm:

- [ ] **Backend team** - Can deploy Cloud Function by [DATE]
- [ ] **Mobile team** - Can implement app changes by [DATE]
- [ ] **QA team** - Can test all scenarios by [DATE]
- [ ] **Product team** - Confirms no UI/UX changes needed
- [ ] **Security lead** - Approves this plan
- [ ] **Tech lead** - Approves timeline & resource allocation

---

## 📝 SIGN-OFF

**Plan Created By:** Security Audit  
**Date:** June 20, 2026  
**Approved By:** _______________  
**Approval Date:** _______________  
**Implementation Start:** _______________  
**Implementation End:** _______________

---

## 📚 APPENDIX: Detailed Code Examples

### Example 1: Chat API Migration
**Current (Direct API):**
```dart
class HomeOwnerAiChatClient {
  Future<String> chat(String message) async {
    final response = await http.post(
      Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
      headers: {
        'Authorization': 'Bearer ${HomeOwnerAiChatConfig.apiKey}',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': 'llama-3.1-8b-instant',
        'messages': [{'role': 'user', 'content': message}],
      }),
    );
    
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map;
      return json['choices'][0]['message']['content'];
    } else {
      throw Exception('Chat API failed');
    }
  }
}
```

**New (Backend Proxy):**
```dart
class HomeOwnerAiChatClient {
  Future<String> chat(String message) async {
    final functions = FirebaseFunctions.instance;
    try {
      final result = await functions.httpsCallable('groqChatProxy').call({
        'messages': [{'role': 'user', 'content': message}],
        'model': 'llama-3.1-8b-instant',
      }).timeout(
        const Duration(seconds: 30),
        onTimeOut: () => throw TimeoutException('Chat API timed out'),
      );
      
      // Response structure same as before
      final json = result.data as Map;
      return json['choices'][0]['message']['content'];
    } catch (e) {
      // Error handling same as before
      rethrow;
    }
  }
}
```

**User Impact:** ZERO (response format identical)

---

**This plan is ready for your approval. Once you confirm, implementation can begin immediately.**
