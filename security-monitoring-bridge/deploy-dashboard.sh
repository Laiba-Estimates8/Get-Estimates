#!/bin/bash
set -e

echo "🚀 Deploying Dashboard to Vercel..."
echo ""

cd apps/dashboard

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

# Deploy to production
vercel deploy --prod \
  --token $VERCEL_TOKEN \
  --name monitoring-dashboard \
  --confirm

echo ""
echo "✅ Dashboard deployment complete!"
echo ""
echo "Dashboard URL: https://monitoring-bridge.vercel.app"
echo ""
echo "Next steps:"
echo "1. Integrate Mobile SDK into homeowner/fabricator apps"
echo "2. Monitor errors in production dashboard"
echo ""
