# Production Monitoring Setup

Complete guide to monitor your apps in production after deployment.

---

## 📊 Dashboard Access

Once deployed to Vercel, access your monitoring dashboard:

```
https://monitoring.getestimates.pk
```

Use the Vercel-provided URL only as a fallback while DNS is being repaired.

The dashboard UI now talks to the backend through a same-origin proxy at `/api/monitoring/*`, which keeps the dashboard token server-side.

---

## 🔐 Required Environment Variables

### Backend

```
MONITORING_DASHBOARD_API_KEY=your-dashboard-secret
MONITORING_SDK_API_KEY=your-sdk-secret
GCP_PROJECT_ID=get-estimates-pk
REDIS_URL=your-upstash-redis-url
ALLOWED_ORIGINS=https://monitoring.getestimates.pk
```

### Dashboard

```
MONITORING_BACKEND_URL=https://monitoring-backend-xxxxx.run.app
MONITORING_DASHBOARD_API_KEY=your-dashboard-secret
NEXT_PUBLIC_API_URL=https://monitoring-backend-xxxxx.run.app
DASHBOARD_ADMIN_USERNAME=your-dashboard-admin
DASHBOARD_ADMIN_PASSWORD=your-dashboard-password
DASHBOARD_SESSION_SECRET=long-random-session-secret
```

Production no longer has recovery dashboard credentials or fallback API keys. Missing values must be fixed in Vercel or Cloud Run environment settings before deployment is considered healthy.

### Cloud Run Runtime Identity

Deploy the backend with:

```bash
gcloud run deploy monitoring-backend \
  --service-account=monitoring-backend@get-estimates-pk.iam.gserviceaccount.com
```

That service account should have at least:
- `Cloud Run Admin`
- `Storage Admin`
- `Secret Manager Secret Accessor` if you store secrets there
- Firestore access for the data the backend reads and writes

Also set:

```bash
NODE_ENV=production
```

---

## 🎯 Monitoring Features

### Real-time Error Dashboard

**Stats Cards:**
- Total Errors - Count of all errors
- Critical Errors - High severity issues
- Affected Users - Unique users impacted
- Crash Rate - Percentage of crashes
- High Severity - High priority issues
- Avg Resolution Time - Average fix time

### Error Timeline

- **Hourly Breakdown** - Errors per hour
- **Trend Analysis** - Rising/falling error counts
- **Peak Times** - When most errors occur

### Top Error Types

- **Most Frequent** - Errors by type
- **By Count** - How many of each
- **Last Occurrence** - When it last happened

### Recent Errors Table

- Error Type
- Message
- Severity Badge
- Time Since Occurrence
- Error Count

---

## 🔔 Email Alerts

### Critical Error Alerts

Triggered when:
- Severity = `high` or `critical`
- Batch of errors reported

### Alert Contents

- Error type and message
- App version
- User ID (if available)
- Timestamp
- Error count (for batches)

### Alert Recipients

Configured to send to:
```
safi.operationskhirki@gmail.com
```

**To Change Recipients:**

Edit `apps/backend/src/utils/email.ts`:

```typescript
const mailOptions = {
  from: process.env.GMAIL_USER,
  to: 'your-email@example.com',  // Change this
  subject: options.subject,
  html: htmlContent,
};
```

---

## 📈 Key Metrics to Monitor

### Error Rate

```
Healthy: < 1% of app launches result in errors
Warning: 1-5% error rate
Critical: > 5% error rate
```

### Crash Rate

```
Healthy: < 0.5% crashes
Warning: 0.5-2% crashes
Critical: > 2% crashes
```

### Affected Users

```
Healthy: < 1% of users affected
Warning: 1-5% affected
Critical: > 5% affected
```

### Response Time

```
Healthy: < 200ms average
Warning: 200-500ms
Critical: > 500ms
```

---

## 🔍 Debugging Errors

### Find Specific Error

1. **Dashboard** → Recent Errors Table
2. Click error type to see details
3. View stack trace and related errors
4. Check device/user context

### Error Details Include

- Error ID
- Full stack trace
- Device info (model, OS version)
- App version
- User ID
- Custom data
- Related errors

### Search & Filter

```
GET /api/v1/errors?severity=high&errorType=NetworkError
```

---

## 🚀 Deployment Verification

### Step 1: Verify Backend

```bash
curl https://monitoring-backend-xxxxx.run.app/health

# Expected response:
{
  "status": "ok",
  "timestamp": "2026-06-20T...",
  "services": {
    "firestore": "ok",
    "redis": "ok"
  }
}
```

### Step 2: Verify Dashboard

Visit: `https://monitoring-bridge.vercel.app`

Should see stats dashboard loading.

### Step 3: Test Error Reporting

```bash
curl -X POST https://monitoring-backend-xxxxx.run.app/api/v1/errors/report \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer your-api-key" \
  -d '{
    "message": "Test error from dashboard",
    "severity": "high",
    "errorType": "TestError",
    "stackTrace": "at testFunction\nat main"
  }'
```

Check dashboard - error should appear within 30 seconds.

---

## 📊 Analytics Queries

### Get Error Statistics

```
GET /api/v1/dashboard/stats

Response:
{
  "totalErrors": 245,
  "criticalErrors": 5,
  "highErrors": 12,
  "affectedUsers": 28,
  "crashRate": 1.2,
  "avgResolutionTime": 2
}
```

### Get Error Timeline

```
GET /api/v1/dashboard/errors/timeline?granularity=hour

Response:
[
  { "time": "2026-06-20T10:00:00Z", "errors": 5 },
  { "time": "2026-06-20T11:00:00Z", "errors": 8 },
  ...
]
```

### Get Top Errors

```
GET /api/v1/dashboard/errors/trending

Response:
[
  { "type": "NetworkError", "count": 45, "lastOccurrence": "..." },
  { "type": "ParseError", "count": 23, "lastOccurrence": "..." },
  ...
]
```

---

## 🔒 Security Monitoring

### Monitor for Security Events

Dashboard alerts when:
- Device is jailbroken
- Debugger attached
- App tampered
- Certificate pinning failed
- Suspicious activity detected

### Review Audit Logs

All error deletions are logged:

```
GET /api/v1/dashboard/audit-logs

Shows:
- Who deleted error
- When it was deleted
- Why (if provided)
```

---

## ⚙️ Configuration Updates

### Change Alert Recipients

Edit `apps/backend/src/utils/email.ts`

```typescript
to: 'your-email@example.com',
```

Redeploy:
```bash
./deploy-backend.sh
```

### Change Rate Limits

Edit `apps/backend/src/middleware/rateLimit.ts`

```typescript
const limiter = rateLimit({
  windowMs: 1 * 60 * 1000, // 1 minute
  max: 100, // Max requests per window
});
```

### Change Data Retention

Edit `apps/backend/src/error_monitoring_service.dart`

```dart
await _queue.deleteErrorsOlderThan(
  Duration(days: 30), // Change retention period
);
```

---

## 📱 Mobile App Monitoring

### Check App Version Distribution

```
GET /api/v1/dashboard/devices?groupBy=appVersion

Shows:
- 1.0.0: 500 devices
- 0.9.9: 100 devices
- 0.9.8: 20 devices
```

### Monitor iOS vs Android

```
GET /api/v1/dashboard/devices?groupBy=platform

Shows:
- iOS: 65% of errors
- Android: 35% of errors
```

### Track Error by Device

```
GET /api/v1/errors?deviceId=xxxxx

Shows all errors from specific device
```

---

## 🎯 Incident Response

### Critical Error Detected

1. **Email Alert** received
2. **Dashboard Update** within 30 seconds
3. **Review Error Details**
   - Stack trace
   - Device/OS info
   - Affected users
   - Related errors
4. **Take Action**
   - Hotfix if critical
   - Communicate to users
   - Monitor for reoccurrence

### Sample Investigation

```
Critical Error Alert: NullPointerException in payment_service.dart

Steps:
1. Check error details in dashboard
2. View stack trace for line number
3. Check affected user count
4. Review if recent changes caused it
5. Check related errors from same user
6. Prepare hotfix
7. Deploy and monitor recovery
```

---

## 📞 Support & Escalation

### Issue Severity Levels

**Critical** (Immediate Action)
- App crashes
- Payment failures
- Login failures
- Data loss

**High** (Within 1 hour)
- Feature doesn't work
- Performance degradation
- Security issues
- Error spike

**Medium** (Within 24 hours)
- Minor bugs
- UI issues
- Edge case errors
- Performance warnings

**Low** (Within 1 week)
- Log cleanup
- Documentation
- Code optimization
- Monitoring setup

---

## 🔄 Maintenance Tasks

### Daily

- [ ] Check dashboard for critical errors
- [ ] Review email alerts
- [ ] Monitor error trend

### Weekly

- [ ] Review top errors
- [ ] Check affected user count
- [ ] Review security events
- [ ] Check system health

### Monthly

- [ ] Archive old errors
- [ ] Update dashboards
- [ ] Review error patterns
- [ ] Optimize database
- [ ] Rotate API keys
- [ ] Update documentation

---

## 📊 Reporting

### Generate Error Report

```bash
curl https://monitoring-backend-xxxxx.run.app/api/v1/dashboard/stats \
  | jq '.' > error-report-$(date +%Y-%m-%d).json
```

### Export Error Data

```bash
# Export last 1000 errors to CSV
curl 'https://monitoring-backend-xxxxx.run.app/api/v1/errors?limit=1000' \
  | jq -r '.data[] | [.id, .message, .severity, .createdAt] | @csv' \
  > errors.csv
```

---

## 🎓 Team Training

### For Developers

1. How to log errors properly
2. How to use the dashboard
3. How to investigate errors
4. When to escalate

### For Ops/DevOps

1. Backend deployment process
2. Monitoring health checks
3. Scaling configuration
4. Backup & recovery

### For Support Team

1. How to read error reports
2. How to investigate user issues
3. When to escalate
4. Communication templates

---

## 🚀 Success Metrics

After deployment, track:

| Metric | Target | Current |
|--------|--------|---------|
| Error Rate | < 1% | - |
| Crash Rate | < 0.5% | - |
| Affected Users | < 1% | - |
| Resolution Time | < 2 hours | - |
| Alert Accuracy | > 95% | - |
| Dashboard Uptime | > 99.9% | - |

---

## ✅ Checklist

- [ ] Backend deployed to Cloud Run
- [ ] Dashboard deployed to Vercel
- [ ] Mobile apps integrated with SDK
- [ ] Email alerts configured
- [ ] Dashboard access verified
- [ ] Test error logged and appeared
- [ ] Team trained on monitoring
- [ ] Runbooks created
- [ ] Backup strategy in place
- [ ] Monitoring 24/7

---

**Production Monitoring Ready!** ✅

Your apps are now being monitored in real-time.
