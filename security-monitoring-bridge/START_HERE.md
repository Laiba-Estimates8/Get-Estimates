# 🚀 START HERE - Option 1: Start Dev Servers

**Your local development environment setup guide.**

---

## ⚠️ Important Note

Node.js is **not installed in this cloud environment**, so you need to run the dev servers on **your local machine**.

All files are ready - you just need to follow the instructions below on your computer.

---

## 📥 Step 1: Get the Code

If you haven't already, clone the repository:

```bash
git clone https://github.com/Safikhirki/Get-Estimates.git
cd Get-Estimates/security-monitoring-bridge
```

---

## ✅ Step 2: Check Prerequisites

On your local machine, run:

```bash
# Check Node.js
node --version
# Should show: v18.x.x or higher

# Check npm
npm --version
# Should show: 9.x.x or higher
```

**Don't have Node.js?** Download from [nodejs.org](https://nodejs.org)

---

## 🚀 Step 3: Start Dev Servers

### Option A: Automatic (Using Script) - EASIEST ⭐

```bash
# From project root
chmod +x start-dev-servers.sh
./start-dev-servers.sh

# The script will automatically:
# 1. Install all dependencies for backend
# 2. Install all dependencies for dashboard
# 3. Start backend server (port 8080)
# 4. Start dashboard server (port 3000)
```

### Option B: Manual (Open 3 Terminals)

**Terminal 1: Backend**

```bash
cd apps/backend
npm install
npm run dev
```

**Terminal 2: Dashboard** (new terminal window)

```bash
cd apps/dashboard
npm install
npm run dev
```

**Terminal 3: Testing** (new terminal window - optional)

```bash
# Use this for testing APIs
cd /project/root
```

---

## 🌐 Step 4: Access the Applications

### Backend API
```
http://localhost:8080
```

Check health:
```bash
curl http://localhost:8080/health
```

### Dashboard
```
http://localhost:3000
```

You should see the real-time monitoring dashboard!

---

## ✅ Step 5: Verify Everything Works

### Test 1: Check Backend Health

```bash
curl http://localhost:8080/health

# Should return:
{
  "status": "ok",
  "timestamp": "2026-06-20T...",
  "services": {
    "firestore": "ok",
    "redis": "ok"
  }
}
```

### Test 2: Open Dashboard

Visit `http://localhost:3000` in your browser.

You should see:
- Dashboard title
- 6 stat cards showing 0 errors
- Empty charts
- Empty recent errors table

### Test 3: Send a Test Error

```bash
curl -X POST http://localhost:8080/api/v1/errors/report \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer monitoring-sdk-default-key-change-in-production" \
  -d '{
    "message": "Test error from local setup",
    "severity": "high",
    "errorType": "TestError",
    "stackTrace": "at testFunction\nat main"
  }'

# Should return success with error ID
```

### Test 4: See Error in Dashboard

1. Keep dashboard open: `http://localhost:3000`
2. Run the test error command above
3. Wait 30 seconds (dashboard auto-refreshes)
4. You should see:
   - `Total Errors: 1`
   - `Critical Errors: 1`
   - Error appears in "Recent Errors" table

---

## 📊 What You're Running

```
YOUR MACHINE
├── Backend API (Express.js + TypeScript)
│   └── Runs on: http://localhost:8080
│
├── Dashboard (Next.js + React)
│   └── Runs on: http://localhost:3000
│
└── Connects to cloud services:
    ├── Google Cloud (Firestore)
    ├── Supabase (PostgreSQL)
    └── Upstash (Redis)
```

---

## 🎯 What Happens Next

Once servers are running:

### Option A: Continue Testing Locally
- Send test errors
- Monitor in dashboard
- Explore the UI
- Check backend logs

### Option B: Deploy to Production
- Follow [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md)
- Deploy backend to Cloud Run
- Deploy dashboard to Vercel

### Option C: Integrate Mobile Apps
- Follow [MOBILE_INTEGRATION.md](./MOBILE_INTEGRATION.md)
- Add SDK to homeowner app
- Add SDK to fabricator app
- Test with real mobile apps

---

## 🐛 Troubleshooting

### "command not found: npm"
```bash
# Install Node.js: https://nodejs.org
node --version  # Verify after install
```

### "Port 8080 already in use"
```bash
# Find process
lsof -i :8080

# Kill it
kill -9 <PID>

# Try again
npm run dev
```

### "Cannot connect to backend from dashboard"
1. Verify backend is running: `curl localhost:8080/health`
2. Check backend URL in `apps/dashboard/.env.local`
3. Should be: `NEXT_PUBLIC_API_URL=http://localhost:8080`

### Errors not showing in dashboard
- Wait 30 seconds (dashboard refreshes)
- Check browser console for errors
- Verify error was posted successfully (check curl response)

**For more troubleshooting:** See [LOCAL_SETUP.md](./LOCAL_SETUP.md#-troubleshooting)

---

## 📋 Checklist

Before declaring success:

- [ ] Node.js 18+ installed
- [ ] npm 9+ installed
- [ ] Backend starts without errors
- [ ] Backend health check returns `{"status":"ok"}`
- [ ] Dashboard loads at `http://localhost:3000`
- [ ] Dashboard shows empty stats (0 errors)
- [ ] Test error posts successfully
- [ ] Error appears in dashboard within 30 seconds
- [ ] Both servers keep running without crashes

---

## 📚 Need More Info?

| Document | Purpose |
|----------|---------|
| [LOCAL_SETUP.md](./LOCAL_SETUP.md) | Detailed setup with troubleshooting |
| [QUICK_START.md](./QUICK_START.md) | 30-minute full setup guide |
| [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md) | Deploy to production |
| [MOBILE_INTEGRATION.md](./MOBILE_INTEGRATION.md) | Integrate mobile apps |
| [PRODUCTION_MONITORING.md](./PRODUCTION_MONITORING.md) | Monitor in production |

---

## 🎉 You're Ready!

Everything is built and ready to run on your local machine.

**Next Actions:**

1. **Install Node.js** if needed
2. **Clone the repository** if needed
3. **Run `./start-dev-servers.sh`** from project root
4. **Open `http://localhost:3000`** in your browser

That's it! The dev servers will start automatically.

---

## ⏰ Timeline

- **Installation**: 5 minutes
- **Starting servers**: 2 minutes (automatic)
- **Dashboard loading**: 1 minute
- **Testing error**: 1 minute

**Total: ~10 minutes to have everything running!**

---

**Start now!** 🚀

```bash
cd /path/to/security-monitoring-bridge
chmod +x start-dev-servers.sh
./start-dev-servers.sh
```

Then visit `http://localhost:3000` 🎉
