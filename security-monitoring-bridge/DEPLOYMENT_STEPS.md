# 🚀 Deployment Steps - Complete Guide

Execute these steps in order on **your local machine**.

---

## ✅ Prerequisites (Check Before Starting)

```bash
# 1. Check Node.js
node --version    # Should be 18+

# 2. Check npm
npm --version     # Should be 9+

# 3. Check Docker (for backend)
docker --version  # Required for backend deployment

# 4. Check gcloud CLI
gcloud --version  # Required for Cloud Run

# 5. Check Vercel CLI
vercel --version  # Required for dashboard deployment
```

**Missing any?** Install them:
- **Node.js**: https://nodejs.org
- **Docker Desktop**: https://docker.com/products/docker-desktop
- **Google Cloud CLI**: https://cloud.google.com/sdk/docs/install
- **Vercel CLI**: `npm install -g vercel`

---

## 🔑 Setup Authentication

### Google Cloud Setup

```bash
# Login to Google Cloud
gcloud auth login

# Set project
gcloud config set project get-estimates-pk

# Setup Docker auth for GCR
gcloud auth configure-docker
```

### Vercel Setup

```bash
# Login to Vercel
vercel login

# Verify you're logged in
vercel whoami
```

---

## 📋 OPTION A: Deploy to Production

### Step A1: Deploy Backend to Cloud Run

```bash
cd /path/to/Get-Estimates/security-monitoring-bridge

# Make script executable
chmod +x deploy-backend.sh

# Run deployment
./deploy-backend.sh

# This will:
# 1. Install dependencies
# 2. Build TypeScript
# 3. Build Docker image
# 4. Push to Google Container Registry
# 5. Deploy to Cloud Run
# ⏱️ Time: ~5-10 minutes

# ✅ You'll get a URL like:
# https://monitoring-backend-xxxxxxxxxxxxx.run.app
```

**Save the backend URL!** You'll need it for the dashboard.

### Step A2: Update Dashboard Config

```bash
# Edit dashboard .env.local
nano apps/dashboard/.env.local

# Replace:
# NEXT_PUBLIC_API_URL=http://localhost:8080
# 
# With:
# NEXT_PUBLIC_API_URL=https://monitoring-backend-xxxxxxxxxxxxx.run.app
```

### Step A3: Deploy Dashboard to Vercel

```bash
# Make script executable
chmod +x deploy-dashboard.sh

# Run deployment
./deploy-dashboard.sh

# This will:
# 1. Install dependencies
# 2. Build Next.js
# 3. Deploy to Vercel
# ⏱️ Time: ~3-5 minutes

# ✅ You'll get a URL like:
# https://monitoring-bridge.vercel.app
```

---

## 📱 OPTION B: Integrate Mobile SDK

### Step B1: Add SDK to Homeowner App

```bash
cd apps/homeowner-app

# Edit pubspec.yaml
nano pubspec.yaml

# Add to dependencies:
# error_monitoring_sdk:
#   path: ../security-monitoring-bridge/apps/mobile-sdk

# Get dependencies
flutter pub get
```

### Step B2: Initialize SDK in main.dart

```dart
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await ErrorMonitoringService().init(
    apiUrl: 'https://monitoring-backend-xxxxxxxxxxxxx.run.app',  // Your backend URL
    apiKey: 'monitoring-sdk-default-key-change-in-production',
    appName: 'GetEstimates-Homeowner',
    appVersion: '1.0.0',
  );

  runApp(const MyApp());
}
```

### Step B3: Add Error Logging

```dart
// In API calls:
try {
  final result = await apiClient.fetch();
} catch (e, stackTrace) {
  await ErrorMonitoringService().logError(
    'API call failed',
    error: e,
    stackTrace: stackTrace,
    severity: ErrorSeverity.high,
  );
}

// When user logs in:
ErrorMonitoringService().setUserId(user.id);

// When user logs out:
ErrorMonitoringService().clearUserId();
```

### Step B4: Repeat for Fabricator App

```bash
cd apps/fabricator-app

# Same steps as homeowner app but:
# appName: 'GetEstimates-Fabricator'
```

**Full guide:** See `MOBILE_INTEGRATION.md`

---

## 🧪 OPTION C: Test Everything Locally

### Step C1: Verify Dev Servers

```bash
# Check backend is running
curl http://localhost:8080/health

# Should return:
# {"status":"ok","timestamp":"...","services":{"firestore":"ok",...}}

# Check dashboard is running
# Open: http://localhost:3000
# Should show dashboard with demo data
```

### Step C2: Send Test Error

```bash
curl -X POST http://localhost:8080/api/v1/errors/report \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer monitoring-sdk-default-key-change-in-production" \
  -d '{
    "message": "Test error from local",
    "severity": "high",
    "errorType": "TestError",
    "stackTrace": "at testFunction\nat main"
  }'

# Expected response:
# {"success":true,"id":"xxx","message":"Error reported successfully"}
```

### Step C3: Check Dashboard Update

1. Open: http://localhost:3000
2. Wait 30 seconds (auto-refresh)
3. Verify:
   - Metric cards updated (Total Errors: 1)
   - Error Timeline chart shows activity
   - Top Error Types shows TestError
   - Recent Errors table has new entry

### Step C4: Test Mobile SDK (Optional)

```bash
# Build and run homeowner app
cd apps/homeowner-app
flutter run -d iphone    # or android

# Trigger an error in the app
# Check dashboard - error should appear
```

---

## 🌍 OPTION D: Full End-to-End Test

### Step D1: Deploy Everything

```bash
# 1. Backend to Cloud Run
./deploy-backend.sh

# 2. Dashboard to Vercel
./deploy-dashboard.sh

# 3. Mobile apps (on App Store / Google Play)
# Build and submit your Flutter apps
```

### Step D2: Monitor Production

1. **Access Dashboard**: https://monitoring-bridge.vercel.app
2. **Real-time Updates**: Errors from production apps appear immediately
3. **Email Alerts**: Critical errors trigger emails to: safi.operationskhirki@gmail.com
4. **Analytics**: View crash rates, affected users, error trends

### Step D3: Custom Domain Setup

```bash
# Update CloudFlare DNS for monitoring.getestimates.pk
# Point to: monitoring-bridge.vercel.app

# Vercel will auto-provision SSL certificate
```

---

## 📊 Verification Checklist

After each step, verify:

### After Backend Deployment
- [ ] Backend URL accessible via curl
- [ ] Health check returns `{"status":"ok"}`
- [ ] Firestore has write permissions
- [ ] Redis connection works

### After Dashboard Deployment
- [ ] Dashboard loads at Vercel URL
- [ ] Backend URL is correct in env
- [ ] Charts are visible (with demo data)
- [ ] Auto-refresh works (30 seconds)

### After Mobile Integration
- [ ] SDK imports without errors
- [ ] App builds and runs
- [ ] Errors are caught and logged
- [ ] Dashboard receives mobile errors

### After Production
- [ ] Real errors appear in dashboard
- [ ] Email alerts work
- [ ] Charts update with real data
- [ ] Custom domain works

---

## 🐛 Troubleshooting

### Backend Deployment Issues

**Error: "Docker daemon is not running"**
```bash
# Start Docker Desktop or:
docker run hello-world
```

**Error: "gcloud: command not found"**
```bash
# Install Google Cloud SDK
# Then: gcloud init
```

**Error: "Authentication required"**
```bash
gcloud auth login
gcloud auth configure-docker
```

### Dashboard Deployment Issues

**Error: "Vercel CLI not found"**
```bash
npm install -g vercel
vercel login
```

**Error: "Build failed"**
```bash
# Clear cache and rebuild
rm -rf apps/dashboard/.next
cd apps/dashboard
npm run build
```

### Mobile Integration Issues

**Error: "Module not found: error_monitoring_sdk"**
```bash
# Check path is correct in pubspec.yaml
# Run: flutter pub get
# Check file exists: ../security-monitoring-bridge/apps/mobile-sdk
```

---

## ✅ Success Indicators

✅ **Backend Deployed**
- Cloud Run service is active
- Health check returns success
- Errors can be posted via API

✅ **Dashboard Deployed**
- Vercel deployment is live
- Dashboard connects to backend
- Real data appears (not demo)

✅ **Mobile Integrated**
- App builds without errors
- SDK initializes on startup
- Errors log to dashboard

✅ **Production Ready**
- Real errors visible in dashboard
- Email alerts working
- Multiple devices sending data
- Charts and analytics populated

---

## 📞 Need Help?

- **Backend Issues**: Check Cloud Run logs
  ```bash
  gcloud run logs read monitoring-backend --region us-central1
  ```

- **Dashboard Issues**: Check Vercel logs
  ```bash
  vercel logs
  ```

- **Mobile Issues**: Check Flutter logs
  ```bash
  flutter logs
  ```

---

## 🎉 You're Done!

Once all steps are complete, your system is:
- ✅ Monitoring errors in real-time
- ✅ Alerting developers via email
- ✅ Tracking crash rates and trends
- ✅ Securing against app cloning
- ✅ Protecting user data

Congratulations! 🚀
