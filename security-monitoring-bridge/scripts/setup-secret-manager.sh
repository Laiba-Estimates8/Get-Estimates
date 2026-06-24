#!/bin/bash
# Migrate backend environment variables to Google Secret Manager
# Usage: ./scripts/setup-secret-manager.sh <GCP_PROJECT_ID>

set -euo pipefail

PROJECT_ID="${1:-}"
CLOUD_RUN_SERVICE="monitoring-backend"
REGION="us-central1"
SA_NAME="monitoring-backend-sa"

if [[ -z "$PROJECT_ID" ]]; then
  echo "Usage: $0 <GCP_PROJECT_ID>"
  echo "Example: $0 my-project-123"
  exit 1
fi

echo "============================================================"
echo "  Get Estimates — Google Secret Manager Setup"
echo "  Project: $PROJECT_ID"
echo "============================================================"
echo ""

# 1. Enable Secret Manager API
echo "🔧 Enabling Secret Manager API..."
gcloud services enable secretmanager.googleapis.com --project="$PROJECT_ID"
echo "✅ Secret Manager API enabled"
echo ""

# 2. Create service account if not exists
echo "👤 Setting up service account..."
if ! gcloud iam service-accounts describe "${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
     --project="$PROJECT_ID" &>/dev/null; then
  gcloud iam service-accounts create "$SA_NAME" \
    --display-name="Monitoring Backend Service Account" \
    --project="$PROJECT_ID"
  echo "✅ Service account created"
else
  echo "✅ Service account already exists"
fi

# 3. Grant Secret Accessor role to service account
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/secretmanager.secretAccessor" \
  --quiet
echo "✅ Secret Accessor role granted"
echo ""

# 4. Create secrets (values must be set separately — never commit secrets!)
create_secret() {
  local NAME="$1"
  local DESCRIPTION="$2"
  echo "  📝 Creating secret: $NAME"
  if ! gcloud secrets describe "$NAME" --project="$PROJECT_ID" &>/dev/null; then
    gcloud secrets create "$NAME" \
      --replication-policy="automatic" \
      --project="$PROJECT_ID" \
      --labels="app=monitoring-backend"
    echo "     ↳ Created. Set value with:"
    echo "       echo -n 'YOUR_VALUE' | gcloud secrets versions add $NAME --data-file=- --project=$PROJECT_ID"
  else
    echo "     ↳ Already exists, skipping"
  fi
}

echo "🔐 Creating secrets..."
create_secret "monitoring-sdk-api-key"       "SDK auth key for mobile apps"
create_secret "firebase-service-account"     "Firebase Admin SDK JSON"
create_secret "redis-url"                    "Upstash Redis connection URL"
create_secret "sendgrid-api-key"             "SendGrid email alerts"
echo ""

# 5. Update Cloud Run to use Secret Manager
echo "📦 Updating Cloud Run to use Secret Manager..."
gcloud run services update "$CLOUD_RUN_SERVICE" \
  --region="$REGION" \
  --project="$PROJECT_ID" \
  --service-account="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --set-secrets="MONITORING_SDK_API_KEY=monitoring-sdk-api-key:latest,REDIS_URL=redis-url:latest" \
  --quiet
echo "✅ Cloud Run updated to pull secrets from Secret Manager"
echo ""

echo "============================================================"
echo "  Secret Manager setup complete!"
echo ""
echo "  NEXT STEPS:"
echo "  1. Add secret values using gcloud secrets versions add"
echo "  2. Rotate firebase-service-account by adding new version"
echo "  3. Run rotate-api-key.sh to generate and store new SDK key"
echo "============================================================"
