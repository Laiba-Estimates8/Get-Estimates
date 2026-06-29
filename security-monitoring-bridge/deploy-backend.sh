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

# Step 1: Install dependencies
echo "📦 Installing dependencies..."
npm install

# Step 2: Build TypeScript
echo "🔨 Building TypeScript..."
npm run build

# Step 3: Ensure gcloud is authenticated
echo "🔐 Checking Google Cloud auth..."
if ! "${GCLOUD_BIN}" auth list --filter=status:ACTIVE --format="value(account)" | grep -q .; then
  echo "❌ No active gcloud account found for CLOUDSDK_CONFIG=${CLOUDSDK_CONFIG}"
  echo "Run this first:"
  echo "  ${GCLOUD_BIN} auth login"
  echo "Then re-run ./deploy-backend.sh"
  exit 1
fi

# Step 4: Deploy to Cloud Run from source
echo "☁️  Deploying to Cloud Run..."
"${GCLOUD_BIN}" config set project "${PROJECT_ID}" >/dev/null
"${GCLOUD_BIN}" run deploy $SERVICE_NAME \
  --source . \
  --region $REGION \
  --allow-unauthenticated \
  --service-account "${SERVICE_ACCOUNT}" \
  --set-env-vars="GCP_PROJECT_ID=${PROJECT_ID},NODE_ENV=production" \
  --memory 512Mi \
  --cpu 1 \
  --timeout 300 \
  --project $PROJECT_ID

# Step 5: Get service URL
echo ""
echo "✅ Backend deployment complete!"
SERVICE_URL=$("${GCLOUD_BIN}" run services describe $SERVICE_NAME --region $REGION --format 'value(status.url)' --project $PROJECT_ID)
echo "📍 Backend URL: $SERVICE_URL"
echo ""
echo "Next steps:"
echo "1. Update NEXT_PUBLIC_API_URL in apps/dashboard/.env.local"
echo "2. Run: npm run deploy-dashboard"
echo ""
