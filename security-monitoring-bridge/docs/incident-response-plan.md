# Incident Response Plan — Get Estimates

**Version:** 1.0 | **Owner:** Engineering Lead | **Review cycle:** Quarterly

---

## 1. Severity Levels

| Level | Criteria | Response Time | Escalation |
|-------|----------|--------------|------------|
| **P1 — Critical** | Data breach, backend down, auth bypassed | 15 min | All engineers + management |
| **P2 — High** | Error spike >10x baseline, payment flow broken | 1 hour | On-call engineer |
| **P3 — Medium** | Specific feature broken, elevated error rate | 4 hours | Team lead |
| **P4 — Low** | Minor bugs, cosmetic issues | Next business day | Dev team |

---

## 2. Incident Detection Sources

- **Monitoring Dashboard:** https://metrics.getestimates.pk
- **Backend Health:** https://monitoring-backend-75jmi7fe7q-uc.a.run.app/health
- **Firebase Console:** Firestore error collection
- **Google Cloud Logging:** Cloud Run request, error, and audit logs
- **User Reports:** Google Play Console / App Store Connect reviews

---

## 3. Response Playbooks

### 3.1 Data Breach / Unauthorized Access

```
1. CONTAIN
   - Revoke exposed credentials in their authoritative secret stores.
   - Coordinate SDK key rotation with every client release channel before
     invalidating the previous key.
   - Disable affected Cloud Run revision:
     gcloud run services update-traffic monitoring-backend --to-revisions=PREV=100
   - Revoke compromised Firebase service account key

2. ASSESS
   - Check audit_logs Firestore collection for unauthorized actions
   - Review Cloud Run request and audit logs for attack source IPs
   - Determine what data was accessed (Firestore error collection)

3. NOTIFY
   - Notify affected users and regulators within the deadlines confirmed by
     legal counsel for the affected jurisdictions.
   - Update privacy@getestimates.pk

4. RECOVER
   - Deploy clean revision with rotated credentials
   - Restore only from a verified Firestore backup using a dedicated recovery
     identity and a documented change approval.
   - Re-enable traffic to new revision

5. POST-MORTEM
   - Document timeline, root cause, affected data
   - Add an edge or Cloud Armor control only after verifying the backend route
     is actually behind that control.
   - Add test case to security audit checklist
```

### 3.2 Backend Down (Cloud Run)

```
1. CHECK
   curl https://monitoring-backend-75jmi7fe7q-uc.a.run.app/health

2. DIAGNOSE
   gcloud run revisions list --service=monitoring-backend --region=us-central1
   gcloud logging read "resource.type=cloud_run_revision" --limit=50

3. ROLLBACK (if new deploy caused it)
   gcloud run services update-traffic monitoring-backend \
     --to-revisions=PREV=100 --region=us-central1

4. SCALE
   gcloud run services update monitoring-backend \
     --max-instances=20 --region=us-central1

5. COMMUNICATE
   - Update status in team Slack/WhatsApp
   - If >30min: notify management
```

### 3.3 DDoS / Traffic Spike

```
1. CHECK Cloud Run request metrics and logs for the attack pattern
2. Reduce Cloud Run maximum instances if spend containment is required
3. Add a verified Cloud Armor or gateway control before relying on IP blocks
4. Verify Cloud Run auto-scaling is handling load:
   gcloud run services describe monitoring-backend --region=us-central1
5. If Firestore bill spiking: enable budget alert + spending cap
```

### 3.4 Mobile App Security Event (Jailbreak/Tamper Detected)

```
The SDK automatically logs SecurityEventType.jailbroken to the backend.

1. Monitor security_events Redis queue / Firestore for patterns
2. If widespread: investigate if app binary was modified
   - Check app signatures against original build
3. If targeted: review specific device IDs showing anomalous patterns
4. Consider adding server-side jailbreak enforcement
   (reject reports from known compromised devices after analysis)
```

---

## 4. Contact List

| Role | Contact | Availability |
|------|---------|-------------|
| Engineering Lead | safi.operationskhirki@gmail.com | Business hours |
| On-Call (rotate weekly) | TBD | 24/7 during incidents |
| Firebase Support | console.firebase.google.com/support | Paid support |

---

## 5. Post-Incident Checklist

- [ ] Timeline documented (detection → containment → recovery)
- [ ] Root cause identified
- [ ] Short-term fix deployed
- [ ] Long-term fix planned and ticketed
- [ ] Affected users notified (if applicable)
- [ ] Monitoring/alerts improved to detect faster next time
- [ ] Security runbook updated
- [ ] Quarterly review date scheduled

---

## 6. Regular Security Tasks

| Frequency | Task |
|-----------|------|
| Weekly | Review monitoring dashboard for anomalies |
| Monthly | Review monitoring credentials and access logs |
| Quarterly | Coordinate SDK key rotation and review ingress protections |
| Bi-annually | Full security audit / penetration test |
| Annually | GDPR/PDPA compliance review |
