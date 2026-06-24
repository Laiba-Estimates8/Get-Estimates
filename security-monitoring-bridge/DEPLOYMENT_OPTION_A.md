# 🚀 OPTION A: Deploy to Production

Complete guide to deploy backend to Cloud Run and dashboard to Vercel.

**Estimated Time: 15 minutes**

---

## 📋 Quick Overview

```
Step 1: Deploy Backend (5-10 min)
  └─ Builds Docker image
  └─ Pushes to Google Container Registry
  └─ Deploys to Cloud Run
  └─ Result: https://monitoring-backend-xxxxx.run.app

Step 2: Update Config (1 min)
  └─ Update dashboard .env.local with backend URL

Step 3: Deploy Dashboard (3-5 min)
  └─ Builds Next.js app
  └─ Deploys to Vercel
  └─ Result: https://monitoring-bridge.vercel.app

Total: ⏱️ ~15 minutes
```

---

## ✅ Before You Start

Make sure you've checked:

```bash
# Run these commands:
node --version          # Should be 18+
npm --version           # Should be 9+
docker --version        # Should be installed
gcloud --version        # Should be installed
gcloud auth list        # Should show authenticated account
vercel whoami           # Should show your username
```

**If any failed:** See `DEPLOYMENT_CHECKLIST.md`

---

## 🚀 STEP 1: Deploy Backend to Cloud Run

### 1.1 Navigate to Project

```bash
cd /path/to/Get-Estimates/security-monitoring-bridge
```

Replace `/path/to/` with your actual path. For example:
```bash
cd ~/projects/Get-Estimates/security-monitoring-bridge
# or
cd /Users/safiullah/Get-Estimates/security-monitoring-bridge
```

### 1.2 Make Script Executable

```bash
chmod +x deploy-backend.sh
```

### 1.3 Run Deployment

```bash
./deploy-backend.sh
```

**What this script does:**

1. ✅ Installs npm dependencies
2. ✅ Builds TypeScript code
3. ✅ Creates Docker image
4. ✅ Pushes to Google Container Registry
5. ✅ Deploys to Cloud Run

**Expected Output:**

```
🚀 Deploying Backend to Cloud Run...

📦 Installing dependencies...
[npm install output...]

🔨 Building TypeScript...
[tsc output...]

🐳 Building Docker image...
[docker build output...]

📤 Pushing image to GCR...
[docker push output...]

☁️  Deploying to Cloud Run...
[gcloud deployment output...]

✅ Backend deployment complete!
📍 Backend URL: https://monitoring-backend-xxxxxxxx-us.a.run.app
```

### 1.4 ⏱️ Wait for Deployment

The backend deployment can take **5-10 minutes**. You'll see:

```
Deploying Cloud Run service [monitoring-backend]...
Building and deploying...
```

**Status:** When complete, you'll see `✅ Backend deployment complete!`

### 1.5 Save the Backend URL

The script will output something like:

```
📍 Backend URL: https://monitoring-backend-xxxxxxxx-us.a.run.app
```

**Copy this URL!** You'll need it in Step 2.

---

## 🔧 STEP 2: Update Dashboard Configuration

### 2.1 Open Dashboard Environment File

```bash
# Navigate to dashboard directory
cd apps/dashboard

# Open .env.local file
nano .env.local
# or use your preferred editor (vim, vscode, etc)
```

### 2.2 Update Backend URL

Find this line:
```env
NEXT_PUBLIC_API_URL=http://localhost:8080
```

Replace it with your backend URL from Step 1.5:
```env
NEXT_PUBLIC_API_URL=https://monitoring-backend-xxxxxxxx-us.a.run.app
```

**Example:**
```env
NEXT_PUBLIC_API_URL=https://monitoring-backend-jhk82d9d-uc.a.run.app
```

### 2.3 Save and Exit

- If using `nano`: Press `Ctrl+X`, then `Y`, then `Enter`
- If using `vim`: Press `:wq` and `Enter`
- If using VS Code: `Cmd+S` or `Ctrl+S`

### 2.4 Verify the Change

```bash
cat .env.local
# Should show your updated NEXT_PUBLIC_API_URL
```

---

## 📱 STEP 3: Deploy Dashboard to Vercel

### 3.1 Navigate Back to Project Root

```bash
cd ..
# You should be at: security-monitoring-bridge/
```

### 3.2 Make Script Executable

```bash
chmod +x deploy-dashboard.sh
```

### 3.3 Run Deployment

```bash
./deploy-dashboard.sh
```

**What this script does:**

1. ✅ Installs npm dependencies
2. ✅ Builds Next.js application
3. ✅ Deploys to Vercel

**Expected Output:**

```
🚀 Deploying Dashboard to Vercel...

📦 Installing dependencies...
[npm install output...]

🔨 Building Next.js...
[next build output...]

📤 Deploying to Vercel...
[vercel deployment output...]

✅ Dashboard deployment complete!

Dashboard URL: https://monitoring-bridge-xxxxx.vercel.app
```

### 3.4 ⏱️ Wait for Deployment

Dashboard deployment is typically **3-5 minutes**. You'll see:

```
Deploying to vercel...
Verifying build...
```

**Status:** When complete, you'll see `✅ Dashboard deployment complete!`

### 3.5 Save the Dashboard URL

The script will output:

```
Dashboard URL: https://monitoring-bridge-xxxxx.vercel.app
```

---

## ✅ VERIFICATION

### Verify Backend is Deployed

```bash
# Test the health endpoint
curl https://monitoring-backend-xxxxxxxx-us.a.run.app/health

# Expected response:
# {"status":"ok","timestamp":"2026-06-20T...","services":{...}}
```

### Verify Dashboard is Deployed

```bash
# Open in browser or curl:
curl https://monitoring-bridge-xxxxx.vercel.app

# Should return HTML (dashboard page)
```

### Connect Them Together

1. Open: https://monitoring-bridge-xxxxx.vercel.app
2. Check if it's connected to your backend
3. Should show demo data or "LIVE" badge
4. Charts should be visible

---

## 📊 What You Now Have

### Backend API
```
📍 https://monitoring-backend-xxxxxxxx-us.a.run.app
├─ Health check: /health
├─ Report errors: /api/v1/errors/report
├─ List errors: /api/v1/errors
└─ Dashboard data: /api/v1/dashboard/*
```

### Dashboard
```
📍 https://monitoring-bridge-xxxxx.vercel.app
├─ Real-time metrics
├─ Error timeline chart
├─ Top errors bar chart
└─ Recent errors table
```

### Connection
```
Dashboard → Backend → Firestore/Supabase/Redis
```

---

## 🐛 Troubleshooting

### Backend Deployment Failed

**Error: "Docker daemon is not running"**

```bash
# Start Docker Desktop
# Then try again:
./deploy-backend.sh
```

**Error: "gcloud: command not found"**

```bash
# Install Google Cloud SDK
# Then authenticate:
gcloud auth login
gcloud config set project get-estimates-pk
gcloud auth configure-docker

# Then try:
./deploy-backend.sh
```

**Error: "Permission denied"**

```bash
# Make script executable:
chmod +x deploy-backend.sh
./deploy-backend.sh
```

### Dashboard Deployment Failed

**Error: "vercel: command not found"**

```bash
# Install Vercel CLI:
npm install -g vercel

# Login:
vercel login

# Then try:
./deploy-dashboard.sh
```

**Error: "Build failed"**

```bash
# Clear cache and rebuild:
cd apps/dashboard
rm -rf .next
npm run build

# Then try deployment:
cd ..
./deploy-dashboard.sh
```

### Backend Not Connecting to Dashboard

**Check the URL in .env.local:**

```bash
cat apps/dashboard/.env.local | grep NEXT_PUBLIC_API_URL

# Should show your backend URL, like:
# NEXT_PUBLIC_API_URL=https://monitoring-backend-xxxxx.run.app
```

**If wrong, update it:**

```bash
nano apps/dashboard/.env.local
# Change NEXT_PUBLIC_API_URL to correct backend URL
# Save and redeploy dashboard
```

---

## 🎉 Success!

Once both deployments complete, you have:

```
✅ Backend running in production
✅ Dashboard running in production
✅ Both connected and working
✅ Ready for mobile integration
✅ Real-time error monitoring active
```

---

## 📍 Your Deployment URLs

Save these:

```
Backend API:  https://monitoring-backend-xxxxxxxx-us.a.run.app
Dashboard:    https://monitoring-bridge-xxxxx.vercel.app
```

---

## 🚀 Next Steps

After successful deployment:

### Option 1: Integrate Mobile SDK (OPTION B)
- Add SDK to homeowner app
- Add SDK to fabricator app
- Apps will send errors to your backend

### Option 2: Test with Real Data (OPTION C)
- Report test errors via API
- Verify dashboard updates
- Check email alerts

### Option 3: Full Production (OPTION D)
- Build and deploy mobile apps
- Monitor real user errors
- Setup custom domain

---

## 📞 Need Help?

### Check Deployment Status

```bash
# Backend logs
gcloud run logs read monitoring-backend --region us-central1

# Dashboard logs
vercel logs

# Dashboard build
vercel list
```

### Redeploy if Needed

```bash
# Backend
./deploy-backend.sh

# Dashboard
./deploy-dashboard.sh
```

---

**Deployment in progress... ⏳**

Let me know when you're ready to move to **Option B (Mobile Integration)** or if you need help! 🎯
