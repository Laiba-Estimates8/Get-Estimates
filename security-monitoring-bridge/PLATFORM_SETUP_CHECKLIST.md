# Platform Setup Checklist

**Status:** Ready to Setup  
**Estimated Time:** 2-3 hours (mostly sign-ups and configuration)

---

## 📋 Overview

You need to set up 8 platforms. I'll guide you through each one step-by-step.

**Already Have:**
- ✅ CloudFlare account (free tier)
- ✅ GitHub account

**Need to Set Up:**
1. Google Cloud Project (GCP)
2. Firebase Project
3. Supabase (PostgreSQL)
4. Upstash (Redis)
5. SendGrid (Email)
6. Vercel (Frontend hosting)
7. GitHub Secrets (for CI/CD)
8. Environment Variables

---

## 1️⃣ GOOGLE CLOUD PROJECT SETUP

### Step 1a: Create GCP Project
```
Go to: https://console.cloud.google.com
1. Click "Select a project" → "New Project"
2. Name: "get-estimates-monitoring"
3. Click "CREATE"
4. Wait for project creation (1-2 min)
5. Copy Project ID (shows in header)
```

**Save:** `GCP_PROJECT_ID` (you'll need it)

### Step 1b: Enable Required APIs
```
1. Go to: https://console.cloud.google.com/apis/dashboard
2. Click "ENABLE APIS AND SERVICES"
3. Search for each and enable:
   - Cloud Run API
   - Artifact Registry API
   - Cloud Functions API
   - Cloud Scheduler API
   - Secret Manager API
   - Cloud Logging API
   - Cloud Monitoring API
```

**Time:** 2-3 minutes per API

### Step 1c: Create Service Account
```
1. Go to: IAM & Admin → Service Accounts
2. Click "CREATE SERVICE ACCOUNT"
3. Name: "monitoring-backend"
4. Description: "Service account for monitoring bridge"
5. Click "CREATE AND CONTINUE"
6. Grant roles:
   - Cloud Run Service
   - Cloud Functions Developer
   - Secret Manager Secret Accessor
7. Click "CONTINUE" → "DONE"
```

### Step 1d: Create & Download Service Account Key
```
1. Go to: Service Accounts
2. Click on "monitoring-backend"
3. Go to "KEYS" tab
4. Click "ADD KEY" → "Create new key"
5. Format: JSON
6. Click "CREATE"
7. Save the JSON file securely: `gcp-service-account-key.json`
```

**⚠️ Important:** Keep this file secure - don't commit to git!

### Step 1e: Create Artifact Registry
```
1. Go to: Artifact Registry
2. Click "CREATE REPOSITORY"
3. Name: "monitoring-backend"
4. Format: Docker
5. Location: us-central1
6. Click "CREATE"
```

---

## 2️⃣ FIREBASE PROJECT SETUP

### Step 2a: Create Firebase Project
```
Go to: https://console.firebase.google.com
1. Click "Add project"
2. Project name: "get-estimates-monitoring"
3. Analytics: (optional)
4. Click "CREATE PROJECT"
5. Wait for creation (2-3 min)
```

### Step 2b: Link to GCP Project
```
1. In Firebase console, go to Project Settings
2. Click "GCP Resource Location"
3. Select: "us-central1"
4. Click "DONE"
```

### Step 2c: Enable Firestore
```
1. Go to: Build → Firestore Database
2. Click "Create Database"
3. Location: us-central1
4. Start in: Production mode
5. Click "CREATE"
6. Wait for creation (1-2 min)
```

### Step 2d: Enable Authentication
```
1. Go to: Build → Authentication
2. Click "Get started"
3. Enable providers:
   ✅ Email/Password
   ✅ Google
   ✅ (Optional) Apple, Phone
```

### Step 2e: Get Firebase Config
```
1. Go to: Project Settings (gear icon)
2. Scroll to "Your apps"
3. Click "</>" (Web app)
4. Register app: "monitoring-dashboard"
5. Copy the config object (looks like):
   {
     apiKey: "...",
     authDomain: "...",
     projectId: "...",
     ...
   }
```

**Save:** Firebase config (you'll need it for .env files)

---

## 3️⃣ SUPABASE SETUP (PostgreSQL)

### Step 3a: Create Account & Project
```
Go to: https://supabase.com
1. Sign up (free tier)
2. Create organization (optional)
3. Create new project:
   - Project name: "get-estimates-monitoring"
   - Database password: (save securely!)
   - Region: us-east-1
4. Click "Create new project"
5. Wait for database (3-5 min)
```

### Step 3b: Get Connection String
```
1. Go to: Project Settings → Database
2. Copy connection string:
   postgres://user:password@host:5432/postgres
   OR
   Use the "URI" format
```

**Save:** `SUPABASE_URL` and `SUPABASE_KEY`

### Step 3c: Create Service Role Key
```
1. Go to: Project Settings → API
2. Copy "Service Role" API key (long key starting with "eyJ...")
```

**Save:** `SUPABASE_SERVICE_ROLE`

---

## 4️⃣ UPSTASH REDIS SETUP

### Step 4a: Create Redis Database
```
Go to: https://upstash.com
1. Sign up (free tier)
2. Click "Create database"
3. Name: "monitoring-cache"
4. Type: Serverless
5. Region: us-east-1
6. Click "Create"
7. Wait for database (1 min)
```

### Step 4b: Get Connection Details
```
1. Go to your database
2. Copy "Redis URL (TLS)"
   (format: redis://:password@host:port)
```

**Save:** `REDIS_URL`

---

## 5️⃣ SENDGRID SETUP (Email)

### Step 5a: Create Account
```
Go to: https://sendgrid.com
1. Sign up (free tier)
2. Verify email
3. Complete account setup
```

### Step 5b: Verify Sender Email
```
1. Go to: Settings → Sender Authentication
2. Verify email: "monitoring@getestimates.pk"
   OR use your own email for testing
3. Click "Create"
4. Verify in your email (click link)
```

### Step 5c: Create API Key
```
1. Go to: Settings → API Keys
2. Click "Create API Key"
3. Name: "monitoring-bridge"
4. Permissions: "Restricted Access"
5. Select: "Mail Send"
6. Click "Create & View"
7. Copy API key
```

**Save:** `SENDGRID_API_KEY`

---

## 6️⃣ VERCEL SETUP (Frontend Hosting)

### Step 6a: Connect GitHub
```
Go to: https://vercel.com
1. Sign up / Login
2. Click "Continue with GitHub"
3. Authorize Vercel
```

### Step 6b: Add Custom Domain
```
1. Go to: Project Settings → Domains
2. Click "Add Domain"
3. Enter: "monitoring.getestimates.pk"
4. Click "Add"
5. Update DNS (CloudFlare):
   - Type: CNAME
   - Name: monitoring
   - Value: cname.vercel-dns.com
```

---

## 7️⃣ GITHUB SECRETS SETUP

### Step 7a: Create GitHub Secrets
```
Go to: Your GitHub repo → Settings → Secrets and variables → Actions

Create these secrets:
1. GCP_PROJECT_ID = (from Step 1a)
2. GCP_SERVICE_ACCOUNT_KEY = (contents of JSON from Step 1d)
3. FIREBASE_API_KEY = (from Step 2e)
4. SUPABASE_URL = (from Step 3b)
5. SUPABASE_KEY = (from Step 3b)
6. SENDGRID_API_KEY = (from Step 5c)
7. REDIS_URL = (from Step 4b)
```

---

## 8️⃣ ENVIRONMENT VARIABLES SETUP

### Step 8a: Create Backend .env.local
```bash
cd security-monitoring-bridge/apps/backend
cp .env.example .env.local
```

Edit `.env.local`:
```
NODE_ENV=development
PORT=8080
LOG_LEVEL=info

GCP_PROJECT_ID=get-estimates-monitoring
GCP_REGION=us-central1

FIREBASE_PROJECT_ID=get-estimates-monitoring
FIREBASE_API_KEY=(from Step 2e)
FIREBASE_AUTH_DOMAIN=get-estimates-monitoring.firebaseapp.com
FIREBASE_DATABASE_URL=https://get-estimates-monitoring.firebaseio.com
FIREBASE_STORAGE_BUCKET=get-estimates-monitoring.appspot.com
FIREBASE_MESSAGING_SENDER_ID=(from Step 2e)
FIREBASE_APP_ID=(from Step 2e)

SUPABASE_URL=(from Step 3b)
SUPABASE_KEY=(from Step 3b)
SUPABASE_SERVICE_ROLE=(from Step 3c)

REDIS_URL=(from Step 4b)

SENDGRID_API_KEY=(from Step 5c)
SENDGRID_FROM_EMAIL=monitoring@getestimates.pk

ALLOWED_ORIGINS=http://localhost:3000,https://monitoring.getestimates.pk
```

### Step 8b: Create Dashboard .env.local
```bash
cd apps/dashboard
cp .env.example .env.local
```

Edit `.env.local`:
```
NEXT_PUBLIC_FIREBASE_API_KEY=(from Step 2e)
NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN=get-estimates-monitoring.firebaseapp.com
NEXT_PUBLIC_FIREBASE_PROJECT_ID=get-estimates-monitoring
NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET=get-estimates-monitoring.appspot.com
NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID=(from Step 2e)
NEXT_PUBLIC_FIREBASE_APP_ID=(from Step 2e)

NEXT_PUBLIC_API_URL=https://monitoring-api.getestimates.pk
NEXT_PUBLIC_SUPABASE_URL=(from Step 3b)
NEXT_PUBLIC_SUPABASE_KEY=(from Step 3b)
```

---

## ✅ VERIFICATION CHECKLIST

After all platforms are set up:

```
GOOGLE CLOUD:
☐ GCP project created
☐ APIs enabled (8 APIs)
☐ Service account created
☐ Service account key downloaded
☐ Artifact Registry created
☐ GCP_PROJECT_ID saved

FIREBASE:
☐ Firebase project created
☐ Linked to GCP project
☐ Firestore enabled
☐ Authentication enabled
☐ Firebase config saved

SUPABASE:
☐ PostgreSQL database created
☐ Connection string obtained
☐ Service role key obtained
☐ SUPABASE_URL saved
☐ SUPABASE_KEY saved

UPSTASH:
☐ Redis database created
☐ Connection URL obtained
☐ REDIS_URL saved

SENDGRID:
☐ Account created
☐ Sender verified
☐ API key created
☐ SENDGRID_API_KEY saved

VERCEL:
☐ Account created
☐ GitHub connected
☐ monitoring.getestimates.pk domain added
☐ DNS updated (CloudFlare)

GITHUB:
☐ All 7 secrets added
☐ Secrets are secure

ENVIRONMENT:
☐ Backend .env.local created
☐ All variables filled
☐ Dashboard .env.local created
☐ All variables filled
☐ .env.local files NOT committed to git
```

---

## 🚀 What's Next?

After completing all platform setups:

1. ✅ Review & Verify - COMPLETE
2. ✅ Platform Setup - IN PROGRESS
3. ⏳ Phase 1b: Mobile SDK - AFTER PLATFORM SETUP

**Total Time Required:** 2-3 hours  
**Difficulty:** Easy (mostly clicking and copying)

---

## 📞 If You Get Stuck

**GCP Issues:**
- Make sure billing is enabled
- Check APIs are fully enabled (wait 5 min if just enabled)

**Firebase Issues:**
- Refresh page if settings don't load
- Use same GCP project ID

**Supabase Issues:**
- Database creation takes 3-5 minutes
- Save password immediately - can't recover

**SendGrid Issues:**
- Check spam folder for verification email
- Use personal email if domain not verified yet

**Vercel Issues:**
- May take 10 min for DNS to propagate
- Use cname.vercel-dns.com (not IP address)

---

**Ready to start platform setup? Say "Starting Platform Setup" and I'll guide you through each step!**

