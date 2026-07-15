# Bid Projects And Projects Audit

Date: 2026-07-14
Audit Number: 2026-07-14-02-04
Feature Group: Marketplace bid projects, proposal review, vendor chat entry, and My Projects
Scope: `apps/homeowner-app/lib/features/bid_projects` and `projects`

## Summary

This feature group covers the workflow where a homeowner turns estimate intent into a marketplace project, receives fabricator bids, reviews those bids, and tracks project lifecycle state. It is a high-risk area because correctness depends on both UX flow and strict Firestore access control.

## Key Files Reviewed

- `features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`
- `features/bid_projects/data/services/marketplace_bid_service.dart`
- `features/bid_projects/presentation/cubit/homeowner_bid_project_bids_cubit.dart`
- `features/bid_projects/presentation/pages/homeowner_project_bids_page.dart`
- `features/bid_projects/presentation/pages/homeowner_bid_vendor_chat_page.dart`
- `features/bid_projects/domain/usecases/accept_bid_usecase.dart`
- `features/bid_projects/domain/usecases/reject_bid_usecase.dart`
- `features/projects/data/repositories/firestore_homeowner_projects_repository.dart`
- `features/projects/presentation/cubit/homeowner_projects_cubit.dart`
- `features/projects/presentation/pages/homeowner_projects_page.dart`

## Strengths

- Bid acceptance and rejection are represented as use cases.
- The app distinguishes bid review from longer-lived project tracking.
- Vendor chat has a dedicated feature-owned page instead of an ad hoc widget overlay.

## Risks

- `bid_projects` permissions are one of the highest privacy risks in the Homeowner app.
- A wrong `allow list` rule or broad query path can expose one homeowner's marketplace posts to another homeowner.
- Accept/reject actions need to be atomic enough to prevent conflicting state when multiple bids exist.
- Project, bid, and chat lifecycle terms can drift if they are not documented and tested together.

## Recommendations

- Keep owner queries explicitly scoped by `homeownerId == currentUserUid`.
- Add emulator/rules tests for unrelated homeowner denial, eligible fabricator visibility, and owner visibility.
- Document the lifecycle from saved estimate to posted marketplace project to accepted project.
- Add repository logs for project ID, homeowner ID, acting UID, and query scope in debug builds.

## Verification Checklist

- One homeowner cannot list another homeowner's bid projects.
- Eligible fabricators can see only routed marketplace projects.
- Accepting a bid updates project state, bid state, and downstream chat availability consistently.
- Rejecting a bid leaves other bids and project state consistent.
- My Projects shows only owner-scoped projects and does not cross user boundaries after logout/login.
