# Fabricator Shell And Navigation Workflow Audit

Date: 2026-07-14
Audit ID: FAB-AUDIT-2026-07-14-002
Feature Scope: `features/shell` and router entry flow

## Status

Overall status: **Amber**

## Strengths

- The shell is Cubit-backed and not just a UI container.
- Dashboard state and project state are separated, which keeps the home experience reasonably structured.
- The shell acts as the real operational hub for profile, projects, notifications, and gallery entry points.

## Findings

### 1. The shell participates in access control

The home page shows verification/pending/rejected sheets after build. That means the shell is doing part of the access-policy job instead of remaining a pure post-auth surface.

### 2. Navigation truth is distributed

Router declarations are extensive and useful, but the app still depends on route wrappers and post-frame enforcement rather than one policy source.

### 3. Shell quality depends on downstream workflow maturity

Notifications, profile summary, project filters, and messaging entry points are only as strong as the underlying feature feeds. The shell itself is decent, but it amplifies downstream weaknesses.

## Workflow Read

The shell is structurally sound enough to keep. It should not be rewritten. It should become thinner as route policy and downstream data flows are hardened.

## Recommended Next Actions

1. Reduce sheet-based access enforcement at the shell level.
2. Keep the shell Cubits, but move more policy decisions out of UI timing hooks.
3. Re-audit shell experience after auth gating and project feed hardening are improved.

## Evidence

- `apps/fabricator-app/lib/core/router/app_router.dart`
- `apps/fabricator-app/lib/features/shell/presentation/pages/fabricator_interface_page.dart`
- `apps/fabricator-app/lib/features/shell/presentation/cubit/fabricator_shell_cubit.dart`
- `apps/fabricator-app/lib/features/shell/presentation/cubit/fabricator_projects_cubit.dart`
