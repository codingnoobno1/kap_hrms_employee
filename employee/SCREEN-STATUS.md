# Kapsons Flutter app — screens and widgets vs scope

Scope: `kapson/docs/employee-app/employee-app.md` (EMP screens) and `kapson/docs/employee-app/widgets.md` (EW widgets).
Designs: `scopedocs/app2/1–7.png`. Checked 2026-11-04.

Legend: ✅ built · 🆕 built today · ❌ missing, can build now · ⛔ server has no module yet (API returns 501) · — dropped in scope

## Screens (37 in scope)

| ID | Screen | Design | Status |
|---|---|---|---|
| EMP-001 | Splash and session restore | | ✅ |
| EMP-002 | Sign in | | ✅ |
| EMP-003 | Tenant resolve | | ⏸ not built: only needed for multi-company sign-in; Kapsons is one company |
| EMP-004 | Biometric unlock | | 🆕 Menu → App Lock; asks at launch and after 30 s in the background |
| EMP-005 | Forced update / maintenance | | 🆕 checked at launch and on resume; server settings `MobileApi:MaintenanceMessage` and `MobileApi:UpdateUrl` |
| EMP-010 | Home | 5.png | ✅ (🆕 real QR code, tap to enlarge, profile photo) |
| EMP-011 | Projects tab | 1, 5, 6, 7.png | — dropped (no Projects module); Leave tab is in its place |
| EMP-012 | Attendance | 6.png | ✅ |
| EMP-013 | Menu | 1.png | ✅ |
| EMP-014 | Leave | | ✅ |
| EMP-020 | Full Month Attendance | 7.png | ✅ with Download / Email report |
| EMP-021 | Day detail | | 🆕 tap a day row or calendar cell: times, punches, exceptions, Request a correction |
| EMP-022 | Punch in / out | | ✅ |
| EMP-023 | Attendance correction request | | ✅ |
| EMP-024 | My corrections | | ✅ |
| EMP-025 | Attendance analytics | | ✅ |
| EMP-030 | Apply Leave | | ✅ |
| EMP-031 | Leave review and confirm | | ✅ (Check days panel) |
| EMP-032 | Leave History | 4.png | ✅ |
| EMP-033 | Leave request detail | | ✅ with Withdraw |
| EMP-035 | Leave Pending for Approval | | ✅ |
| EMP-036 | Leave decision | | ✅ approve / reject / cancel with reason |
| EMP-040 | Employee Profile | 2.png | ✅ |
| EMP-041 | Update Profile | 2.png | ✅ |
| EMP-042 | Employee Onboarding | | ✅ (shown when HR switches it on) |
| EMP-043 | Salary Details | 3.png | ✅ |
| EMP-044 | Bank Details | | ✅ |
| EMP-050 | Apply Gate Pass | 1.png | ✅ |
| EMP-051 | My gate passes | | ✅ |
| EMP-052 | Gate pass QR | | ✅ |
| EMP-053 | Going out / back | | ✅ |
| EMP-054 | Passes pending my approval | | ✅ |
| EMP-060 | Notifications | | ✅ |
| EMP-061 | Notification detail | | ✅ |
| EMP-062 | Search | all designs | 🆕 screens for everyone; people, jobs, applicants for HR |
| EMP-063 | Quick actions (+) | all designs | ✅ |
| EMP-064 | Settings and preferences | | ✅ Appearance only · ⛔ language/notification preferences API not built |
| EMP-065 | Sign out and device list | | ✅ Sign out · ⛔ device list API not built |

Extra screens the app also has (HR): Manage (jobs, applicants), Interviews, On Duty (apply, mine, approve), Corrections approval.

Home tiles in 5.png: **Active Projects** and **Performance** are dropped in scope §9.1 (no module); the server sends Present Days, Leave Balance and the other available tiles.

## Widgets (EW-001 – EW-105)

All shell, sheet, menu, KPI, stats, attendance, leave, record/money, pass, form and state widgets exist, except:

| ID | Widget | Status |
|---|---|---|
| EW-001/003 | Search circle in the top bar | 🆕 |
| EW-031 | Identity QR | 🆕 was an icon, now a real QR |
| EW-032 | Avatar with photo | 🆕 photo when set, initials otherwise |
| EW-035 | Unavailable tile overlay | 🆕 greyed, em dash, the server's reason |
| EW-105 | Offline banner | 🆕 pinned strip with "Last updated" time when a refresh fails |

## Remaining

EMP-003 company code at sign-in: only if more companies will use the app.

Blocked on the server (needs backend work first): preferences, notification preferences, device list.
