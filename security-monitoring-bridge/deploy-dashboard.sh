#!/bin/bash
set -euo pipefail

echo "🚀 Deploying Dashboard to Vercel..."
echo ""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${REPO_ROOT}"

# Check if Vercel CLI is installed
if command -v vercel &> /dev/null; then
  VERCEL_CMD=(vercel)
else
  VERCEL_CMD=(npx vercel@latest)
fi

VERCEL_PROJECT_ARGS=(--project dashboard)
VERCEL_AUTH_ARGS=()
if [ -n "${VERCEL_TOKEN:-}" ]; then
  VERCEL_PROJECT_ARGS+=(--token "${VERCEL_TOKEN}")
  VERCEL_AUTH_ARGS+=(--token "${VERCEL_TOKEN}")
fi

echo "🔎 Checking Vercel project settings..."
"${VERCEL_CMD[@]}" project inspect dashboard "${VERCEL_AUTH_ARGS[@]}" | sed -n '1,24p'

echo ""
echo "🔨 Building dashboard with Vercel project settings..."
"${VERCEL_CMD[@]}" build "${VERCEL_PROJECT_ARGS[@]}" --prod --yes

echo ""
echo "📤 Deploying prebuilt dashboard output to Vercel..."
"${VERCEL_CMD[@]}" deploy "${VERCEL_PROJECT_ARGS[@]}" --prebuilt --prod --yes

echo ""
echo "✅ Dashboard deployment complete!"
echo ""
echo "Dashboard URL: https://metrics.getestimates.pk"
echo ""
echo "Next steps:"
echo "1. Confirm the Vercel project Root Directory remains security-monitoring-bridge/apps/dashboard"
echo "2. Monitor errors in production dashboard"
echo ""
