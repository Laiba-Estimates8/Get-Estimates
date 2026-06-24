# 🚀 Local Development Setup

Complete guide to start dev servers on your local machine.

---

## Prerequisites

Before starting, ensure you have:

- ✅ **Node.js 18+** - [Download](https://nodejs.org)
- ✅ **npm 9+** - Comes with Node.js
- ✅ **Git** - For version control
- ✅ **This repository cloned**

---

## Verify Installation

Open your terminal and run:

```bash
# Check Node.js
node --version
# Should output: v18.x.x or higher

# Check npm
npm --version
# Should output: 9.x.x or higher
```

If either is missing, install Node.js from [nodejs.org](https://nodejs.org)

---

## 📋 Quick Start (5 steps)

### Step 1: Navigate to Project Directory

```bash
cd /path/to/Get-Estimates/security-monitoring-bridge
```

### Step 2: Run the Startup Script (Automatic)

**Option A: Using the script (easiest)**

```bash
# Make script executable
chmod +x start-dev-servers.sh

# Run it
./start-dev-servers.sh

# The script will:
# 1. Install backend dependencies
# 2. Install dashboard dependencies
# 3. Start backend server
# 4. Start dashboard server
```

**Option B: Manual Setup (step-by-step)**

```bash
# Terminal 1: Backend
cd apps/backend
npm install
npm run dev
# Runs on http://localhost:8080

# Terminal 2: Dashboard (in new terminal)
cd apps/dashboard
npm install
npm run dev
# Runs on http://localhost:3000
```

### Step 3: Verify Backend

```bash
# In another terminal
curl http://localhost:8080/health

# Should return:
# {"status":"ok","timestamp":"2026-06-20T...","services":{...}}
```

### Step 4: Open Dashboard

Open your browser and go to:

```
http://localhost:3000
```

You should see the monitoring dashboard with empty stats.

### Step 5: Test Error Reporting

```bash
# Report a test error
curl -X POST http://localhost:8080/api/v1/errors/report \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer monitoring-sdk-default-key-change-in-production" \
  -d '{
    "message": "Test error from local setup",
    "severity": "high",
    "errorType": "TestError",
    "stackTrace": "at testFunction\nat main"
  }'

# Refresh dashboard at http://localhost:3000
# Error should appear!
```

---

## 📝 Terminal Setup (Recommended)

### Using 3 Terminal Windows

This is the recommended setup for development:

**Terminal 1: Backend Server**

```bash
cd apps/backend
npm install
npm run dev
```

Output:
```
> ts-node-dev --respawn --transpile-only src/server.ts
[INFO] 🚀 Server running on port 8080
```

**Terminal 2: Dashboard Server**

```bash
cd apps/dashboard
npm install
npm run dev
```

Output:
```
> next dev
  ▲ Next.js 14.0.0
  - Local:        http://localhost:3000
```

**Terminal 3: Testing/Debugging**

```bash
# Use this for:
# - Testing APIs with curl
# - Checking logs
# - Running deployment scripts
# - Monitoring processes
```

---

## 🔍 Verify Everything Works

### Checklist

- [ ] Backend starts without errors
- [ ] Backend health check returns `{"status":"ok"}`
- [ ] Dashboard loads at `http://localhost:3000`
- [ ] Dashboard shows empty stats (0 errors)
- [ ] Test error POST succeeds
- [ ] Error appears in dashboard within 30 seconds
- [ ] Both servers stay running without crashes

---

## ⚙️ Environment Configuration

### Backend (.env.local)

File: `apps/backend/.env.local`

```env
NODE_ENV=development
PORT=8080
GCP_PROJECT_ID=get-estimates-pk
SUPABASE_URL=https://waaqoxyyfdwulliusgwq.supabase.co
SUPABASE_SERVICE_ROLE=eyJhbGci...
UPSTASH_REDIS_URL=rediss://default:gQAAA...
GMAIL_USER=safi.operationskhirki@gmail.com
GMAIL_APP_PASSWORD=your-gmail-app-password
```

**Status:** ✅ Already configured

### Dashboard (.env.local)

File: `apps/dashboard/.env.local`

```env
NEXT_PUBLIC_FIREBASE_API_KEY=AIzaSyBXZGXWJgIvpFjNcbnLi0WOICQGdgzXJgM
NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN=get-estimates-pk.firebaseapp.com
NEXT_PUBLIC_FIREBASE_PROJECT_ID=get-estimates-pk
NEXT_PUBLIC_API_URL=http://localhost:8080
```

**Status:** ✅ Already configured

---

## 📊 Testing the Setup

### Test 1: Backend Health Check

```bash
curl http://localhost:8080/health

# Success response:
{
  "status": "ok",
  "timestamp": "2026-06-20T10:30:00Z",
  "services": {
    "firestore": "ok",
    "redis": "ok"
  }
}
```

### Test 2: Dashboard Access

```bash
# Open in browser
http://localhost:3000

# Should show:
# - Get Estimates header
# - 6 stat cards (all showing 0)
# - Empty charts
# - Empty recent errors table
```

### Test 3: Report Error

```bash
# Send a test error
curl -X POST http://localhost:8080/api/v1/errors/report \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer monitoring-sdk-default-key-change-in-production" \
  -d '{
    "message": "Test error message",
    "severity": "critical",
    "errorType": "TestError",
    "stackTrace": "at function1\nat function2\nat main",
    "userId": "test-user-123"
  }'

# Response:
{
  "success": true,
  "id": "some-id",
  "message": "Error reported successfully",
  "timestamp": "2026-06-20T10:31:00Z"
}
```

### Test 4: Check Dashboard Update

```
1. Keep dashboard open at http://localhost:3000
2. Run the test error command above
3. Watch dashboard within 30 seconds
4. Should see:
   - Total Errors: 1
   - Critical Errors: 1
   - Recent Errors table updated
```

---

## 🐛 Troubleshooting

### Backend Won't Start

**Error:** `command not found: npm`

**Solution:**
```bash
# Install Node.js from https://nodejs.org
# Then verify:
node --version
npm --version
```

**Error:** `Port 8080 already in use`

**Solution:**
```bash
# Find what's using port 8080
lsof -i :8080

# Kill the process
kill -9 <PID>

# Then start backend again
npm run dev
```

### Dashboard Won't Load

**Error:** `Cannot GET /`

**Solution:**
```bash
# Check backend URL in .env.local
cat apps/dashboard/.env.local

# Should have:
NEXT_PUBLIC_API_URL=http://localhost:8080

# Rebuild
rm -rf .next
npm run dev
```

**Error:** `getaddrinfo ENOTFOUND localhost`

**Solution:**
```bash
# Check backend is running
curl http://localhost:8080/health

# If backend not running:
cd apps/backend
npm run dev
```

### Dependencies Won't Install

**Error:** `npm ERR! code ERESOLVE`

**Solution:**
```bash
# Clear npm cache
npm cache clean --force

# Remove node_modules and package-lock
rm -rf node_modules package-lock.json

# Reinstall
npm install
```

### Errors Not Appearing in Dashboard

**Checklist:**
1. Backend is running? `curl localhost:8080/health`
2. Dashboard is running? `http://localhost:3000` loads
3. Posted error successfully? API returned success
4. Waited 30 seconds? Dashboard auto-refreshes
5. Firestore has data? Check GCP console

---

## 📚 Common Tasks

### View Backend Logs

The terminal running backend shows all logs:

```
[INFO] Request received: POST /api/v1/errors/report
[DEBUG] Error stored: id-123
[INFO] Error reported successfully
```

### View Dashboard Logs

The terminal running dashboard shows:

```
POST /api/v1/errors 200 45ms
GET /api/v1/dashboard/stats 200 123ms
```

### Restart Backend

```bash
# In backend terminal: Press Ctrl+C
# The ts-node-dev will respawn automatically on file changes

# Manual restart:
npm run dev
```

### Restart Dashboard

```bash
# In dashboard terminal: Press Ctrl+C

# Manual restart:
npm run dev
```

### Clear All Data

```bash
# Stop both servers (Ctrl+C in each terminal)

# Clear local caches
rm -rf apps/backend/.next
rm -rf apps/dashboard/.next

# Data stays in Firebase/Supabase/Redis
# To fully reset, delete Firestore collection in GCP console
```

---

## 🚀 Next Steps

Once you have dev servers running:

### Test Mobile Integration

```bash
cd apps/homeowner-app
flutter pub get
flutter run -d iphone  # or android

# Trigger an error in the app
# Check it appears in dashboard
```

### Deploy to Production

See [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md)

### Integrate Mobile SDK

See [MOBILE_INTEGRATION.md](./MOBILE_INTEGRATION.md)

---

## 📊 Expected Output

### Backend Startup

```
  ▶ ts-node-dev ver. 2.0.0
  ▶ ts-node-dev: Spawning: node -r /path/ts-node-dev/esm.mjs...
  ▶ ts-node-dev: Child has exited, restarting...

[2026-06-20T10:30:00Z] [INFO] [monitoring-bridge] Firebase Admin initialized
[2026-06-20T10:30:00Z] [INFO] [monitoring-bridge] Supabase client created
[2026-06-20T10:30:00Z] [INFO] [monitoring-bridge] Redis client created
[2026-06-20T10:30:00Z] [INFO] [monitoring-bridge] 🚀 Server running on port 8080
```

### Dashboard Startup

```
▲ Next.js 14.0.0
- Local:        http://localhost:3000
- Environments: .env.local

  ▲ Next.js 14.0.0
  - ready - started server on 0.0.0.0:3000, url: http://localhost:3000
  - event - compiled client and server successfully
```

---

## ✅ Setup Complete!

Once you see both servers running:

1. ✅ Backend on `http://localhost:8080`
2. ✅ Dashboard on `http://localhost:3000`
3. ✅ Can report errors via API
4. ✅ Can see errors in dashboard

You're ready to:
- Test mobile integration
- Deploy to production
- Integrate into mobile apps

---

## 📞 Need Help?

### Check These First

1. **Is Node.js installed?**
   ```bash
   node --version
   ```

2. **Are .env.local files present?**
   ```bash
   cat apps/backend/.env.local
   cat apps/dashboard/.env.local
   ```

3. **Can you reach the backend?**
   ```bash
   curl http://localhost:8080/health
   ```

4. **Can you see the dashboard?**
   ```bash
   # Open http://localhost:3000 in browser
   ```

5. **Are both servers still running?**
   ```bash
   # Check terminal output
   ```

---

**You're all set! Start the servers now!** 🚀
