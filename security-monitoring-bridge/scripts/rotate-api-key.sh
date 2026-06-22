#!/bin/bash
# Rotate the monitoring SDK API key in Cloud Run + Vercel
# Usage: ./scripts/rotate-api-key.sh

set -euo pipefail

CLOUD_RUN_SERVICE="monitoring-backend"
CLOUD_RUN_REGION="us-central1"
VERCEL_PROJECT_NAME="dashboard"

echo "============================================================"
echo "  Get Estimates — API Key Rotation"
echo "============================================================"

# 1. Generate new cryptographically secure key
NEW_KEY=$(openssl rand -hex 32)
echo ""
echo "✅ Generated new API key: ${NEW_KEY:0:8}...${NEW_KEY: -8}"
echo ""

# 2. Update Cloud Run (backend)
echo "📦 Updating Cloud Run environment variable..."
gcloud run services update "$CLOUD_RUN_SERVICE" \
  --region="$CLOUD_RUN_REGION" \
  --set-env-vars="MONITORING_SDK_API_KEY=$NEW_KEY" \
  --quiet

echo "✅ Cloud Run updated"

# 3. Update Vercel dashboard env (optional — dashboard reads public API_URL, not the key)
echo ""
echo "⚠️  ACTION REQUIRED: Update mobile apps with new API key"
echo ""
echo "  In both Flutter apps (homeowner + fabricator), find:"
echo "    ErrorMonitoringSDK.initialize("
echo "      apiKey: '<old-key>',"
echo "  "
echo "  Replace with:"
echo "    ErrorMonitoringSDK.initialize("
echo "      apiKey: '$NEW_KEY',"
echo ""

# 4. Save key to local .env.production (gitignored)
ENV_FILE="$(dirname "$0")/../apps/backend/.env.production"
if [[ -f "$ENV_FILE" ]]; then
  # Replace existing key
  sed -i.bak "s/^MONITORING_SDK_API_KEY=.*/MONITORING_SDK_API_KEY=$NEW_KEY/" "$ENV_FILE"
  echo "✅ Updated $ENV_FILE"
else
  echo "MONITORING_SDK_API_KEY=$NEW_KEY" >> "$ENV_FILE"
  echo "✅ Created $ENV_FILE"
fi

echo ""
echo "============================================================"
echo "  Key rotation complete. Old key is now invalid."
echo "  Deploy updated apps before the old key stops working!"
echo "============================================================"
