# 🚀 Quick Start Guide

Complete walkthrough to get everything running in 30 minutes.

---

## Prerequisites

- Node.js 18+
- Flutter 3.10.0+
- Google Cloud CLI (gcloud)
- Vercel CLI
- Docker (for backend)
- Git

---

## 1️⃣ Local Development (10 minutes)

### Start Backend Server

```bash
cd apps/backend

# Install dependencies
npm install

# Set up environment
cp .env.local .env  # Use provided .env.local

# Run development server
npm run dev

# Server runs on: http://localhost:8080
```

### Start Dashboard Server

```bash
cd apps/dashboard

# Install dependencies
npm install

# Set up environment
cp .env.local .env  # Use provided .env.local

# Run development server
npm run dev

# Dashboard runs on: http://localhost:3000
```

### Verify Local Setup

```bash
# Test backend health
curl http://localhost:8080/health

# Test dashboard
open http://localhost:3000
```

---

## 2️⃣ Deploy Backend (10 minutes)

### Option A: Using Script (Recommended)

```bash
cd security-monitoring-bridge

# Make script executable
chmod +x deploy-backend.sh

# Run deployment
./deploy-backend.sh

# Get backend URL from output
# Example: https://monitoring-backend-xxxxx.run.app
```

### Option B: Manual Deploy

```bash
cd apps/backend

# Install dependencies
npm install

# Build
npm run build

# Build Docker image
docker build -t gcr.io/get-estimates-pk/monitoring-backend:latest .

# Push to Google Cloud
docker push gcr.io/get-estimates-pk/monitoring-backend:latest

# Deploy to Cloud Run
gcloud run deploy monitoring-backend \
  --image gcr.io/get-estimates-pk/monitoring-backend:latest \
  --region us-central1 \
  --allow-unauthenticated \
  --memory 512Mi

# Get URL
gcloud run services describe monitoring-backend --region us-central1 --format 'value(status.url)'
```

---

## 3️⃣ Deploy Dashboard (5 minutes)

### Update Backend URL

Edit `apps/dashboard/.env.local`:

```env
NEXT_PUBLIC_API_URL=https://monitoring-backend-xxxxx.run.app
```

### Deploy to Vercel

```bash
cd apps/dashboard

# Install dependencies
npm install

# Deploy
vercel deploy --prod

# Dashboard URL will be provided
# Example: https://monitoring-bridge.vercel.app
```

---

## 4️⃣ Integrate Mobile SDK (5 minutes)

### Add SDK to Homeowner App

Edit `apps/homeowner-app/pubspec.yaml`:

```yaml
dependencies:
  error_monitoring_sdk:
    path: ../security-monitoring-bridge/apps/mobile-sdk
```

Edit `apps/homeowner-app/lib/main.dart`:

```dart
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await ErrorMonitoringService().init(
    apiUrl: 'https://monitoring-backend-xxxxx.run.app',
    apiKey: 'monitoring-sdk-default-key-change-in-production',
    appName: 'GetEstimates-Homeowner',
    appVersion: '1.0.0',
  );

  runApp(const MyApp());
}
```

### Add SDK to Fabricator App

Edit `apps/fabricator-app/pubspec.yaml`:

```yaml
dependencies:
  error_monitoring_sdk:
    path: ../security-monitoring-bridge/apps/mobile-sdk
```

Edit `apps/fabricator-app/lib/main.dart`:

```dart
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await ErrorMonitoringService().init(
    apiUrl: 'https://monitoring-backend-xxxxx.run.app',
    apiKey: 'monitoring-sdk-default-key-change-in-production',
    appName: 'GetEstimates-Fabricator',
    appVersion: '1.0.0',
  );

  runApp(const MyApp());
}
```

### Test Locally

```bash
# Terminal 1: Backend
cd apps/backend && npm run dev

# Terminal 2: Dashboard
cd apps/dashboard && npm run dev

# Terminal 3: Homeowner app
cd apps/homeowner-app
flutter run -d iphone  # or android

# Terminal 4: Fabricator app
cd apps/fabricator-app
flutter run -d iphone  # or android
```

---

## 5️⃣ Monitor in Production

### Access Dashboard

```
https://monitoring-bridge.vercel.app
```

Or with custom domain:

```
https://monitoring.getestimates.pk
```

### Check Real-time Errors

1. Open dashboard
2. View error statistics
3. Check error timeline
4. Review top errors
5. Click on error details

### Set Up Alerts

Email alerts are sent to:
```
safi.operationskhirki@gmail.com
```

When:
- Critical errors occur
- Error batches reported
- Suspicious activity detected

---

## 📊 Verify Everything Works

### Test 1: Backend Health Check

```bash
curl https://monitoring-backend-xxxxx.run.app/health
# Should return: {"status":"ok",...}
```

### Test 2: Dashboard Access

Open: https://monitoring-bridge.vercel.app
Should see real-time statistics and charts

### Test 3: Error Reporting

```bash
curl -X POST https://monitoring-backend-xxxxx.run.app/api/v1/errors/report \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer monitoring-sdk-default-key-change-in-production" \
  -d '{
    "message": "Test error",
    "severity": "high",
    "errorType": "TestError",
    "stackTrace": "line 1\nline 2"
  }'

# Check dashboard - error should appear within 30 seconds
```

### Test 4: Mobile Integration

When you run the mobile app, any errors should:
1. Be logged to local SQLite queue
2. Sync to backend when possible
3. Appear in dashboard
4. Trigger email alerts if critical

---

## 🔧 Common Commands

### View Backend Logs

```bash
gcloud run logs read monitoring-backend --region us-central1 --limit 50
```

### View Dashboard Logs

```bash
vercel logs
```

### Check Firestore Data

```bash
firebase firestore:list-documents --collection errors
```

### Restart Backend

```bash
gcloud run deploy monitoring-backend \
  --image gcr.io/get-estimates-pk/monitoring-backend:latest \
  --region us-central1 \
  --allow-unauthenticated
```

### Redeploy Dashboard

```bash
cd apps/dashboard
vercel deploy --prod
```

---

## 📱 Deploy Mobile Apps

### iOS

```bash
cd apps/homeowner-app
flutter build ios --release
# Upload to App Store
```

### Android

```bash
cd apps/homeowner-app
flutter build appbundle --release
# Upload to Google Play
```

---

## 🎯 Next Steps

After initial setup:

1. **Customize Alerts** - Change email recipients in backend
2. **Add More Logging** - Integrate SDK deeper into apps
3. **Set Up Monitoring** - Configure alerts and dashboards
4. **Train Team** - Show team how to use dashboard
5. **Monitor Metrics** - Track error rates and crash rates

---

## 📚 More Documentation

- [IMPLEMENTATION_COMPLETE.md](./IMPLEMENTATION_COMPLETE.md) - Full project overview
- [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md) - Detailed deployment steps
- [MOBILE_INTEGRATION.md](./MOBILE_INTEGRATION.md) - Mobile app integration
- [PRODUCTION_MONITORING.md](./PRODUCTION_MONITORING.md) - Production setup
- [PLATFORM_SETUP_CHECKLIST.md](./PLATFORM_SETUP_CHECKLIST.md) - Platform configuration

---

## 🆘 Troubleshooting

### Backend Won't Start

```bash
# Check environment variables
cat apps/backend/.env.local

# Check Node.js version
node --version  # Should be 18+

# Check dependencies
cd apps/backend
npm install
```

### Dashboard Not Loading

```bash
# Check environment
cat apps/dashboard/.env.local

# Check backend URL is correct
curl $NEXT_PUBLIC_API_URL/health

# Clear cache and rebuild
cd apps/dashboard
rm -rf .next
npm run build
```

### Mobile SDK Not Working

```bash
# Check SDK path in pubspec.yaml
cat apps/homeowner-app/pubspec.yaml

# Get dependencies
flutter pub get

# Check initialization code
grep -n "ErrorMonitoringService" apps/homeowner-app/lib/main.dart
```

### Errors Not Appearing in Dashboard

1. Check backend is running: `curl localhost:8080/health`
2. Check Firebase credentials are correct
3. Check Redis is connected
4. Check Firestore has data: `firebase firestore:list-documents --collection errors`

---

## 🎉 Success Indicators

You know everything is working when:

✅ Backend health check returns `{"status":"ok"}`  
✅ Dashboard loads at `http://localhost:3000`  
✅ Test error appears in dashboard within 30 seconds  
✅ Email alert received for critical errors  
✅ Mobile app starts without errors  
✅ Firestore has error documents  

---

## 📞 Support

For detailed information, see:

- **Architecture**: [IMPLEMENTATION_COMPLETE.md](./IMPLEMENTATION_COMPLETE.md)
- **Deployment**: [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md)
- **Mobile Setup**: [MOBILE_INTEGRATION.md](./MOBILE_INTEGRATION.md)
- **Production**: [PRODUCTION_MONITORING.md](./PRODUCTION_MONITORING.md)

---

**Ready to go!** 🚀

Start with Step 1️⃣ and follow along. Total time: ~30 minutes.
