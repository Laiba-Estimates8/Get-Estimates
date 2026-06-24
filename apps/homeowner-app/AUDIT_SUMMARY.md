# Security Audit Summary - iOS vs Android

**Date:** June 20, 2026  
**App:** Get Estimates Homeowner App  
**Platforms:** Flutter (iOS + Android)

---

## Key Findings Overview

### Issues by Severity & Platform

```
CRITICAL    ███ 3 issues (ALL affect both platforms)
HIGH        ██████ 6 issues (2 Android-specific, 4 shared)
MEDIUM      ████████ 8 issues (mostly shared code)
LOW         ███ 3 issues (best practices)

TOTAL: 20 issues | Timeline: 4-5 weeks | Team: 2-3 developers
```

---

## Platform Comparison

| Category | iOS | Android | Shared Code |
|----------|-----|---------|-------------|
| **API Key Exposure** | ✅ In GoogleService-Info.plist | ⚠️ In google-services.json | 🔴 Groq key hardcoded |
| **Payment Cards** | 🔴 CRITICAL in Firestore | 🔴 CRITICAL in Firestore | 🔴 Shared implementation |
| **PII Logging** | ⚠️ Phone numbers logged | ⚠️ Phone numbers logged | 🔴 Shared logger |
| **Intent Security** | ✅ N/A (iOS uses URL schemes) | 🟠 HIGH: Intent hijacking risk | 🟢 Android-only issue |
| **Network Config** | ✅ Default HTTPS-only | 🟠 Missing config.xml | 🟢 Different implementations |
| **Permissions** | ✅ Proper runtime handling | ✅ Proper runtime handling | ✅ Both secure |
| **Build Security** | ✅ Good signing config | ✅ Good signing config | ✅ Both secure |
| **Debug/Release** | ✅ Properly isolated | ✅ Properly isolated | ✅ Both secure |
| **Firebase** | ✅ App Check enabled | ✅ App Check enabled | ✅ Both secure |
| **Storage** | ⚠️ No encryption (non-sensitive) | ⚠️ No encryption (non-sensitive) | ✅ Acceptable |

**Legend:** 🔴 CRITICAL | 🟠 HIGH | 🟡 MEDIUM | 🟣 LOW | ✅ SECURE | ⚠️ NEEDS ATTENTION | 🟢 PLATFORM-SPECIFIC

---

## Detailed Issue Mapping

### 🔴 CRITICAL ISSUES (Do in 48 Hours)

#### Issue #1: Hardcoded Groq API Key
```
Scope:      SHARED - Dart code used by both iOS & Android
File:       lib/core/services/home_owner_ai_chat_config.dart
Severity:   CRITICAL
Fix:        Move to Cloud Functions backend proxy
Timeline:   48 hours (revoke immediately, implement backend)
```

**iOS Impact:** ⚠️ Key visible in decompiled IPA, reachable via reverse engineering  
**Android Impact:** ⚠️ Key visible in decompiled APK, reachable via decompilation tools  
**Mitigation:** Both platforms: revoke key, move to backend, force app update

---

#### Issue #2: Payment Card Data in Firestore
```
Scope:      SHARED - Dart code + Firestore
File:       lib/core/home_owner/saved_payment_card_store.dart
Severity:   CRITICAL (PCI-DSS Violation)
Fix:        Delete all data, implement tokenization
Timeline:   24-48 hours
```

**iOS Impact:** 🔴 Users' payment cards at risk from Firestore breach  
**Android Impact:** 🔴 Users' payment cards at risk from Firestore breach  
**Mitigation:** Both platforms: delete data immediately, prevent future storage

---

#### Issue #3: Google OAuth Credentials
```
Scope:      PLATFORM-SPECIFIC + SHARED
Files:      iOS: ios/Runner/GoogleService-Info.plist
            Android: android/app/google-services.json
            Shared: lib/firebase_options.dart
Severity:   CRITICAL (mitigated by platform restrictions)
Fix:        Verify API key restrictions, monitor usage
Timeline:   1 week
```

**iOS Impact:** ⚠️ Client ID visible in plist (restricted to bundle ID `app.getestimates.hw`)  
**Android Impact:** ⚠️ Client ID + key visible in JSON (restricted to package + certificate hash)  
**Mitigation:** Both: verify restrictions in Google Cloud Console, add monitoring

---

### 🟠 HIGH SEVERITY ISSUES (This Sprint)

#### Issue #4: Phone Numbers in Logs (PII Exposure)
```
Scope:      SHARED - Dart code, Flutter framework
File:       lib/core/auth/phone_auth_error_messages.dart
Severity:   HIGH
Fix:        Redact phone numbers, use structured logging
Timeline:   1-2 weeks
```

**iOS Impact:**
- Device logs via Xcode console
- Crash logs via Firebase Crashlytics
- User activity tracking via analytics

**Android Impact:**
- Logcat output (visible to any app on Android <4.1)
- Crash logs via Firebase Crashlytics
- User activity tracking via analytics

**Both:** GDPR/privacy violation, especially for Pakistan

---

#### Issue #5: Intent Hijacking (Android Only)
```
Scope:      ANDROID ONLY
File:       android/app/src/main/AndroidManifest.xml
Activity:   SignInWithAppleCallback
Severity:   HIGH
Fix:        Validate intent origin, consider exported="false"
Timeline:   1-2 weeks
```

**Android Impact:**
- Malicious app can redirect `signinwithapple://callback`
- OAuth token interception possible
- Authentication state manipulation

**iOS Impact:** ✅ Not applicable (uses native URL schemes differently)

---

#### Issue #6: Missing Network Security Config (Android Only)
```
Scope:      ANDROID ONLY
File:       Missing: android/app/src/main/res/xml/network_security_config.xml
Severity:   HIGH
Fix:        Create config enforcing HTTPS for all domains
Timeline:   1-2 weeks
```

**Android Impact:**
- Cleartext HTTP could be allowed in some scenarios
- Man-in-the-middle vulnerability on older Android versions
- No explicit HTTPS enforcement

**iOS Impact:** ✅ iOS defaults to HTTPS-only (TLS requirement)

---

#### Issues #7-10: Other High-Severity Issues

| # | Issue | iOS | Android | Shared | Fix Timeline |
|---|-------|-----|---------|--------|--------------|
| 7 | Backend API Proxy | ✅ Needed | ✅ Needed | 🔴 Shared | 1-2 weeks |
| 8 | Payment Tokenization | ✅ Needed | ✅ Needed | 🔴 Shared | 1-2 weeks |
| 9 | HTTP Timeouts | ✅ Needed | ✅ Needed | 🔴 Shared | 1-2 weeks |
| 10 | Response Validation | ✅ Needed | ✅ Needed | 🔴 Shared | 1-2 weeks |

---

### 🟡 MEDIUM SEVERITY ISSUES (Next Sprint)

All 8 medium-severity issues are **shared code** except:
- Debug network config (Android-specific enhancement)
- iOS runtime permissions (iOS-specific verification)

---

## Action Items by Team

### 🔴 CRITICAL PATH (Week 1)

**All Hands:**
1. **Monday AM:** API key revocation meeting + confirmation
   - Groq console: revoke key
   - Git: search for any other hardcoded secrets
   - Team: brief on impact (API quota, costs)

2. **Monday-Tuesday:** Firestore card data deletion
   - DBA: backup production Firestore
   - Dev: run deletion script (safe delete with audit log)
   - QA: verify deletion (query for 0 documents)
   - Legal: prepare user notification

3. **Tuesday-Wednesday:** Disable UI, deploy rule changes
   - Frontend: remove card storage from UI
   - Backend: add Firestore rule block
   - QA: test card storage is disabled
   - Release: expedited beta build

4. **Wednesday-Thursday:** Notify users
   - Legal/Product: draft notification email
   - Ops: send notification + link to help docs
   - Support: prepare for user inquiries

5. **Friday:** Verification
   - Security: audit Firestore again (no card data)
   - Backup team: confirm backup excludes cards
   - All: standby for escalation

---

### 🟠 HIGH PRIORITY (Weeks 2-3)

**Backend Team:**
- [ ] Create Cloud Function for Groq API proxy
- [ ] Implement request signing/validation
- [ ] Add rate limiting to prevent abuse

**Mobile Team:**
- [ ] Update phone logging to redact PII
- [ ] Add response validation to API clients
- [ ] Implement HTTP timeouts

**Android Team:**
- [ ] Create network_security_config.xml
- [ ] Add intent validation for SignInWithApple
- [ ] Test cleartext traffic is blocked

**Infrastructure:**
- [ ] Set up Google Cloud API monitoring
- [ ] Configure alerts for quota breaches
- [ ] Verify API key restrictions

---

### 🟡 MEDIUM PRIORITY (Weeks 4-5)

**Dev Team:**
- [ ] Replace catch-all exception handlers
- [ ] Add null safety checks
- [ ] Migrate admin role to custom claims
- [ ] Implement image cache limits

**DevOps/Infra:**
- [ ] Deploy new Firestore rules
- [ ] Set up monitoring dashboard
- [ ] Enable audit logging

**Legal/Product:**
- [ ] Update privacy policy
- [ ] GDPR compliance review
- [ ] Create data processing agreements

---

## Risk Assessment

### Pre-Fix Risks
| Risk | Impact | Likelihood | Severity |
|------|--------|-------------|----------|
| API key abused | Cost overrun, quota exhaustion | MEDIUM | HIGH |
| Card data breached | User fraud, regulatory fine | MEDIUM | CRITICAL |
| Intent hijacking | Token theft, account compromise | LOW | HIGH |
| PII in logs | Privacy violation, legal | MEDIUM | MEDIUM |

### Post-Fix State
| Risk | Impact | Likelihood | Severity |
|------|--------|-------------|----------|
| All above | Mitigated | LOW | LOW |
| New introduction | Dev error | LOW | MEDIUM |

---

## Testing Strategy

### Week 1: Unit Tests
```
✅ No hardcoded secrets found
✅ Card storage completely disabled
✅ Firestore rules block card writes
```

### Week 2: Integration Tests
```
✅ Cloud Function calls Groq API correctly
✅ Payment tokenization returns valid tokens
✅ All HTTP calls timeout properly
✅ API responses are validated
```

### Week 3: Security Tests
```
✅ Revoked API key fails (401 error)
✅ Phone numbers not in crash logs
✅ Android intent validation works
✅ HTTPS enforced (no cleartext)
```

### Week 4: Compliance Tests
```
✅ Privacy policy matches actual practices
✅ GDPR data export works
✅ GDPR data deletion works
✅ Firebase API keys have restrictions
```

---

## Release Strategy

### Phase 1: Beta Release (After Week 1)
- Internal testing only
- Critical fixes only
- Rollback plan in place

### Phase 2: Staged Rollout (After Week 2)
- 10% of users (1 hour)
- 50% of users (4 hours)
- 100% of users (24 hours)
- Monitoring active
- Rollback capability ready

### Phase 3: Standard Release (After Week 3-4)
- All fixes included
- Full deployment
- Post-release monitoring (1 week)

---

## Success Metrics

### Security Metrics
```
Before:  3 CRITICAL | 6 HIGH  | 8 MEDIUM | 3 LOW
After:   0 CRITICAL | 0 HIGH  | 0 MEDIUM | 0 LOW* (*planned)

API Keys in Source:        1 → 0
Card Data in Firestore:   YES → NO
PII in Logs:              YES → NO
Unvalidated Responses:    5+ → 0
```

### Compliance Metrics
```
PCI DSS:      Non-Compliant → Compliant (after tokenization)
GDPR:         Partial → Fully Compliant (after fixes)
OWASP M1:     ❌ → ✅ (after API key fix)
OWASP M2:     ⚠️ → ✅ (after storage & logging fixes)
```

### Quality Metrics
```
Exception Handling:     39 catch (_) → <5 (cleanup only)
Null Safety:           ⚠️ Assertions → ✅ Explicit checks
Code Coverage:         TBD → 80%+ (security-critical paths)
```

---

## Timeline Summary

```
WEEK 1 (Critical)     ████████████░░░░░░░░░░░░░░░░░░░░░░░░ 33%
├─ API Key: Revoke                    [===]
├─ Card Data: Delete                  [===]
├─ UI: Disable Storage                [===]
├─ Rules: Block Field                 [===]
├─ Users: Notify                      [===]
└─ Verify: Audit                      [===]

WEEK 2-3 (High)       ░░░░░░░░░░░░████████████████████░░░░░░ 33%
├─ Backend: API Proxy                 [======]
├─ Tokenization: Implement            [======]
├─ Logging: Redact PII                [======]
├─ Android: Network Config            [======]
├─ Validation: Add to APIs            [======]
└─ Timeouts: HTTP Clients             [======]

WEEK 4-5 (Medium)     ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ 20%
├─ Exception Handlers                 [===]
├─ Null Safety                        [===]
├─ Admin Roles                        [===]
└─ Monitoring                         [===]

WEEK 6 (Low)          ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ 6%
└─ Best Practices                     [=]

TOTAL:                ████████████████████████████████████░░░░ 92%
```

---

## Handoff Document

### For Security Lead
- Audit report: ✅ `SECURITY_AUDIT_COMBINED.md`
- Checklist: ✅ `SECURITY_FIX_CHECKLIST.md`
- Review cadence: Quarterly (next: Sept 20, 2026)

### For Development Team
- Detailed fixes: ✅ `SECURITY_AUDIT_COMBINED.md` (sections 1-20)
- Implementation guide: ✅ Included in detailed findings
- Testing guide: ✅ Included in detailed findings

### For QA Team
- Test plan: ✅ Unit + integration + security tests outlined
- Compliance verification: ✅ Detailed in "Testing Strategy"
- Release criteria: ✅ Defined for each phase

### For Product Team
- Impact analysis: ✅ Card storage disabled, payment flow change
- User communication: ⏳ Prepare notification email
- Timeline: ✅ 4-5 weeks total

### For Legal/Compliance
- Privacy policy updates: ⏳ Needed (see SECURITY_AUDIT_COMBINED.md #15)
- DPA agreements: ⏳ Needed for Stripe/Groq/other processors
- Notification requirements: ✅ Recommended if >50 users affected

---

## Key Metrics at a Glance

| Metric | Before | After | Target |
|--------|--------|-------|--------|
| **Critical Issues** | 3 | 0 | 0 ✅ |
| **High Issues** | 6 | 0 | 0 ✅ |
| **PCI Compliance** | ❌ | ✅ | ✅ |
| **GDPR Compliance** | ⚠️ | ✅ | ✅ |
| **API Keys Exposed** | 1 | 0 | 0 ✅ |
| **Payment Cards at Risk** | YES | NO | NO ✅ |
| **PII in Logs** | YES | NO | NO ✅ |

---

**Report Generated:** June 20, 2026  
**Next Review:** September 20, 2026 (3-month follow-up)  
**Approved By:** [Pending Sign-Off]
