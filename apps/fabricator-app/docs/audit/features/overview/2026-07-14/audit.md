# Fabricator App Workflow Audit Overview

Date: 2026-07-14
Audit ID: FAB-AUDIT-2026-07-14-000
Scope: `apps/fabricator-app`
Audit Type: Standalone static workflow audit overview
Auditor: Codex

## Executive Summary

The Fabricator app has a real product backbone now. Core slices such as phone auth, KYC submission, bid submission, profile editing, public profile mirroring, and past-project storage are not placeholders anymore.

The main risk is uneven maturity between features. Some flows are clean, repository-backed, and partly offline-aware. Others still behave like transitional slices, relying on polling, memory-only cache, split access-control logic, or remote publication behavior that is weaker than the UI implies.

Overall assessment: **Amber**

- Strongest production-capable slices: auth, OTP recovery, KYC submission, bid submission, profile editing, public profile updates, past-project persistence
- Transitional slices: support messaging, bid chat delivery, notifications persistence, startup access gating, estimate publication semantics
- Highest-priority hardening need: centralize access policy and replace polling-heavy communication flows where possible

## Audit Pack Structure

This dated audit pack is split by major Fabricator feature so each large workflow can be reviewed independently:

- `001-auth/2026-07-14-001-auth-and-verification-workflow-audit.md`
- `002-shell/2026-07-14-002-shell-and-navigation-workflow-audit.md`
- `003-bid_projects/2026-07-14-003-bid-projects-and-chat-workflow-audit.md`
- `004-messaging/2026-07-14-004-support-messaging-workflow-audit.md`
- `005-profile/2026-07-14-005-profile-and-public-mirror-workflow-audit.md`
- `006-past_projects/2026-07-14-006-past-projects-workflow-audit.md`
- `007-notifications/2026-07-14-007-notifications-workflow-audit.md`
- `008-estimates/2026-07-14-008-estimates-and-saved-work-workflow-audit.md`
- `009-inspiration_gallery/2026-07-14-009-inspiration-gallery-workflow-audit.md`

## Portfolio Read

| Feature | Status | Portfolio Read |
| --- | --- | --- |
| Auth and verification | Green / Amber | Strong architecture and real writes, but routing enforcement is still distributed |
| Shell and navigation | Amber | Usable and Cubit-backed, but access control is not yet centralized |
| Bid projects and bid chat | Amber | Submission is strong, feed/chat freshness still depends on polling |
| Support messaging | Amber | Cache-aware and functional, but not yet a true live messaging system |
| Profile and public mirror | Amber | Good cache-first flow, but public mirror writes are still procedural |
| Past projects | Amber | Real Firestore and Storage contract, thinner offline-first story |
| Notifications | Amber | Real stream, weak local persistence |
| Estimates and saved work | Amber | Strong local-first drafting, weaker remote publication semantics |
| Inspiration gallery | Green | Mature browse/filter/wishlist slice with local cache and route-aware behavior |

## Cross-Cutting Findings

### 1. Access control exists, but not from one authoritative place

The app relies on startup routing, protected-route wrappers, and shell sheets together. This works, but it is harder to reason about than a single enforced router policy.

### 2. Polling still carries too much of the communication experience

Support chat, submitted bid refresh, and bid chat use repeated backend polling loops. That reduces freshness and complicates unread-state correctness.

### 3. Offline-first maturity is inconsistent across features

Profile and some messaging flows have restart-safe local cache. Notifications do not. Past projects are still remote-first.

### 4. Some UI promises are ahead of backend truth

Saved estimates and project publication flows look more complete in the UI than the underlying remote write contract currently is.

## Priority Recommendation Order

1. Centralize access policy in the router and reduce sheet-based enforcement.
2. Harden bid chat and support chat delivery away from periodic polling where possible.
3. Make estimate/project publication failures visible to the caller and user.
4. Bring notifications and past projects closer to the app's offline-first target.
