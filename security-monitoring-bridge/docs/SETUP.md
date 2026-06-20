# Setup Guide - Security & Monitoring Bridge

Complete setup instructions for the Security & Monitoring Bridge system.

---

## 📋 Prerequisites

- **Node.js:** v18 or higher
- **npm:** v9 or higher
- **Docker:** Latest version
- **Google Cloud SDK:** Latest
- **Firebase CLI:** Latest (`npm install -g firebase-tools`)
- **Flutter SDK:** Latest (for mobile SDK)
- **Git:** For version control

---

## 🔧 Step-by-Step Setup

### Step 1: Google Cloud Project Setup

1. **Create GCP Project**
   ```bash
   gcloud projects create get-estimates-monitoring --name="Get Estimates Monitoring"
   gcloud config set project get-estimates-monitoring
   ```

2. **Enable Required APIs**
   ```bash
   gcloud services enable \
     compute.googleapis.com \
     run.googleapis.com \
     artifactregistry.googleapis.com \
     cloudfunctions.googleapis.com \
     cloudscheduler.googleapis.com \
     secretmanager.googleapis.com \
     logging.googleapis.com \
     monitoring.googleapis.com
   ```

3. **Create Artifact Registry**
   ```bash
   gcloud artifacts repositories create monitoring-backend \
     --repository-format=docker \
     --location=us-central1 \
     --description="Docker images for monitoring bridge"
   ```

### Step 2: Firebase Project Setup

1. **Create Firebase Project**
   - Go to [Firebase Console](https://console.firebase.google.com)
   - Click "Add project"
   - Name: `get-estimates-monitoring`
   - Link to GCP project created above
   - Enable Analytics (optional)

2. **Enable Services**
   - Firestore Database (Datastore mode)
   - Cloud Functions
   - Authentication
   - Storage (for backups)
   - Hosting

3. **Configure Firestore**
   - Location: `us-central1`
   - Start in production mode
   - Deploy security rules (provided in infrastructure/)

4. **Configure Authentication**
   - Enable Email/Password authentication
   - Enable Google Sign-In

### Step 3: Create Supabase Project

1. **Sign up at [Supabase](https://supabase.com)**

2. **Create new project**
   - Project name: `get-estimates-monitoring`
   - Region: `us-east-1` (closest to your location)
   - Database password: (save securely)

3. **Get connection string**
   - Go to project settings → Database
   - Copy PostgreSQL connection string
   - Save for environment variables

### Step 4: Create Upstash Redis

1. **Sign up at [Upstash](https://upstash.com)**

2. **Create Redis database**
   - Name: `monitoring-cache`
   - Region: `us-east-1`
   - Type: Serverless

3. **Get connection details**
   - Copy Redis URL
   - Save for environment variables

### Step 5: Create SendGrid Account

1. **Sign up at [SendGrid](https://sendgrid.com)**

2. **Verify sender identity**
   - Add email: `monitoring@getestimates.pk`
   - Verify domain (optional but recommended)

3. **Create API key**
   - Settings → API Keys → Create API Key
   - Name: `monitoring-bridge`
   - Permissions: Mail Send
   - Copy API key

### Step 6: Set Up Vercel

1. **Sign up at [Vercel](https://vercel.com)**

2. **Connect GitHub account**
   - Settings → Connected Apps
   - Authorize GitHub

3. **Add custom domain**
   - Domains → Add → `monitoring.getestimates.pk`
   - Update DNS records (shown by Vercel)

### Step 7: Configure CloudFlare DNS

1. **Log in to CloudFlare**

2. **Add DNS record for subdomain**
   ```
   Name: monitoring
   Type: CNAME
   Content: cname.vercel-dns.com
   TTL: Auto
   Proxy: Enabled (Orange cloud)
   ```

3. **Update SSL/TLS**
   - SSL/TLS → Full (strict)
   - Auto HTTPS Redirect: ON

### Step 8: Set Up GitHub Repository

1. **Create repository**
   ```bash
   cd /Users/safiullah/Get-Estimates
   git init security-monitoring-bridge
   cd security-monitoring-bridge
   git config user.email "your-email@getestimates.pk"
   git config user.name "Your Name"
   ```

2. **Create .gitignore**
   ```bash
   cat > .gitignore << 'EOF'
   node_modules/
   .env.local
   .env.*.local
   build/
   dist/
   .DS_Store
   .firebase/
   .env
   *.log
   EOF
   ```

3. **Initial commit**
   ```bash
   git add .
   git commit -m "Initial project structure"
   ```

4. **Push to GitHub** (if using)
   ```bash
   git remote add origin https://github.com/your-org/security-monitoring-bridge.git
   git branch -M main
   git push -u origin main
   ```

---

## 🔑 Environment Variables Setup

### Backend (.env.local)

```bash
# Google Cloud
GCP_PROJECT_ID=get-estimates-monitoring
GCP_REGION=us-central1

# Firebase
FIREBASE_PROJECT_ID=get-estimates-monitoring
FIREBASE_API_KEY=<get-from-firebase-console>
FIREBASE_AUTH_DOMAIN=get-estimates-monitoring.firebaseapp.com
FIREBASE_DATABASE_URL=https://get-estimates-monitoring.firebaseio.com
FIREBASE_STORAGE_BUCKET=get-estimates-monitoring.appspot.com
FIREBASE_MESSAGING_SENDER_ID=<get-from-firebase>
FIREBASE_APP_ID=<get-from-firebase>

# Supabase
SUPABASE_URL=https://xxxx.supabase.co
SUPABASE_KEY=<get-from-supabase>
SUPABASE_SERVICE_ROLE=<service-role-key>

# Upstash Redis
REDIS_URL=https://:password@host:port

# SendGrid
SENDGRID_API_KEY=<your-api-key>
SENDGRID_FROM_EMAIL=monitoring@getestimates.pk

# Environment
NODE_ENV=production
PORT=8080
LOG_LEVEL=info
```

### Dashboard (.env.local)

```bash
# Firebase
NEXT_PUBLIC_FIREBASE_API_KEY=<same-as-backend>
NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN=get-estimates-monitoring.firebaseapp.com
NEXT_PUBLIC_FIREBASE_PROJECT_ID=get-estimates-monitoring
NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET=get-estimates-monitoring.appspot.com
NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID=<same-as-backend>
NEXT_PUBLIC_FIREBASE_APP_ID=<same-as-backend>

# Backend API
NEXT_PUBLIC_API_URL=https://monitoring-api.getestimates.pk

# Supabase
NEXT_PUBLIC_SUPABASE_URL=https://xxxx.supabase.co
NEXT_PUBLIC_SUPABASE_KEY=<public-key>

# Environment
NODE_ENV=production
NEXT_PUBLIC_ENVIRONMENT=production
```

---

## 🚀 Local Development Setup

### 1. Install Dependencies

```bash
# Backend
cd apps/backend
npm install

# Dashboard
cd ../dashboard
npm install

# Cloud Functions
cd ../../functions
npm install

# Mobile SDK
cd ../apps/mobile-sdk
flutter pub get
```

### 2. Start Firebase Emulator (Optional)

```bash
firebase emulators:start --project=get-estimates-monitoring
```

### 3. Run Backend Locally

```bash
cd apps/backend
npm run dev
# Server runs on http://localhost:8080
```

### 4. Run Dashboard Locally

```bash
cd apps/dashboard
npm run dev
# Dashboard runs on http://localhost:3000
```

### 5. Test Mobile SDK

```bash
cd apps/mobile-sdk
flutter test
```

---

## 🔐 Secrets Management

### Store Secrets in Google Cloud Secret Manager

```bash
# Create secrets
echo -n "<your-sendgrid-key>" | gcloud secrets create sendgrid-api-key --data-file=-
echo -n "<your-supabase-key>" | gcloud secrets create supabase-key --data-file=-
echo -n "<your-redis-url>" | gcloud secrets create redis-url --data-file=-

# Grant Cloud Run access to secrets
gcloud projects get-iam-policy get-estimates-monitoring

# Add Cloud Run service account
gcloud projects add-iam-policy-binding get-estimates-monitoring \
  --member=serviceAccount:cloud-run@get-estimates-monitoring.iam.gserviceaccount.com \
  --role=roles/secretmanager.secretAccessor
```

### Reference in Cloud Run

In Dockerfile or deployment config:
```yaml
env:
  - name: SENDGRID_API_KEY
    valueFrom:
      secretKeyRef:
        name: sendgrid-api-key
        key: latest
```

---

## ✅ Verification Checklist

After setup, verify everything works:

- [ ] GCP project created and APIs enabled
- [ ] Firebase project linked
- [ ] Firestore database accessible
- [ ] Supabase PostgreSQL connected
- [ ] Upstash Redis connected
- [ ] SendGrid API key working
- [ ] Vercel project created
- [ ] CloudFlare DNS updated
- [ ] GitHub repository initialized
- [ ] Environment variables set
- [ ] Backend runs locally (`npm run dev`)
- [ ] Dashboard runs locally (`npm run dev`)
- [ ] Mobile SDK tests pass
- [ ] Cloud Functions deploy successfully

---

## 🐛 Troubleshooting

### GCP Authentication Issues
```bash
# Login to GCP
gcloud auth login

# Set default project
gcloud config set project get-estimates-monitoring
```

### Firebase CLI Issues
```bash
# Login to Firebase
firebase login

# Initialize Firebase
firebase init
```

### Port Already in Use
```bash
# Backend (port 8080)
lsof -i :8080
kill -9 <PID>

# Dashboard (port 3000)
lsof -i :3000
kill -9 <PID>
```

### Database Connection Issues
```bash
# Test Supabase connection
psql <connection-string>

# Test Redis connection
redis-cli -u <redis-url> ping
```

---

## 📞 Support

If you encounter issues:

1. Check relevant logs:
   ```bash
   # Cloud Logging
   gcloud logging read "resource.type=cloud_run_revision" --limit 50

   # Firebase Logs
   firebase functions:log
   ```

2. Review the documentation files
3. Check GitHub issues
4. Contact the development team

---

**Setup Complete!** 🎉

Next step: See [ARCHITECTURE.md](./ARCHITECTURE.md) for system architecture details.
