# Security Audit Fixes - Quick Reference Checklist

**Audit Date:** June 20, 2026  
**Total Issues:** 20 (3 Critical, 6 High, 8 Medium, 3 Low)  
**Estimated Timeline:** 4-5 weeks

---

## 🔴 CRITICAL - FIX IMMEDIATELY (48 Hours)

**Target Completion:** June 22, 2026

| # | Issue | File(s) | Action | Owner | Status |
|---|-------|---------|--------|-------|--------|
| 1 | **Revoke Groq API Key** | `home_owner_ai_chat_config.dart` | Revoke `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` in Groq console | **[Name]** | ⬜ TODO |
| 2 | **Delete Payment Card Data** | `saved_payment_card_store.dart` | Run: `db.collection('users').doc(uid).update({savedPaymentCard: FieldValue.delete()})` | **[Name]** | ⬜ TODO |
| 3 | **Disable Card Storage UI** | All UI files | Hide/disable card storage feature in settings | **[Name]** | ⬜ TODO |
| 4 | **Add Firestore Rule Block** | `firestore.rules` | Add explicit deny for `savedPaymentCard` field | **[Name]** | ⬜ TODO |
| 5 | **Notify Users** | `PRIVACY_POLICY.md` | Email users about data removal | **[Name]** | ⬜ TODO |
| 6 | **Firestore Backup Audit** | Firestore console | Verify backup excludes card data | **[Name]** | ⬜ TODO |

**Completion Checklist:**
- [ ] Groq API key revoked and confirmed disabled
- [ ] All `savedPaymentCard` documents deleted (query result: 0 documents)
- [ ] Card storage completely removed from UI
- [ ] Firestore rules deployed with explicit block
- [ ] User notification sent
- [ ] Backup verified clean

---

## 🟠 HIGH - FIX THIS SPRINT (1-2 Weeks)

**Target Completion:** July 4, 2026

| # | Issue | File(s) | Action | Owner | Status |
|---|-------|---------|--------|-------|--------|
| 7 | **Implement API Backend Proxy** | Cloud Functions | Create `chatProxy` function to call Groq API server-side | **[Name]** | ⬜ TODO |
| 8 | **PCI-Compliant Tokenization** | `saved_payment_card_store.dart` | Integrate Stripe/Braintree payment tokenization | **[Name]** | ⬜ TODO |
| 9 | **Redact Phone Numbers** | `phone_auth_error_messages.dart` | Replace full phone numbers with `+92**********789` in logs | **[Name]** | ⬜ TODO |
| 10 | **Redact PII from Exceptions** | `phone_auth_error_messages.dart` | Strip email/phone/card from exception logs | **[Name]** | ⬜ TODO |
| 11 | **Intent Validation (Android)** | `AndroidManifest.xml` + MainActivity | Validate `signinwithapple://` intent origin | **[Name]** | ⬜ TODO |
| 12 | **Network Security Config (Android)** | Create `network_security_config.xml` | Enforce HTTPS for all production domains | **[Name]** | ⬜ TODO |
| 13 | **HTTP Request Timeouts** | `*_api_client.dart` files | Add `.timeout(Duration(seconds: 30))` to all HTTP calls | **[Name]** | ⬜ TODO |
| 14 | **Response Validation** | `window_mesh_api_client.dart` | Create typed response classes with validation | **[Name]** | ⬜ TODO |
| 15 | **Verify Firebase API Key Restrictions** | Google Cloud Console | Confirm API keys restricted to iOS/Android platform | **[Name]** | ⬜ TODO |
| 16 | **Set Up API Monitoring** | Google Cloud Console | Create alerts for API quota threshold (80%) | **[Name]** | ⬜ TODO |

**Completion Checklist:**
- [ ] Cloud Function deployed and tested with Groq API
- [ ] Payment tokenization implemented and tested
- [ ] Phone numbers redacted in all logs (unit test: `log !contains phoneNumber`)
- [ ] PII redacted from all exception logs
- [ ] Android intent validation implemented
- [ ] Network security config created and referenced in manifest
- [ ] All HTTP clients have timeouts (grep: `timeout` in all `*_client.dart`)
- [ ] API response models created with validation
- [ ] Firebase API keys verified as restricted
- [ ] Monitoring alerts configured in Google Cloud

**Release Criteria:**
- [ ] Internal testing in beta on all platforms
- [ ] Security testing: API key revocation confirmed
- [ ] No PII in crash logs (verify Crashlytics)
- [ ] Payment flow works with tokenization
- [ ] All high-severity items merged and tested

---

## 🟡 MEDIUM - FIX NEXT SPRINT (2-3 Weeks)

**Target Completion:** July 25, 2026

| # | Issue | File(s) | Action | Owner | Status |
|---|-------|---------|--------|-------|--------|
| 17 | **Replace Catch-All Handlers** | All `.dart` files | Replace `catch (_)` with `catch (e, st)` and log to Crashlytics | **[Name]** | ⬜ TODO |
| 18 | **Audit SharedPreferences** | `local_storage_service.dart` | Verify no sensitive auth data stored | **[Name]** | ⬜ TODO |
| 19 | **Add Null Safety Checks** | `auth/`, `chat/` files | Add `if (x == null) throw StateError(...)` before assertions | **[Name]** | ⬜ TODO |
| 20 | **Image Cache Size Limits** | `firestore_image_precache.dart` | Implement 50MB cache cap and per-image size checks | **[Name]** | ⬜ TODO |
| 21 | **Migrate Admin Role to Custom Claims** | `firestore.rules` + Cloud Functions | Replace hardcoded admin UID with custom claims `role: 'admin'` | **[Name]** | ⬜ TODO |
| 22 | **Update Privacy Policy** | `PRIVACY_POLICY.md` | Add data retention periods, processor list, compliance info | **[Name]** | ⬜ TODO |
| 23 | **Deploy Updated Firestore Rules** | `firestore.rules` | Deploy with explicit field-level blocks and audit logging | **[Name]** | ⬜ TODO |
| 24 | **Add Telemetry/Monitoring** | Firebase console | Create dashboard for: errors by type, PII detection, API latency | **[Name]** | ⬜ TODO |

**Completion Checklist:**
- [ ] All `catch` blocks properly log exceptions
- [ ] SharedPreferences audit complete, no sensitive data found
- [ ] All null checks in place with error recovery
- [ ] Image cache enforces 50MB limit (unit test)
- [ ] Admin role migration complete and tested
- [ ] Privacy policy updated and reviewed by legal
- [ ] New Firestore rules deployed and validated
- [ ] Monitoring dashboard live and configured with alerts

---

## 🟣 LOW - NICE-TO-HAVE (1-2 Months)

**Target Completion:** August 30, 2026

| # | Issue | File(s) | Action | Owner | Status |
|---|-------|---------|--------|-------|--------|
| 25 | **Enable Lint Rules** | `analysis_options.yaml` | Add `avoid_print: true` to catch debug statements | **[Name]** | ⬜ TODO |
| 26 | **Structured Logging** | All files | Use Firebase Crashlytics for security events instead of print | **[Name]** | ⬜ TODO |
| 27 | **GDPR Flow Testing** | Cloud Functions | Test 7-day soft delete + hard delete flow end-to-end | **[Name]** | ⬜ TODO |
| 28 | **iOS Runtime Permissions** | iOS config | Verify permission_handler is called before camera use | **[Name]** | ⬜ TODO |
| 29 | **Certificate Pinning (Optional)** | HTTP clients | Consider for future: pin Firebase & Groq API certificates | **[Name]** | ⬜ TODO |

---

## TESTING CHECKLIST

### Unit Tests (Week 2)
- [ ] `test('Phone numbers redacted in logs', () { ... })`
- [ ] `test('API responses validated for required fields', () { ... })`
- [ ] `test('No hardcoded API keys in config', () { ... })`
- [ ] `test('Cache respects 50MB size limit', () { ... })`
- [ ] `test('HTTP calls timeout after 30 seconds', () { ... })`

### Integration Tests (Week 3)
- [ ] Test Groq API flow via Cloud Function
- [ ] Test payment tokenization end-to-end
- [ ] Test Android intent validation
- [ ] Test Firestore rule denial of card writes
- [ ] Test network security on physical device

### Security Tests (Week 4)
- [ ] Verify revoked API key fails
- [ ] Attempt to hijack Android intent (manual test)
- [ ] Verify HTTP-only traffic blocked on release build
- [ ] Check crash logs for PII (Firebase Crashlytics)
- [ ] Verify card data deleted from Firestore

### Compliance Tests (Week 5)
- [ ] Privacy policy matches actual practices
- [ ] GDPR data export includes all user data
- [ ] GDPR data deletion removes all data in <30 days
- [ ] Firebase API key has API restrictions enabled

---

## TRACKING METRICS

### Security Metrics
```
Critical Issues Remaining:    3 → 0 (Target: June 22)
High Issues Remaining:        6 → 0 (Target: July 4)
Medium Issues Remaining:      8 → 0 (Target: July 25)
Low Issues Remaining:         3 → 0 (Target: Aug 30)

Hardcoded Secrets:            1 → 0
PII in Logs:                  FOUND → NONE
Unvalidated API Responses:    ~5 → 0
```

### Velocity
- Week 1 (Critical): **6 issues**
- Week 2 (High): **10 issues**
- Week 3-4 (Medium): **8 issues**
- Week 5+ (Low): **3 issues**

---

## SIGN-OFF BY PHASE

### Phase 1: Critical (June 22)
- [ ] Security Lead Sign-Off: _________________ Date: _______
- [ ] Tech Lead Sign-Off: _________________ Date: _______
- [ ] Product Sign-Off: _________________ Date: _______

### Phase 2: High (July 4)
- [ ] Security Lead Sign-Off: _________________ Date: _______
- [ ] QA Sign-Off: _________________ Date: _______
- [ ] Release Manager Sign-Off: _________________ Date: _______

### Phase 3: Medium (July 25)
- [ ] Tech Lead Sign-Off: _________________ Date: _______
- [ ] QA Sign-Off: _________________ Date: _______

### Phase 4: Low (Aug 30)
- [ ] Tech Lead Sign-Off: _________________ Date: _______

---

## NOTES & BLOCKERS

**Blockers:**
- [ ] Need Stripe/Braintree API keys for tokenization
- [ ] Cloud Functions quota increase (if needed)
- [ ] Legal review of privacy policy updates

**Dependencies:**
- [ ] Backend team for Cloud Functions API proxy
- [ ] Finance team for payment processor selection
- [ ] Legal team for compliance documentation

**Risks:**
- [ ] If Groq API key is widely shared, more aggressive response needed
- [ ] Payment tokenization change requires user communication
- [ ] Rules migration must be thoroughly tested (risk: lock users out)

---

## CONTACT & ESCALATION

**Lead:** [Your Name]  
**Email:** [Your Email]  
**Slack:** @security-team  

**Escalation Path:**
1. Blocker/Risk → Lead
2. Major Issue → Tech Lead + Security Lead
3. Critical Problem → CTO + Security Lead

---

**Last Updated:** June 20, 2026  
**Next Review:** September 20, 2026
