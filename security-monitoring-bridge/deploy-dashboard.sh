#!/bin/bash
set -euo pipefail

echo "🚀 Deploying Dashboard to Vercel..."
echo ""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"

STAGING_DIR=""
cleanup() {
  if [ -n "${STAGING_DIR}" ] && [ -d "${STAGING_DIR}" ]; then
    rm -rf "${STAGING_DIR}"
  fi
}
trap cleanup EXIT INT TERM

VERCEL_CMD=(npx --yes vercel@59.10.0)

VERCEL_PROJECT_ARGS=(--project dashboard)
if [ -n "${VERCEL_TOKEN:-}" ]; then
  VERCEL_PROJECT_ARGS+=(--token "${VERCEL_TOKEN}")
fi

echo "🔎 Checking Vercel project settings..."
if [ -n "${VERCEL_TOKEN:-}" ]; then
  "${VERCEL_CMD[@]}" project inspect dashboard --token "${VERCEL_TOKEN}" | sed -n '1,24p'
else
  "${VERCEL_CMD[@]}" project inspect dashboard | sed -n '1,24p'
fi

echo ""
echo "📁 Staging dashboard source outside Git metadata..."
STAGING_DIR="$(mktemp -d)"
STAGED_PROJECT_DIR="${STAGING_DIR}/security-monitoring-bridge/apps/dashboard"
mkdir -p "${STAGED_PROJECT_DIR}"
tar \
  --exclude='./.env.local' \
  --exclude='./.next' \
  --exclude='./.vercel' \
  --exclude='./node_modules' \
  --exclude='./tsconfig.tsbuildinfo' \
  --exclude='./tsconfig.typecheck.tsbuildinfo' \
  -C "${REPO_ROOT}/security-monitoring-bridge/apps/dashboard" \
  -cf - . | tar -C "${STAGED_PROJECT_DIR}" -xf -

echo ""
echo "🔐 Pulling production environment metadata..."
"${VERCEL_CMD[@]}" pull \
  --cwd "${STAGING_DIR}" \
  --environment=production \
  --yes \
  "${VERCEL_PROJECT_ARGS[@]}"

echo ""
echo "🔨 Building dashboard with Vercel project settings..."
"${VERCEL_CMD[@]}" build \
  --cwd "${STAGING_DIR}" \
  "${VERCEL_PROJECT_ARGS[@]}" \
  --prod \
  --yes

echo ""
echo "📤 Deploying prebuilt dashboard output to Vercel..."
"${VERCEL_CMD[@]}" deploy \
  --cwd "${STAGING_DIR}" \
  "${VERCEL_PROJECT_ARGS[@]}" \
  --prebuilt \
  --prod \
  --yes

echo ""
echo "✅ Dashboard deployment complete!"
echo ""
echo "Dashboard URL: https://metrics.getestimates.pk"
echo ""
echo "Next steps:"
echo "1. Confirm the Vercel project Root Directory remains security-monitoring-bridge/apps/dashboard"
echo "2. Monitor errors in production dashboard"
echo ""
