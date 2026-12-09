# Figma HR App Screen Catalog (Extracted from `20261209-0751-16.4597734.mp4`)

| # | Timestamp | Screen Label | Reference Asset | Mapped Flutter Screen |
|---|---|---|---|---|
| 01 | `00:02–00:05` | **HR Home Dashboard** (3 KPIs: Pending Review, Shortlisted, Total Jobs · Interview Schedule · Applicants Analytics) | `35-hr-home.png` | `lib/features/manage/presentation/pages/hr_dashboard_page.dart` |
| 02 | `00:00, 00:06` | **Manage — Jobs Tab** (Jobs / Applicants / Shortlisted segmented tabs, job cards with Draft/Active/Closed pills) | `36-manage-jobs.png` | `lib/features/manage/presentation/pages/manage_page.dart` |
| 03 | `00:07–00:09` | **Manage — Applicants Tab** (Filter bar, candidate card with Email/Phone/Remarks/Documents, `View Details` / `Shortlist` / `Reject`) | `39-manage-applicants.png` | `lib/features/manage/presentation/pages/manage_page.dart` |
| 04 | `00:10–00:12, 00:16–00:18` | **Full Application Details Modal** (Personal Info, Professional Details, Local & Permanent Address, Cover Letter, Documents) | `40-applicant-detail.png` | `lib/features/manage/presentation/widgets/recruitment_sheets.dart` |
| 05 | `00:13–00:15, 00:19, 00:24` | **Manage — Shortlisted Tab** (`Shortlisted by Admin` badge, `View Details` / `Send Interview` / `Reject`) | `41-manage-shortlisted.png` | `lib/features/manage/presentation/pages/manage_page.dart` |
| 06 | `00:20–00:23` | **Schedule Interview Modal** (Round, Date, Time, Mode, Meeting Link/Location, Email/SMS/CC/ICS checkboxes, Confirmation checkbox, `Send Invite ✈`) | `figma-06-schedule-interview` | `lib/features/manage/presentation/widgets/recruitment_sheets.dart` |

## Pipeline Flow Applied
1. **Applicants → `Shortlist`**: Moves candidate to `Shortlisted` (no onboarding app email yet).
2. **Shortlisted → `Send Interview` (`Schedule Interview` Modal → `Send Invite ✈`)**: Schedules interview, moves stage to `Interviewing`, and **auto-emails branded Kapsons Interview Invite with Meeting Link / Date / Time / Mode**.
3. **After Interview → `Accept & Send App Invite`**: Moves candidate to `Offer` (Accepted), initializes 9-step onboarding, generates `KAP-ONB-XXXX` + temporary password, and **auto-emails branded Kapsons Android App Download + Onboarding Credentials**.
