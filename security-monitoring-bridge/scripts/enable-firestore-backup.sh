#!/bin/bash
# Enable automated Firestore backups and export schedule
# Usage: ./scripts/enable-firestore-backup.sh <GCP_PROJECT_ID>

set -euo pipefail

PROJECT_ID="${1:-}"
BACKUP_BUCKET="${PROJECT_ID}-firestore-backups"
REGION="us-central1"

if [[ -z "$PROJECT_ID" ]]; then
  echo "Usage: $0 <GCP_PROJECT_ID>"
  exit 1
fi

echo "============================================================"
echo "  Get Estimates — Firestore Backup Setup"
echo "  Project: $PROJECT_ID"
echo "============================================================"
echo ""

# 1. Enable required APIs
echo "🔧 Enabling APIs..."
gcloud services enable \
  firestore.googleapis.com \
  cloudscheduler.googleapis.com \
  cloudfunctions.googleapis.com \
  --project="$PROJECT_ID"
echo "✅ APIs enabled"
echo ""

# 2. Create backup bucket (US multi-region for durability)
echo "🪣 Creating backup bucket: gs://$BACKUP_BUCKET"
if ! gsutil ls "gs://$BACKUP_BUCKET" &>/dev/null; then
  gsutil mb \
    -p "$PROJECT_ID" \
    -l US \
    -c NEARLINE \
    "gs://$BACKUP_BUCKET"
  # Enable versioning
  gsutil versioning set on "gs://$BACKUP_BUCKET"
  # Set lifecycle: delete exports older than 30 days
  cat > /tmp/lifecycle.json <<'EOF'
{
  "rule": [{
    "action": {"type": "Delete"},
    "condition": {"age": 30}
  }]
}
EOF
  gsutil lifecycle set /tmp/lifecycle.json "gs://$BACKUP_BUCKET"
  echo "✅ Backup bucket created with 30-day retention"
else
  echo "✅ Backup bucket already exists"
fi
echo ""

# 3. Grant Firestore export permission to Cloud Run service account
SA_EMAIL=$(gcloud run services describe monitoring-backend \
  --region="$REGION" --project="$PROJECT_ID" \
  --format="value(spec.template.spec.serviceAccountName)" 2>/dev/null || \
  echo "${PROJECT_ID}@appspot.gserviceaccount.com")

gsutil iam ch \
  "serviceAccount:${SA_EMAIL}:objectAdmin" \
  "gs://$BACKUP_BUCKET"
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/datastore.importExportAdmin" \
  --quiet
echo "✅ Permissions granted to $SA_EMAIL"
echo ""

# 4. Create Cloud Scheduler job for daily backups at 2am PKT (9pm UTC)
echo "⏰ Creating daily backup schedule..."
if ! gcloud scheduler jobs describe firestore-daily-backup \
     --location="$REGION" --project="$PROJECT_ID" &>/dev/null; then
  gcloud scheduler jobs create http firestore-daily-backup \
    --location="$REGION" \
    --project="$PROJECT_ID" \
    --schedule="0 21 * * *" \
    --uri="https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default):exportDocuments" \
    --message-body="{\"outputUriPrefix\": \"gs://${BACKUP_BUCKET}/daily\"}" \
    --oauth-service-account-email="${SA_EMAIL}" \
    --time-zone="UTC"
  echo "✅ Daily backup scheduled at 2:00 AM PKT (21:00 UTC)"
else
  echo "✅ Backup schedule already exists"
fi
echo ""

# 5. Run first backup immediately
echo "💾 Running initial backup..."
gcloud firestore export "gs://$BACKUP_BUCKET/initial-$(date +%Y%m%d)" \
  --project="$PROJECT_ID" \
  --async
echo "✅ Initial backup started (async)"
echo ""

echo "============================================================"
echo "  Firestore backup setup complete!"
echo ""
echo "  Backup bucket: gs://$BACKUP_BUCKET"
echo "  Schedule: Daily at 2:00 AM PKT"
echo "  Retention: 30 days"
echo ""
echo "  To restore from backup:"
echo "  gcloud firestore import gs://$BACKUP_BUCKET/daily/<date>"
echo "============================================================"
