# ✅ Pre-Deployment Checklist

Before deploying, verify you have everything:

## 1️⃣ Check Node.js

```bash
node --version
# Should output: v18.x.x or higher
```

❌ **If not installed:** https://nodejs.org

---

## 2️⃣ Check npm

```bash
npm --version
# Should output: 9.x.x or higher
```

❌ **If not installed:** Comes with Node.js

---

## 3️⃣ Check Docker

```bash
docker --version
# Should output: Docker version xx.x.x, build xxxxx

docker run hello-world
# Should complete successfully
```

❌ **If not installed:** https://docker.com/products/docker-desktop

**If Docker not running:**
- Open Docker Desktop app
- Wait for it to start
- Then run: `docker run hello-world`

---

## 4️⃣ Check Google Cloud CLI

```bash
gcloud --version
# Should output: Google Cloud SDK x.x.x

gcloud auth list
# Should show your authenticated account
```

❌ **If not installed:**

```bash
# macOS with Homebrew
brew install --cask google-cloud-sdk

# Or download from:
https://cloud.google.com/sdk/docs/install
```

**If not authenticated:**

```bash
gcloud auth login
gcloud config set project get-estimates-pk
gcloud auth configure-docker
```

---

## 5️⃣ Check Vercel CLI

```bash
vercel --version
# Should output: Vercel CLI x.x.x

vercel whoami
# Should show your Vercel username
```

❌ **If not installed:**

```bash
npm install -g vercel
```

**If not authenticated:**

```bash
vercel login
# Follow the browser-based login flow
```

---

## ✅ All Prerequisites Met?

If you checked all 5 and got positive results, you're ready!

```
✅ Node.js 18+
✅ npm 9+
✅ Docker installed & running
✅ gcloud authenticated
✅ vercel authenticated

→ Ready to deploy!
```

---

## If Something Failed

### Docker Issues

```bash
# Start Docker Desktop app first
# Then try:
docker run hello-world

# If still failing:
docker ps  # Check if Docker is running
```

### Google Cloud Issues

```bash
# Install gcloud
brew install --cask google-cloud-sdk

# Or see: https://cloud.google.com/sdk/docs/install

# Authenticate
gcloud auth login
gcloud config set project get-estimates-pk
gcloud auth configure-docker
```

### Vercel Issues

```bash
# Install Vercel CLI
npm install -g vercel

# Login
vercel login

# Verify
vercel whoami
```

---

## Ready?

Once all checks pass ✅, proceed to:

**STEP 1: Deploy Backend to Cloud Run**

```bash
cd /path/to/Get-Estimates/security-monitoring-bridge
chmod +x deploy-backend.sh
./deploy-backend.sh
```

---

**Still having issues?** Let me know the error and I'll help!
