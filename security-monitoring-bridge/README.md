# Security & Monitoring Bridge

**Centralized Error Logging + Cyber Security Infrastructure for Get Estimates**

A comprehensive monitoring and security system for the Get Estimates mobile apps (Homeowner + Fabricator).

---

## 🎯 Overview

This project provides:
- **Error Logging & Monitoring:** Real-time error collection from all apps
- **Email Alerts:** Automatic notifications to developers on critical issues
- **App Security:** Anti-cloning, anti-tampering protection
- **Data Protection:** Request signing, certificate pinning, encryption
- **Cyber Security:** Rate limiting, DDoS protection, anomaly detection
- **Dashboard:** Real-time monitoring at `monitoring.getestimates.pk`

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────┐
│      Mobile Apps (iOS & Android)        │
│  ├─ Homeowner App                       │
│  └─ Fabricator App                      │
└──────────────┬──────────────────────────┘
               │ (error_monitoring_sdk)
               ▼
┌─────────────────────────────────────────┐
│    Google Cloud Run (Node.js API)       │
│  ├─ Error Ingestion                     │
│  ├─ Deduplication                       │
│  └─ Processing                          │
└──────┬────────────────────┬─────────────┘
       │                    │
       ▼                    ▼
┌──────────────┐    ┌──────────────────┐
│  Firestore   │    │  Supabase        │
│ (Real-time)  │    │ (Analytics)      │
└──────────────┘    └──────────────────┘
       │                    │
       └────────┬───────────┘
                ▼
        ┌──────────────────┐
        │ Cloud Functions  │
        │ (Triggers)       │
        └────────┬─────────┘
                 │
    ┌────────────┼────────────┐
    ▼            ▼            ▼
┌─────────┐ ┌──────────┐ ┌─────────┐
│SendGrid │ │Firebase  │ │  Slack  │
│ (Email) │ │  (Push)  │ │(Webhook)│
└─────────┘ └──────────┘ └─────────┘
    │            │            │
    └────────────┴────────────┘
                 │
                 ▼
        ┌──────────────────┐
        │  Next.js         │
        │  Dashboard       │
        │  (Vercel)        │
        └──────────────────┘
```

---

## 📂 Project Structure

```
security-monitoring-bridge/
├── apps/
│   ├── backend/                 # Cloud Run API (Node.js/Express)
│   │   ├── src/
│   │   │   ├── api/
│   │   │   ├── services/
│   │   │   ├── middleware/
│   │   │   └── utils/
│   │   ├── Dockerfile
│   │   ├── package.json
│   │   └── tsconfig.json
│   │
│   ├── dashboard/               # Next.js Dashboard
│   │   ├── app/
│   │   ├── components/
│   │   ├── lib/
│   │   ├── public/
│   │   ├── package.json
│   │   └── next.config.js
│   │
│   └── mobile-sdk/              # Dart Package
│       ├── lib/
│       │   └── src/
│       ├── test/
│       └── pubspec.yaml
│
├── functions/                   # Firebase Cloud Functions
│   ├── src/
│   │   ├── onErrorReport.ts
│   │   ├── notifyDeveloper.ts
│   │   └── aggregateMetrics.ts
│   ├── package.json
│   └── tsconfig.json
│
├── infrastructure/              # IaC & Config
│   ├── firestore.rules
│   ├── storage.rules
│   ├── cloud-functions-config.json
│   └── vercel.json
│
└── docs/
    ├── SETUP.md
    ├── ARCHITECTURE.md
    └── DEPLOYMENT.md
```

---

## 🚀 Quick Start

### Prerequisites
- Node.js 18+
- Flutter SDK (for mobile SDK)
- Docker
- Google Cloud SDK
- Firebase CLI

### Setup

1. **Clone repository**
   ```bash
   git clone <repo-url>
   cd security-monitoring-bridge
   ```

2. **Install dependencies**
   ```bash
   # Backend
   cd apps/backend && npm install

   # Dashboard
   cd apps/dashboard && npm install

   # Cloud Functions
   cd functions && npm install
   ```

3. **Configure environment**
   ```bash
   # Copy example env files
   cp apps/backend/.env.example apps/backend/.env.local
   cp apps/dashboard/.env.example apps/dashboard/.env.local
   ```

4. **Run locally**
   ```bash
   # Backend
   cd apps/backend && npm run dev

   # Dashboard (in new terminal)
   cd apps/dashboard && npm run dev

   # Mobile SDK (local tests)
   cd apps/mobile-sdk && flutter pub get
   ```

---

## 📚 Documentation

- [SETUP.md](docs/SETUP.md) - Detailed setup guide
- [ARCHITECTURE.md](docs/ARCHITECTURE.md) - System architecture
- [DEPLOYMENT.md](docs/DEPLOYMENT.md) - Deployment guide
- [PHASES.md](../EXECUTION_PHASES.md) - Implementation phases

---

## 🔧 Technology Stack

- **Backend:** Node.js 18+, Express.js, TypeScript
- **Database:** Firebase Firestore + Supabase PostgreSQL
- **Cache:** Upstash Redis
- **Frontend:** Next.js 14, React, Tailwind CSS
- **Mobile SDK:** Dart
- **Infrastructure:** Google Cloud Run, Firebase, Vercel
- **CDN:** CloudFlare
- **Notifications:** SendGrid, Firebase Cloud Messaging

---

## 📊 Project Status

| Phase | Status | Timeline |
|-------|--------|----------|
| Phase 1a: Setup | 🟡 In Progress | Week 1 |
| Phase 1b: SDK | ⏳ Pending | Week 2 |
| Phase 2: Backend | ⏳ Pending | Week 3-4 |
| Phase 3: Dashboard | ⏳ Pending | Week 5-6 |
| Phase 4: Security | ⏳ Pending | Week 7 |
| Phase 5: Testing | ⏳ Pending | Week 8-9 |

---

## 🔐 Security & Privacy

- API keys stored in secrets manager
- Request signing (HMAC-SHA256)
- Certificate pinning
- PII redacted from logs
- Data encrypted at rest & in transit
- GDPR/CCPA compliant

---

## 📞 Support

For issues or questions, contact the development team.

---

**Last Updated:** June 20, 2026  
**Status:** Phase 1a - Foundation & Setup
