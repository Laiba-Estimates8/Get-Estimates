#!/bin/bash
set -e

echo "🚀 Deploying Dashboard to Vercel..."
echo ""

cd apps/dashboard

required_vars=(
  "DASHBOARD_ADMIN_USERNAME"
  "DASHBOARD_ADMIN_PASSWORD"
  "DASHBOARD_SESSION_SECRET"
  "MONITORING_DASHBOARD_API_KEY"
  "MONITORING_BACKEND_URL"
)

missing_vars=()
for var_name in "${required_vars[@]}"; do
  if [ -z "${!var_name}" ]; then
    missing_vars+=("${var_name}")
  fi
done

if [ ${#missing_vars[@]} -gt 0 ]; then
  echo "❌ Missing required dashboard env vars:"
  printf ' - %s\n' "${missing_vars[@]}"
  echo ""
  echo "Provide these values in your shell or Vercel project env before deploy."
  exit 1
fi

# Step 1: Install dependencies
echo "📦 Installing dependencies..."
npm install

# Step 2: Build Next.js
echo "🔨 Building Next.js..."
npm run build

# Step 3: Deploy to Vercel
echo "📤 Deploying to Vercel..."

# Check if Vercel CLI is installed
if ! command -v vercel &> /dev/null; then
    echo "📥 Installing Vercel CLI..."
    npm install -g vercel
fi

# Deploy to production using the current Vercel CLI session or VERCEL_TOKEN if set
if [ -n "${VERCEL_TOKEN}" ]; then
  vercel deploy --prod \
    --token "${VERCEL_TOKEN}" \
    --name monitoring-dashboard \
    --confirm
else
  vercel deploy --prod \
    --name monitoring-dashboard \
    --confirm
fi

echo ""
echo "✅ Dashboard deployment complete!"
echo ""
echo "Dashboard URL: https://monitoring-bridge.vercel.app"
echo ""
echo "Next steps:"
echo "1. Integrate Mobile SDK into homeowner/fabricator apps"
echo "2. Monitor errors in production dashboard"
echo ""
