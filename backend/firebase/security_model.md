# Security Model

This document explains the shared backend authorization model behind the root Firestore and Storage rules.

## Core Principles

- Firebase Auth identity is the base trust mechanism.
- Shared role data comes from `users/{uid}`.
- Authorization is enforced remotely, not by app-side checks alone.
- App-side validation is UX only.
- Unknown paths are denied by default.

## Primary Identity Source

The shared backend assumes:

- `request.auth.uid` is the primary caller identity
- `users/{uid}` is the canonical shared role/profile document
- both `role` and `roles[]` may exist during compatibility periods
- fabricator compatibility may also rely on caller-owned `fabricators/{uid}` or `fabricators_verification/{uid}` documents during shared same-phone multi-role sessions
- fabricator bid access may also rely on shared user status and trade markers such as `accountStatus`, `verificationStatus`, `fabricatorType`, `workCategoryCode`, and `fabricatedWorkCategoryCode` when legacy role normalization has not fully converged yet

## Role Model

Rules currently normalize and tolerate legacy role casing. Shared effective roles include:

- homeowner
- fabricator
- user
- support
- admin
- superadmin / super_admin
- cto
- operationsmanager
- mag / magmanager
- salesmanager
- fse
- qc
- vettingofficer
- cx
- hr
- financeaccounts
- technologydevelopment
- social_reporter / socialreporter

## Access Patterns

### Public Read Surfaces

These are intentionally public or broadly readable:

- `inspiration_gallery`
- `products`
- published `blog_posts`
- related public media in Storage

### User-Owned Surfaces

These are normally owner-scoped:

- `saved_estimates`
- `notifications`
- support attachments
- support-thread participation
- fabricator verification/license uploads
- attendance and daily task ownership paths

### Elevated Operations Surfaces

These require admin, support, or office operational roles:

- shared configuration
- draft and publishing management for `blog_posts`
- imported draft-source reads for `blogsdrafts`
- social planner and reporting management
- fabricator management
- office operational collections
- product and gallery write access

### Mixed Cross-App Surfaces

These are shared between homeowner, fabricator, and admin workflows:

- `bid_projects`
- `responses`
- vendor chats
- support threads
- notifications

## Rule Strategy

The rule design uses:

- reusable helper functions
- role normalization for legacy values
- ownership checks against `request.auth.uid`
- participant checks for messaging collections
- default deny for unknown paths

## Storage Security Strategy

Storage follows the same role and ownership principles:

- public catalog assets are readable broadly
- write access is restricted to elevated staff
- sensitive uploads are owner-scoped plus operational override
- some paths add content-type and size enforcement

## Security Review Expectations For Future Changes

Any backend change must answer:

1. Who can read?
2. Who can create?
3. Who can update?
4. Who can delete?
5. Is access owner-based, participant-based, role-based, or public?
6. Does any old role casing or alias require compatibility handling?
7. Does the change affect another app’s workflow?

## Non-Negotiables

- do not rely on widget or client checks for real authorization
- do not add shared collections without root rule coverage
- do not narrow existing shared permissions without checking cross-app impact
- do not add console-only auth exceptions or hidden rule paths
