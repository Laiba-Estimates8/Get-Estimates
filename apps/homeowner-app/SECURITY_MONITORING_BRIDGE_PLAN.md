# Security & Monitoring Bridge Plan

**Project:** Centralized Error Logging + Cyber Security Infrastructure  
**Scope:** Homeowner App + Fabricator App (iOS & Android)  
**Date:** June 20, 2026  
**Status:** STRATEGIC PLAN

---

## 🎯 OBJECTIVES

### 1. Centralized Error Monitoring
- Aggregate all errors from both apps
- Real-time notifications to developers
- Email alerts for critical issues
- Dashboard for monitoring

### 2. Anti-Cloning Protection
- Prevent unauthorized app copying
- Detect tampered/repackaged APKs/IPAs
- Block emulator/simulator abuse
- Verify app integrity

### 3. Data Theft Prevention
- Encrypt sensitive communications
- Secure API authentication
- Request signing & verification
- Certificate pinning

### 4. Content/IP Protection
- Prevent screenshot/screen recording
- Watermark sensitive data
- License verification
- Anti-reverse engineering

### 5. Cyber Security Hardening
- Rate limiting on APIs
- DDoS protection
- Anomaly detection
- Audit logging for all actions

---

## 📊 ARCHITECTURE OVERVIEW

```
┌─────────────────────────────────────────────────────────────┐
│                    CLIENT APPS                              │
│  ┌──────────────────────┐     ┌──────────────────────┐     │
│  │ Homeowner App        │     │ Fabricator App       │     │
│  │ (iOS & Android)      │     │ (iOS & Android)      │     │
│  └──────┬───────────────┘     └──────┬───────────────┘     │
└─────────┼──────────────────────────────┼───────────────────┘
          │                              │
          └──────────────┬───────────────┘
                         │
        ┌────────────────┴────────────────┐
        │  ERROR COLLECTION SDK          │
        │  - Crash logging               │
        │  - Firebase events             │
        │  - Custom error tracking       │
        │  - Performance monitoring      │
        └────────────────┬───────────────┘
                         │
        ┌────────────────▼────────────────────────────┐
        │  SECURITY & MONITORING BRIDGE (Server)     │
        │                                             │
        │  ┌─────────────────────────────────────┐   │
        │  │ Error Processing Engine             │   │
        │  │ - Parse & categorize errors         │   │
        │  │ - Severity assessment               │   │
        │  │ - Deduplication                     │   │
        │  └─────────────────────────────────────┘   │
        │                                             │
        │  ┌─────────────────────────────────────┐   │
        │  │ Notification Service                │   │
        │  │ - Email alerts (SMTP)               │   │
        │  │ - Slack/Teams notifications         │   │
        │  │ - Push notifications                │   │
        │  │ - SMS for critical issues           │   │
        │  └─────────────────────────────────────┘   │
        │                                             │
        │  ┌─────────────────────────────────────┐   │
        │  │ Security Engine                     │   │
        │  │ - Device verification               │   │
        │  │ - Integrity checks                  │   │
        │  │ - Tamper detection                  │   │
        │  │ - Request validation                │   │
        │  └─────────────────────────────────────┘   │
        │                                             │
        │  ┌─────────────────────────────────────┐   │
        │  │ Analytics & Dashboard               │   │
        │  │ - Real-time monitoring              │   │
        │  │ - Error trends                      │   │
        │  │ - Security threats                  │   │
        │  │ - User session tracking             │   │
        │  └─────────────────────────────────────┘   │
        └────────────────┬────────────────────────────┘
                         │
        ┌────────────────┴─────────────┬──────────────┐
        │                              │              │
    ┌───▼────┐                  ┌─────▼──┐    ┌─────▼──┐
    │Database │                  │  Email │    │Firebase│
    │(MySQL)  │                  │  SMTP  │    │ Realtime
    └─────────┘                  └────────┘    └────────┘
```

---

## 🛠️ PHASE 1: ERROR LOGGING & MONITORING SYSTEM

### 1.1 Error Collection SDK (Mobile)

**Location:** `packages/error_monitoring_sdk`

```dart
class ErrorMonitoringService {
  static final instance = ErrorMonitoringService._();
  
  // Initialize with server URL & API key
  Future<void> init({
    required String serverUrl,
    required String apiKey,
    required String appName,
    required String appVersion,
  })

  // Log application errors
  void logError(
    String message, {
    dynamic error,
    StackTrace? stackTrace,
    ErrorSeverity severity = ErrorSeverity.medium,
    Map<String, dynamic>? customData,
  })

  // Log Firebase events
  void logFirebaseEvent(String eventName, Map<String, dynamic>? parameters)

  // Log user actions for audit trail
  void logUserAction(String action, {Map<String, dynamic>? details})

  // Log security events (login, permission changes, etc)
  void logSecurityEvent(SecurityEventType type, {Map<String, dynamic>? details})

  // Log performance metrics
  void logPerformanceMetric(String name, Duration duration)

  // Log API calls
  void logApiCall(
    String endpoint,
    String method,
    int statusCode,
    Duration duration,
  )
}

enum ErrorSeverity { low, medium, high, critical }
enum SecurityEventType { login, logout, permissionChange, dataAccess, failedAuth }
```

**Features:**
- Automatic crash reporting
- Network error logging
- Firebase event integration
- Batch upload (minimize data usage)
- Local queue if offline
- Encryption in transit

### 1.2 Error Processing Backend

**Technology Stack:**
- Node.js/Express (or Firebase Cloud Functions)
- MongoDB/PostgreSQL for storage
- Elasticsearch for indexing

**Endpoints:**
```
POST /api/v1/errors/report
  - Accept error logs from apps
  - Validate authenticity
  - Store and process

GET /api/v1/dashboard
  - Real-time error statistics
  - Error trends
  - Affected users count

GET /api/v1/errors/{errorId}
  - Detailed error information
  - Stack trace
  - Related errors
  - Device information
```

### 1.3 Notification System

**Email Notifications:**
```
Template: [CRITICAL] Firebase Auth Error - 50 users affected
  - Error type
  - Affected users
  - Timestamp
  - Stack trace summary
  - Reproduction steps
  - Suggested fixes

Recipients:
  - Lead developer
  - Backend team
  - On-call engineer
```

**Alert Rules:**
```
Critical (Immediate Email):
  - Authentication failures > 10/minute
  - Database connection errors
  - API rate limit exceeded
  - Security threats detected
  - Crash rate > 5%

High (Email + Slack):
  - Payment processing errors
  - User data loss
  - Permission denials > threshold
  - Suspicious activity

Medium (Dashboard Only):
  - 404 errors
  - Timeout errors
  - Image loading failures
  - Cache errors
```

### 1.4 Monitoring Dashboard

**URL:** `https://monitoring.getestimates.com`

**Features:**
- Real-time error feed
- Error distribution by type/severity
- Affected users count
- Error trends (hourly/daily/weekly)
- Error timeline with filters
- Device/OS breakdown
- App version breakdown
- Error replay/reproduction info
- Related errors grouping
- Developer assignment & notes

---

## 🔐 PHASE 2: APP CLONING & TAMPERING DETECTION

### 2.1 App Integrity Verification

**On App Launch:**

```dart
class AppIntegrityService {
  Future<bool> verifyAppIntegrity() async {
    // 1. Verify APK/IPA signature
    final signatureValid = await _verifySignature();
    
    // 2. Verify app bundle ID
    final bundleIdValid = await _verifyBundleId();
    
    // 3. Check for jailbreak/root
    final isJailbroken = await _checkJailbreak();
    
    // 4. Verify app hash
    final appHashValid = await _verifyAppHash();
    
    // 5. Check for debugger attachment
    final debuggerAttached = await _checkDebugger();
    
    if (!signatureValid || !bundleIdValid || isJailbroken || 
        !appHashValid || debuggerAttached) {
      logSecurityEvent(SecurityEventType.tampering, {
        'signatureValid': signatureValid,
        'bundleIdValid': bundleIdValid,
        'jailbroken': isJailbroken,
        'hashValid': appHashValid,
        'debuggerAttached': debuggerAttached,
      });
      
      // Block app or show warning
      await _blockOrWarnUser();
      return false;
    }
    
    return true;
  }

  Future<bool> _verifySignature() async {
    // Verify app is signed with official certificate
    final signature = await getAppSignature();
    final expectedHash = 'official-cert-hash';
    return signature == expectedHash;
  }

  Future<bool> _verifyBundleId() async {
    // Ensure app bundle ID matches official
    final bundleId = await getPackageName();
    return bundleId == 'app.getestimates.hw' || 
           bundleId == 'app.getestimates.fab';
  }

  Future<bool> _checkJailbreak() async {
    // iOS: Check for Cydia, jailbreak files
    // Android: Check for Magisk, root apps
    
    // iOS specific checks
    if (Platform.isIOS) {
      final paths = [
        '/Applications/Cydia.app',
        '/Library/MobileSubstrate',
        '/etc/apt',
        '/usr/sbin/sshd',
      ];
      for (final path in paths) {
        if (await File(path).exists()) return true;
      }
    }
    
    // Android specific checks
    if (Platform.isAndroid) {
      final rootChecks = [
        'com.noshufou.android.su',
        'com.noshufou.android.su.elite',
        'eu.chainfire.supersu',
        'com.koushikdutta.superuser',
      ];
      // Check for root apps...
    }
    
    return false;
  }

  Future<bool> _verifyAppHash() async {
    // Calculate SHA256 of app binary
    // Compare with expected hash from server
    final appHash = await calculateAppHash();
    final expectedHash = await getExpectedHashFromServer();
    return appHash == expectedHash;
  }

  Future<bool> _checkDebugger() async {
    // iOS: Check for lldb/debugserver
    // Android: Check for debuggable flag
    
    if (Platform.isAndroid) {
      // Check if app is debuggable
      final isDebuggable = await isAppDebuggable();
      return isDebuggable;
    }
    
    return false;
  }

  Future<void> _blockOrWarnUser() async {
    // Option 1: Block app with warning
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('Security Alert'),
        content: Text(
          'This app appears to be modified or running on a jailbroken device. '
          'For security reasons, the app cannot continue.'
        ),
        actions: [
          TextButton(
            onPressed: () => SystemNavigator.pop(),
            child: Text('Exit App'),
          ),
        ],
      ),
    );
  }
}
```

### 2.2 Runtime Integrity Monitoring

**Continuous Checks:**
- Monitor for code injection
- Check method hooking (Frida detection)
- Detect reverse engineering tools
- Monitor for unauthorized API calls

```dart
class RuntimeProtection {
  static void startMonitoring() {
    // Check every 30 seconds
    Timer.periodic(Duration(seconds: 30), (_) async {
      final isTampered = await _checkForTampering();
      if (isTampered) {
        await _handleTampering();
      }
    });
  }

  static Future<bool> _checkForTampering() async {
    // 1. Verify method integrity
    // 2. Check memory for injected code
    // 3. Verify Flutter engine integrity
    // 4. Check for code hooks
    
    return false; // Placeholder
  }

  static Future<void> _handleTampering() async {
    // Log security event
    logSecurityEvent(SecurityEventType.tampering);
    
    // Wipe sensitive data
    await clearSensitiveData();
    
    // Force logout
    await logoutUser();
    
    // Show alert
    showAlert('Security violation detected. App will close.');
    
    // Exit app
    await Future.delayed(Duration(seconds: 2));
    exit(0);
  }
}
```

---

## 🔒 PHASE 3: DATA THEFT & CONTENT PROTECTION

### 3.1 API Request Signing

**Every API request must be signed:**

```dart
class RequestSigningService {
  static String signRequest({
    required String endpoint,
    required String method,
    required String body,
    required String timestamp,
    required String deviceId,
  }) {
    // Create signature using HMAC-SHA256
    final secretKey = getSecretKey(); // Retrieved from secure storage
    final message = '$endpoint|$method|$body|$timestamp|$deviceId';
    final signature = Hmac(sha256, utf8.encode(secretKey))
        .convert(utf8.encode(message))
        .toString();
    
    return signature;
  }

  static Future<http.Response> makeSignedRequest(
    String endpoint,
    String method, {
    required String body,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final deviceId = await getDeviceId();
    
    final signature = signRequest(
      endpoint: endpoint,
      method: method,
      body: body,
      timestamp: timestamp,
      deviceId: deviceId,
    );

    final headers = {
      'Authorization': 'Bearer ${await getAuthToken()}',
      'X-Signature': signature,
      'X-Timestamp': timestamp,
      'X-Device-ID': deviceId,
      'X-App-Version': await getAppVersion(),
      'X-OS-Version': await getOsVersion(),
      'Content-Type': 'application/json',
    };

    // Make request with signed headers
    return http.post(
      Uri.parse(endpoint),
      headers: headers,
      body: body,
    );
  }
}
```

**Server Validation:**
```typescript
// backend/middleware/validateSignature.ts
export function validateSignature(req: Request, res: Response, next: NextFunction) {
  const signature = req.headers['x-signature'];
  const timestamp = req.headers['x-timestamp'];
  const deviceId = req.headers['x-device-id'];
  
  // Verify timestamp (must be within 5 minutes)
  const requestTime = parseInt(timestamp as string);
  const now = Date.now();
  if (Math.abs(now - requestTime) > 5 * 60 * 1000) {
    return res.status(401).json({ error: 'Request expired' });
  }
  
  // Verify signature
  const secretKey = getSecretKey(deviceId);
  const message = `${req.path}|${req.method}|${JSON.stringify(req.body)}|${timestamp}|${deviceId}`;
  const expectedSignature = crypto
    .createHmac('sha256', secretKey)
    .update(message)
    .digest('hex');
  
  if (signature !== expectedSignature) {
    logSecurityEvent('Invalid signature', { deviceId, endpoint: req.path });
    return res.status(401).json({ error: 'Invalid signature' });
  }
  
  next();
}
```

### 3.2 Certificate Pinning

```dart
class CertificatePinning {
  static SecurityContext createSecurityContext() {
    final context = SecurityContext.defaultContext;
    
    // Pin public key hash for api.getestimates.com
    final publicKeyHash = 'sha256/public-key-hash-here';
    
    // Implement certificate pinning
    // ... (platform-specific implementation)
    
    return context;
  }

  static http.Client createPinnedClient() {
    final httpClient = HttpClient();
    httpClient.badCertificateCallback = (cert, host, port) {
      // Verify certificate hash
      return verifyCertificateHash(cert, host);
    };
    
    return http.IOClient(httpClient);
  }
}
```

### 3.3 Data Encryption

**Sensitive Data at Rest:**
```dart
class EncryptedStorage {
  static const _encryptionKey = 'encryption-key';
  
  static Future<void> saveSensitiveData(
    String key,
    String value,
  ) async {
    final encrypted = encryptAES256(value, _encryptionKey);
    await secureStorage.write(key: key, value: encrypted);
  }

  static Future<String?> getSensitiveData(String key) async {
    final encrypted = await secureStorage.read(key: key);
    if (encrypted == null) return null;
    return decryptAES256(encrypted, _encryptionKey);
  }
}
```

### 3.4 Anti-Screenshot & Screen Recording

**Prevent Screenshots:**
```dart
class ScreenProtection {
  static void enableScreenProtection() {
    if (Platform.isAndroid) {
      // Prevent screenshots on Android
      MethodChannel('com.example.app/screen')
          .invokeMethod('preventScreenshot');
    } else if (Platform.isIOS) {
      // Prevent screenshots on iOS
      MethodChannel('com.example.app/screen')
          .invokeMethod('preventScreenshot');
    }
  }

  static void disableScreenProtection() {
    if (Platform.isAndroid) {
      MethodChannel('com.example.app/screen')
          .invokeMethod('allowScreenshot');
    }
  }

  // Blur sensitive screens
  static Widget buildProtectedScreen(Widget child) {
    return Stack(
      children: [
        child,
        // Additional security overlay if needed
      ],
    );
  }
}
```

---

## 🛡️ PHASE 4: CYBER SECURITY HARDENING

### 4.1 API Rate Limiting

**Backend Configuration:**
```typescript
import rateLimit from 'express-rate-limit';

// Strict rate limiting for critical endpoints
const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 5, // Limit each IP to 5 requests per windowMs
  message: 'Too many login attempts, please try again later',
});

const apiLimiter = rateLimit({
  windowMs: 60 * 1000, // 1 minute
  max: 100, // 100 requests per minute per IP
  keyGenerator: (req) => req.headers['x-device-id'] || req.ip,
});

// Apply limiters
app.post('/auth/login', authLimiter, loginHandler);
app.use('/api/', apiLimiter);
```

### 4.2 DDoS Protection

**CloudFlare Integration:**
- Enable DDoS protection via CloudFlare
- Rate limiting at edge
- IP reputation blocking
- Geographic restrictions

### 4.3 Request Validation

```typescript
// Validate all incoming requests
export function validateRequest(req: Request, res: Response, next: NextFunction) {
  // 1. Validate content-type
  if (req.method !== 'GET' && req.headers['content-type'] !== 'application/json') {
    return res.status(400).json({ error: 'Invalid content-type' });
  }

  // 2. Validate request size (max 1MB)
  if (req.headers['content-length'] && 
      parseInt(req.headers['content-length']) > 1024 * 1024) {
    return res.status(413).json({ error: 'Request too large' });
  }

  // 3. Validate headers
  const requiredHeaders = ['x-device-id', 'x-app-version', 'x-signature'];
  for (const header of requiredHeaders) {
    if (!req.headers[header]) {
      return res.status(400).json({ error: `Missing header: ${header}` });
    }
  }

  next();
}
```

### 4.4 Anomaly Detection

```typescript
class AnomalyDetectionService {
  async detectAnomalies(userId: string, action: string, context: any) {
    // 1. Check user's typical behavior
    const userProfile = await getUserBehaviorProfile(userId);
    
    // 2. Compare with current action
    const isAnomaly = await compareWithProfile(userProfile, {
      action,
      timestamp: Date.now(),
      device: context.deviceId,
      location: context.location,
      ...context,
    });

    if (isAnomaly) {
      // Log security event
      await logSecurityEvent('Anomalous behavior', {
        userId,
        action,
        context,
      });

      // Trigger additional verification
      if (action === 'data-export' || action === 'bulk-download') {
        await requireAdditionalVerification(userId);
      }
    }

    return isAnomaly;
  }
}
```

---

## 📋 IMPLEMENTATION PLAN

### Phase 1: Error Logging & Monitoring (2-3 weeks)
- [x] Design error collection SDK
- [ ] Build error processing backend
- [ ] Create notification system
- [ ] Build monitoring dashboard
- [ ] Test with both apps

### Phase 2: App Integrity Verification (2 weeks)
- [ ] Implement signature verification
- [ ] Add jailbreak/root detection
- [ ] Build app hash verification
- [ ] Integrate into app startup
- [ ] Test on various devices

### Phase 3: Data Protection (2-3 weeks)
- [ ] Implement request signing
- [ ] Add certificate pinning
- [ ] Build encrypted storage
- [ ] Add anti-screenshot protection
- [ ] Test security measures

### Phase 4: Cyber Security (1-2 weeks)
- [ ] Set up rate limiting
- [ ] Configure DDoS protection
- [ ] Build request validation
- [ ] Implement anomaly detection
- [ ] Deploy and monitor

**Total Timeline:** 7-9 weeks

---

## 💰 TECHNOLOGY STACK

### Backend
- **Framework:** Node.js + Express (or Firebase Cloud Functions)
- **Database:** PostgreSQL (errors) + Elasticsearch (indexing)
- **Cache:** Redis (for rate limiting, session management)
- **Queue:** Bull (for background jobs)
- **Monitoring:** ELK Stack (Elasticsearch, Logstash, Kibana)

### Frontend Dashboard
- **Framework:** React or Next.js
- **Charts:** Chart.js or D3.js
- **Real-time:** WebSocket or Socket.io

### Mobile SDKs
- **Error Collection:** Custom Dart package
- **Integration:** Firebase, Sentry (optional)

### Infrastructure
- **Server:** AWS EC2 or GCP Compute Engine
- **CDN:** CloudFlare
- **Security:** SSL/TLS, API Gateway
- **Monitoring:** DataDog or New Relic

---

## 📊 MONITORING METRICS

**Track:**
- Error rate per app version
- Crash rate by device/OS
- User sessions affected
- Mean time to resolution (MTTR)
- False positive rate
- Security threat count
- Device integrity score

---

## 🔐 SECURITY MEASURES SUMMARY

| Threat | Prevention | Detection |
|--------|-----------|-----------|
| App Cloning | Signature verification | Hash mismatch alert |
| Jailbreak/Root | Device check | Security event log |
| Data Theft | Request signing | Invalid signature |
| Man-in-the-Middle | Certificate pinning | SSL error |
| API Abuse | Rate limiting | Anomaly detection |
| Reverse Engineering | Code obfuscation | Debugger detection |
| Data Tampering | Encryption | Integrity check |
| Unauthorized Access | Device ID verification | Access anomalies |

---

## 📈 EXPECTED BENEFITS

1. **Developer Experience**
   - Real-time error notifications
   - Faster bug resolution
   - Better visibility into app health

2. **Security**
   - Prevent unauthorized access
   - Detect and stop cloning
   - Protect user data
   - Monitor suspicious activity

3. **Business Impact**
   - Reduced churn from app crashes
   - Improved user trust
   - Legal compliance (GDPR, CCPA)
   - Competitive advantage

---

## 🚀 DEPLOYMENT

1. **Week 1-2:** Deploy error logging backend
2. **Week 3:** Integrate error SDK into both apps
3. **Week 4:** Launch monitoring dashboard
4. **Week 5-6:** Add app integrity checks
5. **Week 7-8:** Implement data protection
6. **Week 9:** Deploy cyber security measures

---

**Next Step:** Should I create detailed technical specs for the backend API and error SDK?

