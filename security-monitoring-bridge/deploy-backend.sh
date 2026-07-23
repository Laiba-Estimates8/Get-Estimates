#!/bin/bash
set -e

echo "🚀 Deploying Backend to Cloud Run..."
echo ""

# Configuration
PROJECT_ID="get-estimates-pk"
SERVICE_NAME="monitoring-backend"
REGION="us-central1"
SERVICE_ACCOUNT="monitoring-backend@get-estimates-pk.iam.gserviceaccount.com"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GCLOUD_CONFIG_DIR="${SCRIPT_DIR}/.gcloud"
ENV_FILE="${SCRIPT_DIR}/apps/backend/.env.local"

mkdir -p "${GCLOUD_CONFIG_DIR}"
export CLOUDSDK_CONFIG="${GCLOUD_CONFIG_DIR}"

if command -v gcloud >/dev/null 2>&1; then
  GCLOUD_BIN="$(command -v gcloud)"
elif [ -x /opt/homebrew/bin/gcloud ]; then
  GCLOUD_BIN="/opt/homebrew/bin/gcloud"
else
  echo "❌ gcloud CLI not found."
  echo "Install it with: /opt/homebrew/bin/brew install --cask google-cloud-sdk"
  exit 1
fi

cd apps/backend

if [ -f "${ENV_FILE}" ]; then
  echo "🔧 Loading backend env from ${ENV_FILE}"
  set -a
  # shellcheck disable=SC1090
  source "${ENV_FILE}"
  set +a
fi

REDIS_URL="${REDIS_URL:-${UPSTASH_REDIS_URL:-}}"
SUPABASE_KEY="${SUPABASE_KEY:-${SUPABASE_SERVICE_ROLE:-}}"
DEPLOY_NODE_ENV="${NODE_ENV:-production}"
export REDIS_URL SUPABASE_KEY DEPLOY_NODE_ENV PROJECT_ID

required_vars=(
  "MONITORING_SDK_API_KEY"
  "MONITORING_DASHBOARD_API_KEY"
  "ALLOWED_ORIGINS"
)

missing_vars=()
for var_name in "${required_vars[@]}"; do
  if [ -z "${!var_name}" ]; then
    missing_vars+=("${var_name}")
  fi
done

if [ ${#missing_vars[@]} -gt 0 ]; then
  echo "❌ Missing required backend env vars:"
  printf ' - %s\n' "${missing_vars[@]}"
  echo ""
  echo "Set them in your shell or apps/backend/.env.local before deploy."
  exit 1
fi

ENV_VARS_FILE="$(mktemp)"
BUILD_SOURCE_DIR="$(mktemp -d)"
trap 'rm -rf "${ENV_VARS_FILE}" "${BUILD_SOURCE_DIR}"' EXIT
python3 - <<'PY' > "${ENV_VARS_FILE}"
import json
import os

env = {
    "GCP_PROJECT_ID": os.environ.get("PROJECT_ID", "get-estimates-pk"),
    "NODE_ENV": os.environ.get("DEPLOY_NODE_ENV", "production"),
    "MONITORING_SDK_API_KEY": os.environ["MONITORING_SDK_API_KEY"],
    "MONITORING_DASHBOARD_API_KEY": os.environ["MONITORING_DASHBOARD_API_KEY"],
    "ALLOWED_ORIGINS": os.environ["ALLOWED_ORIGINS"],
    "REDIS_URL": os.environ.get("REDIS_URL", ""),
    "SUPABASE_URL": os.environ.get("SUPABASE_URL", ""),
    "SUPABASE_KEY": os.environ.get("SUPABASE_KEY", ""),
    "GMAIL_USER": os.environ.get("GMAIL_USER", ""),
    "GMAIL_APP_PASSWORD": os.environ.get("GMAIL_APP_PASSWORD", ""),
    "SMTP_HOST": os.environ.get("SMTP_HOST", "smtp.gmail.com"),
    "SMTP_PORT": os.environ.get("SMTP_PORT", "587"),
}

for key, value in env.items():
    print(f"{key}: {json.dumps(value)}")
PY

# Step 1: Install dependencies
echo "📦 Installing dependencies..."
NODE_ENV=development npm ci --include=dev

# Step 2: Build TypeScript
echo "🔨 Building TypeScript..."
NODE_ENV=development npm run build

# Step 3: Prepare a minimal buildpacks source tree.
# The Dockerfile image currently fails Cloud Run startup checks, while the
# buildpacks path has been verified against the same source and runtime env.
echo "📁 Preparing Cloud Run source package..."
cp package.json package-lock.json tsconfig.json "${BUILD_SOURCE_DIR}/"
cp -R src "${BUILD_SOURCE_DIR}/src"
cat > "${BUILD_SOURCE_DIR}/.gcloudignore" <<'EOF'
node_modules
dist
coverage
.env
.env.*
Dockerfile
EOF

# Step 4: Ensure gcloud is authenticated
echo "🔐 Checking Google Cloud auth..."
if ! "${GCLOUD_BIN}" auth list --filter=status:ACTIVE --format="value(account)" | grep -q .; then
  echo "❌ No active gcloud account found for CLOUDSDK_CONFIG=${CLOUDSDK_CONFIG}"
  echo "Run this first:"
  echo "  ${GCLOUD_BIN} auth login"
  echo "Then re-run ./deploy-backend.sh"
  exit 1
fi

# Step 5: Deploy to Cloud Run from source
echo "☁️  Deploying to Cloud Run..."
"${GCLOUD_BIN}" config set project "${PROJECT_ID}" >/dev/null
cd "${BUILD_SOURCE_DIR}"
"${GCLOUD_BIN}" run deploy $SERVICE_NAME \
  --source . \
  --region $REGION \
  --allow-unauthenticated \
  --service-account "${SERVICE_ACCOUNT}" \
  --env-vars-file="${ENV_VARS_FILE}" \
  --startup-probe="tcpSocket.port=8080,initialDelaySeconds=5,periodSeconds=10,timeoutSeconds=5,failureThreshold=24" \
  --memory 512Mi \
  --cpu 1 \
  --timeout 300 \
  --project $PROJECT_ID

# Step 6: Get service URL
echo ""
echo "✅ Backend deployment complete!"
SERVICE_URL=$("${GCLOUD_BIN}" run services describe $SERVICE_NAME --region $REGION --format 'value(status.url)' --project $PROJECT_ID)
echo "📍 Backend URL: $SERVICE_URL"
echo ""
echo "Next steps:"
echo "1. Set MONITORING_BACKEND_URL and NEXT_PUBLIC_API_URL to $SERVICE_URL in Vercel"
echo "2. Run: npm run deploy-dashboard"
echo ""
