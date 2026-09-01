# Security Monitoring Bridge

Standalone monitoring infrastructure for Get Estimates. It contains a Cloud Run API, a protected Next.js dashboard, and a Flutter SDK. Shared application code under `apps/` is outside this component.

## Components

| Path | Purpose |
| --- | --- |
| `apps/backend` | Express 5 API, Firebase Admin persistence, Redis rate limiting, health probes |
| `apps/dashboard` | Authenticated Next.js dashboard and same-origin API proxy |
| `apps/mobile-sdk` | PII-redacting Flutter event client with an AES-256-GCM encrypted local queue |
| `deploy-backend.sh` | Guarded Cloud Run deployment script |

Firestore is the authoritative monitoring data store. Redis is required in production so sensitive endpoint throttles can fail closed.

## Local QA

```bash
cd apps/backend
npm ci
npm audit --audit-level=high
npm run lint
npm test -- --runInBand
npm run build

cd ../dashboard
npm ci
npm audit --audit-level=high
npm run lint
npm run type-check
npm run build

cd ../mobile-sdk
flutter pub get
flutter analyze --fatal-infos
flutter test
```

The path-scoped workflow at `.github/workflows/security-monitoring.yml` runs the same checks. Vercel Git deployments are disabled in `apps/dashboard/vercel.json`; the workflow deploys only when `VERCEL_TOKEN` is configured.

## Required Configuration

Backend production variables:

```text
NODE_ENV=production
MONITORING_SDK_API_KEY=<random value, at least 32 characters>
MONITORING_SDK_API_KEY_PREVIOUS=<temporary prior key during client rollout>
MONITORING_DASHBOARD_API_KEY=<random value, at least 32 characters>
REDIS_URL=<TLS Redis URL>
ALLOWED_ORIGINS=https://<dashboard-host>
```

Dashboard production variables:

```text
DASHBOARD_ADMIN_USERNAME=<admin username>
DASHBOARD_ADMIN_PASSWORD=<strong unique password>
DASHBOARD_SESSION_SECRET=<random value, at least 32 characters>
MONITORING_DASHBOARD_API_KEY=<same dashboard API key as backend>
MONITORING_BACKEND_URL=https://<cloud-run-service>
NODE_ENV=production
```

During session-secret rotation, set `DASHBOARD_SESSION_SECRET_PREVIOUS` to the old value for no more than the eight-hour session lifetime, then remove it.

Never commit `.env.local`, `.gcloud`, generated coverage, Vercel output, build output, or TypeScript build caches. Credentials that have ever entered Git history must be revoked; deleting the current file does not invalidate them.

## Deployment

1. Run all local QA commands.
2. Rotate any credential exposed in Git history and update the backend, dashboard, and SDK delivery channel together.
3. Deploy the backend with `./deploy-backend.sh` from this directory.
4. Configure the dashboard variables in Vercel and deploy through the monitoring workflow or an authorized manual deployment.
5. Verify `/health`, `/health/live`, and `/health/ready`, then perform a dashboard login and a signed SDK ingestion smoke test.

See [MOBILE_INTEGRATION.md](./MOBILE_INTEGRATION.md) and [docs/incident-response-plan.md](./docs/incident-response-plan.md) for integration and operational details.
