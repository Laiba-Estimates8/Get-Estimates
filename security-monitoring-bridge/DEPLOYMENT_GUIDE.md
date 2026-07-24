# 🚀 Deployment Guide

Complete step-by-step guide to deploy the Security & Monitoring Bridge to production.

---

## Prerequisites

- ✅ Google Cloud Project (get-estimates-pk)
- ✅ Firebase Project configured
- ✅ Supabase PostgreSQL database
- ✅ Upstash Redis database
- ✅ Vercel account
- ✅ GitHub repository with secrets configured
- ✅ All .env.local files created

---

## Step 1: Deploy Backend to Cloud Run

### 1.1 Build Docker Image

```bash
cd apps/backend

# Build for production
npm run build

# Build Docker image
docker build -t gcr.io/get-estimates-pk/monitoring-backend:latest .

# Push to Google Artifact Registry
docker push gcr.io/get-estimates-pk/monitoring-backend:latest
```

### 1.2 Deploy to Cloud Run

```bash
gcloud run deploy monitoring-backend \
  --image gcr.io/get-estimates-pk/monitoring-backend:latest \
  --platform managed \
  --region us-central1 \
  --allow-unauthenticated \
  --set-env-vars="GCP_PROJECT_ID=get-estimates-pk,SUPABASE_URL=...,UPSTASH_REDIS_URL=..." \
  --memory 512Mi \
  --cpu 1 \
  --timeout 300
```

### 1.3 Get Backend URL

```bash
gcloud run services describe monitoring-backend --region us-central1

# Copy the service URL (example: https://monitoring-backend-xxxxx.run.app)
```

---

## Step 2: Deploy Dashboard to Vercel

### 2.1 Connect Repository

```bash
# From dashboard folder
cd apps/dashboard

# Install Vercel CLI
npm install -g vercel

# Login to Vercel
vercel login
```

For Git auto-deploy, configure the Vercel project root directory as:

```text
security-monitoring-bridge/apps/dashboard
```

The dashboard app includes `vercel.json` so Vercel uses `npm ci`, `npm run build`, and `.next` output consistently.

### 2.2 Deploy

```bash
# Deploy to Vercel
vercel deploy --prod

# Or use GitHub integration (recommended):
# 1. Push to GitHub
# 2. Vercel auto-deploys on push to main
```

### 2.3 Configure Environment Variables in Vercel

```
NEXT_PUBLIC_FIREBASE_API_KEY=AIzaSyBXZGXWJgIvpFjNcbnLi0WOICQGdgzXJgM
NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN=get-estimates-pk.firebaseapp.com
NEXT_PUBLIC_FIREBASE_PROJECT_ID=get-estimates-pk
NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET=get-estimates-pk.firebasestorage.app
NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID=420021739984
NEXT_PUBLIC_FIREBASE_APP_ID=1:420021739984:web:7050a2efe9950b671a99d5
NEXT_PUBLIC_FIREBASE_MEASUREMENT_ID=G-K5G5E1E6RD
NEXT_PUBLIC_API_URL=https://monitoring-backend-xxxxx.run.app
MONITORING_BACKEND_URL=https://monitoring-backend-xxxxx.run.app
MONITORING_DASHBOARD_API_KEY=your-dashboard-secret
DASHBOARD_ADMIN_USERNAME=your-dashboard-admin
DASHBOARD_ADMIN_PASSWORD=your-dashboard-password
DASHBOARD_SESSION_SECRET=long-random-session-secret
```

### 2.4 Get Dashboard URL

Dashboard should be deployed at:
```
https://monitoring.getestimates.pk
```

---

## Step 3: Update Mobile App Integration

### 3.1 Update Backend URL

In your Flutter apps (homeowner & fabricator):

```dart
// main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize error monitoring
  await ErrorMonitoringService().init(
    apiUrl: 'https://monitoring-backend-xxxxx.run.app',
    apiKey: 'your-api-key',
    appName: 'GetEstimates-Homeowner',
    appVersion: '1.0.0',
  );

  runApp(const MyApp());
}
```

### 3.2 Deploy Mobile Apps

```bash
# iOS
flutter build ios --release
# Upload to App Store

# Android
flutter build appbundle --release
# Upload to Google Play
```

---

## Step 4: Set Up Custom Domain

### 4.1 Point Domain to Backend

```bash
# For monitoring.getestimates.pk pointing to Cloud Run
gcloud run services describe monitoring-backend --region us-central1

# Get the Cloud Run URL and add a Cloud Load Balancer
# or use CloudFlare for DNS pointing
```

### 4.2 Update Dashboard Domain

In Vercel project settings:
- Add custom domain: `monitoring.getestimates.pk`
- Update CloudFlare DNS records

---

## Step 5: Configure CloudFlare

### 5.1 DNS Records

```
monitoring.getestimates.pk  CNAME  monitoring-bridge.vercel.app
api.getestimates.pk        CNAME  monitoring-backend-xxxxx.run.app
```

### 5.2 SSL/TLS Settings

- Set SSL/TLS encryption to "Full"
- Enable "Always Use HTTPS"
- Automatic certificate provisioning

---

## Step 6: Verify Deployment

### 6.1 Backend Health Check

```bash
curl https://monitoring-backend-xxxxx.run.app/health

# Expected response:
# {"status":"ok","timestamp":"2026-06-20T...","services":{...}}
```

### 6.2 Dashboard Health Check

```bash
curl https://monitoring-bridge.vercel.app

# Should return HTML dashboard
```

### 6.3 Test Error Reporting

```bash
curl -X POST https://monitoring-backend-xxxxx.run.app/api/v1/errors/report \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer your-api-key" \
  -d '{
    "message": "Test error",
    "severity": "high",
    "errorType": "TestError",
    "stackTrace": "line 1\nline 2"
  }'
```

---

## Step 7: Monitoring & Logging

### 7.1 Cloud Run Logs

```bash
gcloud run logs read monitoring-backend --region us-central1 --limit 50
```

### 7.2 Firestore Monitoring

- Go to Firebase Console
- View "Errors" collection in Firestore
- Check document growth and access patterns

### 7.3 Error Alerts

- Verify Gmail is receiving alerts
- Check alert queue in Redis
- Monitor alert delivery

---

## Step 8: Set Up CI/CD Pipeline

### 8.1 GitHub Actions

Create `.github/workflows/deploy.yml`:

```yaml
name: Deploy to Production

on:
  push:
    branches: [main]

jobs:
  deploy-backend:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Deploy to Cloud Run
        run: |
          gcloud auth configure-docker
          docker build -t gcr.io/${{ secrets.GCP_PROJECT_ID }}/monitoring-backend:latest apps/backend
          docker push gcr.io/${{ secrets.GCP_PROJECT_ID }}/monitoring-backend:latest
          gcloud run deploy monitoring-backend \
            --image gcr.io/${{ secrets.GCP_PROJECT_ID }}/monitoring-backend:latest \
            --region us-central1

  deploy-dashboard:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Deploy to Vercel
        run: vercel deploy --prod --token ${{ secrets.VERCEL_TOKEN }}
```

---

## Scaling & Performance

### Cloud Run Auto-scaling
- Min instances: 0 (scales to zero)
- Max instances: 100
- Concurrency: 1000 per instance

### Database Optimization
- Firestore indexes created automatically
- Supabase connection pooling configured
- Redis cache with TTL

### CDN & Caching
- CloudFlare edge caching
- Vercel edge caching
- Redis layer caching

---

## Monitoring Dashboard

After deployment, access:

```
https://monitoring-bridge.vercel.app
```

You'll see:
- Real-time error statistics
- Error timeline charts
- Top error types
- Affected users count
- Crash rate metrics

---

## Troubleshooting

### Backend Not Responding

```bash
# Check Cloud Run service status
gcloud run services describe monitoring-backend --region us-central1

# Check logs
gcloud run logs read monitoring-backend --limit 100

# Redeploy if needed
gcloud run deploy monitoring-backend --image gcr.io/get-estimates-pk/monitoring-backend:latest
```

### Dashboard Not Loading

```bash
# Check Vercel deployment
vercel list

# Check logs
vercel logs

# Redeploy
vercel deploy --prod
```

### Errors Not Appearing

```bash
# Check Firestore
firebase firestore:list-documents --collection errors

# Check Redis connection
redis-cli -u $UPSTASH_REDIS_URL ping

# Check error API
curl https://monitoring-backend/api/v1/errors
```

---

## Security Checklist

- [ ] Cloud Run service has minimal IAM permissions
- [ ] Firebase security rules are restrictive
- [ ] Supabase RLS policies configured
- [ ] Redis password protected
- [ ] API keys rotated regularly
- [ ] CORS origins whitelisted
- [ ] SSL/TLS enforced
- [ ] GitHub Actions secrets encrypted
- [ ] Monitoring alerts enabled
- [ ] Audit logs enabled

---

## Cost Optimization

### Cloud Run
- Pay per request (no minimum)
- Free tier: 2M requests/month
- Estimated: $10-20/month

### Firestore
- Free tier: 50K reads/day
- Estimated: $5-10/month

### Supabase
- Free tier: 500MB storage
- Estimated: $25/month

### Upstash
- Free tier: 10GB bandwidth
- Estimated: $5/month

**Total Monthly Cost: ~$45-55**

---

## Post-Deployment Tasks

1. ✅ Test error reporting from mobile apps
2. ✅ Verify email alerts are working
3. ✅ Check dashboard is displaying data
4. ✅ Monitor error response times
5. ✅ Set up uptime monitoring
6. ✅ Enable CloudFlare analytics
7. ✅ Configure backup strategy
8. ✅ Document runbooks for ops team

---

**Deployment Complete!** 🎉

All systems are live and monitoring errors in real-time.
