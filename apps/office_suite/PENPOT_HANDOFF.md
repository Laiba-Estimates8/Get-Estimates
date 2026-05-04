# Office Suite KE - Penpot Handoff

This document is a complete UI handoff to recreate the web app design in Penpot.

Project source scope:
- `office_suite`
- role modules and routes from `lib/constants/module_nav.dart`
- theme tokens from `lib/theme/app_theme.dart`

## 1) Design System

### 1.1 Color Tokens

- `color/brand/primary`: `#4A8B6D`
- `color/brand/primary-hover`: `#3E765C`
- `color/brand/accent`: `#6FB090`

- `color/bg/app`: `#EDF2F7`
- `color/bg/surface`: `#FFFFFF`
- `color/bg/surface-hover`: `#F1F5FB`
- `color/border/default`: `#E2E8F0`

- `color/text/primary`: `#1A202C`
- `color/text/secondary`: `#64748B`
- `color/text/hint`: `#ADB5BD`

- `color/state/success`: `#16A34A`
- `color/state/success-surface`: `#DCFCE7`
- `color/state/warning`: `#D97706`
- `color/state/warning-surface`: `#FEF3C7`
- `color/state/info`: `#0284C7`
- `color/state/info-surface`: `#E0F2FE`
- `color/state/error`: `#DC2626`
- `color/state/error-surface`: `#FEE2E2`

- `color/chart/blue`: `#3B82F6`
- `color/chart/purple`: `#8B5CF6`
- `color/chart/orange`: `#F59E0B`
- `color/chart/teal`: `#14B8A6`
- `color/chart/pink`: `#EC4899`

### 1.2 Typography Tokens

Use `Inter` (or closest available system sans if Inter is unavailable).

- `text/display`: 32 / 700 / -0.8
- `text/h1`: 24 / 700 / -0.4
- `text/h2`: 20 / 600 / -0.2
- `text/h3`: 16 / 600
- `text/body`: 14 / 400
- `text/body-sm`: 12 / 400
- `text/label`: 11 / 600 / +0.4
- `text/mono`: 13 / 400 / monospace

### 1.3 Spacing and Radius

- Spacing scale: `4, 8, 16, 24, 32, 48`
- Radius scale: `8, 10, 12, 16, 20`
- Card radius default: `16`
- Input/button radius: `10`
- Chip radius: `20`

### 1.4 Elevation

- Card shadow:
  - `0 2 10 rgba(0,0,0,0.05)`
  - `0 1 4 rgba(0,0,0,0.03)`
- Modal shadow:
  - `0 10 32 rgba(0,0,0,0.10)`
  - `0 2 8 rgba(0,0,0,0.04)`

## 2) Layout Foundations

### 2.1 Breakpoints

- Desktop (expanded): `>=1200`
- Tablet (medium): `768-1199`
- Mobile (compact): `<768`

### 2.2 Main Shell

Create reusable shell components:
- `Shell/Sidebar` (desktop persistent)
- `Shell/Drawer` (tablet/mobile)
- `Shell/Topbar`
- `Shell/DailyStatusBanner`
- `Shell/NotificationDropdown`
- `Shell/MessagingDropdown`

Sidebar style:
- animated green gradient background
- translucent white decorative circles
- module list + role badge + profile block + sign out

## 3) Global Components (Create as Penpot Library)

- `Button/Primary`
- `Button/Outlined`
- `Button/Icon`
- `Input/Text`
- `Input/Password`
- `Chip/Filter`
- `Card/Section`
- `Card/Stat`
- `Card/Hover`
- `Table/Base`
- `Tabs/Base`
- `Avatar/User`
- `Badge/Status`
- `Progress/Linear`
- `Progress/Circle`
- `Dialog/Base`
- `Toast/Alert`

Status badges to include:
- New, Assigned, In Progress, Visit Complete, Quotation Sent, Order Generated, Junk
- Active / Inactive
- Pending / Approved / Rejected

## 4) Screen Map (Pages to Design in Penpot)

Create one Penpot page per section below.

### 4.1 Auth

1. `Auth - Login (Desktop)`
2. `Auth - Login (Tablet)`
3. `Auth - Login (Mobile)`

Notes:
- Use `Office Suite` branding text.
- Top area keeps animated/abstract green header concept in tablet/mobile.

### 4.2 Shared Dashboard Shell

4. `Shell - Desktop`
5. `Shell - Tablet`
6. `Shell - Mobile`

### 4.3 Role Home Dashboards

7. `Role - Super Admin`
8. `Role - Operations Manager`
9. `Role - MAG`
10. `Role - Sales Manager`
11. `Role - FSE`
12. `Role - QC`
13. `Role - Vetting Officer`
14. `Role - CX`
15. `Role - HR`
16. `Role - Finance & Accounts`

### 4.4 Core Modules

17. `Employees - List`
18. `Employees - Create User`
19. `Employee Profile - Profile Tab`
20. `Employee Profile - Attendance Tab`
21. `Employee Profile - Performance Tab`

22. `Leads - List + Filters`
23. `Leads - Add/Edit Drawer`
24. `Leads - Import Excel Flow`

25. `Tasks - List + Filters`
26. `Tasks - Assignment`
27. `Tasks - Details`

28. `Fabricators - List`
29. `Fabricators - Profile`
30. `Fabricators - Documents`
31. `Fabricators - Projects`

32. `Vetting Requests - List`
33. `Vetting Form - Full Form`
34. `Vetting Submissions - List`
35. `Reports - List/Preview`

36. `Customer Tickets - List`
37. `Customer Tickets - Detail Thread`

38. `Messaging - Inbox`
39. `Messaging - Chat Thread`
40. `Reach HR - Requester`
41. `Reach HR - HR Inbox`

42. `Attendance & Salary - Dashboard`
43. `KPI Dashboard - Cross Role`

44. `Finance - Overview`
45. `Finance - Ledger`
46. `Finance - Add/Edit Transaction`

### 4.5 Utility/Overlay States

47. `Notifications Dropdown`
48. `Bug Report Dialog`
49. `Empty States`
50. `Error States`

## 5) Module-to-Role Matrix (Design Visibility)

- `SuperAdmin`: all modules
- `OperationsManager`: all modules
- `MAG`: Messaging, Reach HR, Leads, Tasks
- `SalesManager`: Messaging, Reach HR, Leads, Tasks
- `FSE`: Messaging, Reach HR, My Tasks
- `QC`: Messaging, Reach HR, Fabricators, Vetting Requests, Vetting Submissions, Reports
- `VettingOfficer`: Messaging, Reach HR, My Vetting Requests, Vetting Form, Reports
- `CX`: Messaging, Reach HR, Customer Tickets, Vetting Requests
- `HR`: Employees, Messaging, HR Request Inbox, Attendance & Salary, KPI
- `FinanceAccounts`: Finance Ledger, Messaging, Reach HR, Attendance & Salary, Fabricators, Reports, KPI

## 6) Finance Screens Data Story (for Profitable Visuals)

For Finance visuals, ensure mock data in charts/tables demonstrates:
- Monthly incoming > outgoing in at least 4/6 months
- Receivables split by aging buckets
- Top expenses by category
- Project receipts by project name
- Sales vs receipts vs dues table
- Payroll deductions and net payable

Use positive trends with realistic variance, not flat values.

## 7) Penpot Build Order (Recommended)

1. Create `Foundations` page (tokens + text styles + shadows)
2. Build `Components` page
3. Build `Shell` page (desktop/tablet/mobile)
4. Build `Auth`
5. Build core modules (Employees, Leads, Tasks)
6. Build remaining modules
7. Build role-specific dashboard pages
8. Add overlays/empty/error states

## 8) How to Import/Build in Penpot (Step-by-Step)

### Option A - Build from this handoff (recommended)

1. Open Penpot -> create new project: `Office Suite KE`.
2. Create pages:
   - `00 Foundations`
   - `01 Components`
   - `02 Shell`
   - `03 Auth`
   - `04 Dashboards`
   - `05 Modules`
   - `06 Overlays`
3. In `00 Foundations`, create:
   - Color styles from section 1.1
   - Text styles from section 1.2
   - Effects (shadows) from section 1.4
4. In `01 Components`, create reusable components listed in section 3.
5. Assemble full screens using sections 4 and 5.
6. Publish components to a shared Penpot library.

### Option B - Import visual assets (if you generate PNG/SVG mockups later)

1. Export screen mockups from design source as SVG (preferred) or PNG.
2. In Penpot, use `Import` to bring files into `05 Modules` / `04 Dashboards`.
3. Convert repeated groups into components (`Create component`).
4. Replace flattened text with live text styles from `00 Foundations`.

### Quality Checklist before handoff

- Consistent spacing with 4/8/16 rhythm
- Accessible contrast for text and status chips
- Mobile/tablet/desktop variants for key screens
- Shared shell and component reuse (no duplicated ad-hoc variants)
- Role-specific navigation coverage validated against section 5

