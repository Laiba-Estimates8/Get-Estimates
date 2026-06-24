#!/bin/bash
# Run this in Google Cloud Shell (not locally)
# Cloud Shell URL: https://shell.cloud.google.com

cd /tmp

# Clone or pull latest code
if [ -d "Get-Estimates" ]; then
  cd Get-Estimates && git pull origin main
else
  git clone https://github.com/Safikhirki/Get-Estimates.git
  cd Get-Estimates
fi

# Deploy updated backend (with PII redaction + security monitoring)
cd security-monitoring-bridge/apps/backend

gcloud run deploy monitoring-backend \
  --source . \
  --region=us-central1 \
  --project=get-estimates-pk \
  --allow-unauthenticated \
  --quiet

echo ""
echo "Done! Verify with:"
echo "curl https://monitoring-backend-75jmi7fe7q-uc.a.run.app/health"
