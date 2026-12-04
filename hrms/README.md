# HR Management — Kapsons HR app (Flutter)

A Flutter app for Kapsons HR staff, built with BLoC. It follows the approved HR screen
references in `scopedocs/screen-references` (01–09) and the MAUI HR app
(`kapson/Vispl.HRManagement.Mobile`), and talks to the same mobile API (`api/mobile/v1`).
It is the HR counterpart of the employee app in `kapson_flutter_app`, and reuses that app's
core (API client, sign-in with token refresh, error handling, loading states).

Only **HR** portal accounts can sign in (as in the MAUI HR app). Employees use the
employee app.

![Home](docs/screenshots/01-home.jpg)

## Run it

Requires the Flutter SDK (built with Flutter 3.47 / Dart 3.13).

```bash
flutter pub get
flutter run
```

The API base URL defaults to the current tunnel in `lib/core/config/app_config.dart`.
Point it somewhere else at build time:

```bash
flutter run --dart-define=API_BASE_URL=https://your-server.example.com
```

To look at every screen without a server or an account, run the preview entry point. It is
the real UI over fake data, and starts signed in (`tool/` is not part of the shipped app):

```bash
flutter run -t tool/preview_main.dart
```

Checks:

```bash
flutter analyze
```

```bash
flutter test
```

## Screens

| Reference | Screen | Where | Endpoints (`api/mobile/v1/…`) |
| --- | --- | --- | --- |
| — | Sign in, change password | `/sign-in`, `/change-password` | `auth/token`, `auth/refresh`, `auth/change-password`, `auth/revoke` |
| 01 | Home: KPI tiles, Interview Schedule, Applicants Analytics | Home tab | `recruitment/dashboard`, `recruitment/applications` |
| 02 | Manage: Jobs · Applicants · Shortlisted | Manage tab | `recruitment/jobs`, `recruitment/jobs/{id}/status`, `recruitment/applications?stage=` |
| 03 | View Job Details | Job card → eye button | `recruitment/jobs/{id}` |
| 04 | Interview Schedule | Interview Status tab | `recruitment/interviews` |
| — | Interview details | Tap an interview card | `recruitment/interviews/{id}` |
| 05 | Navigation drawer | Menu tab | — |
| 06 | Stalled / Rejected Applicants, applicant search | Drawer → Recruitment, header search | `recruitment/applications` |
| 07 | Full Application Details, Shortlist / Reject | Applicant card → View Details | `recruitment/applications/{id}`, `recruitment/candidates/{id}`, `recruitment/applications/{id}/decision` |
| — | Invite to Interview | Applicant card → Invite Interview | `POST recruitment/interviews` |
| 08, 09 | Notifications: General · Interview Schedule | Header bell | `notifications`, `notifications/read`, `DELETE notifications/{id}`, `recruitment/interviews` |
| — | Profile, Setting (colours, dark mode, password, log out) | Drawer | — |

Every list and detail screen has a loading skeleton, an empty state, error-with-retry,
pull-to-refresh, an offline state (stale data stays on screen with a banner), and a
"coming soon" state when the server answers `501 FEATURE_NOT_READY`.

Screenshots of each screen are in [docs/screenshots](docs/screenshots). They were taken from
the preview's web build at 390×844 (this machine cannot run the Android emulator).

### Differences from the references, and why

- **Applicant cards** show the applied date and rating, not email and phone: the list
  endpoint does not return contact details, and fetching each candidate would cost one
  request per row. Email and phone are in the details sheet.
- **Applicant details** show email, phone, experience, skills, source, documents and recent
  activity. Gender, marital status, father's name and address (reference 07) are not in the
  mobile contract, so they are not shown rather than invented.
- **Job card actions**: the eye opens the details; the green button activates or deactivates
  the job (`jobs/{id}/status`). Editing and deleting a job are not offered: the mobile API
  has no delete, and the full job form lives on the HR portal.
- **"Stall Applicants"** in reference 06 is shown as **Stalled Applicants** (per the
  reference notes), listing applicants still awaiting a decision.
- **Analytics** "Job Title Wise" counts the first 50 applications the server returns;
  "Stage Wise" uses the server's pipeline counts.

## Look and feel

- Colours, status pills, KPI tiles and interview cards follow
  `scopedocs/screen-references/hr-mobile-visual-map.md` (blue `#3478ED`, cyan, amber, the
  pale-blue interview tint, the status colours).
- The logo (`lib/core/widgets/hr_logo.dart`) is the "H" and dot from the MAUI HR app's
  `Resources/AppIcon/appicon.svg`, drawn with the references' blue-to-cyan gradient, beside the
  "HR Management" wordmark.
- Bottom bar: Home · Manage · (centre button: quick actions) · Interview Status · Menu. Menu
  opens the drawer.
- Setting offers three palettes (HR Blue, Navy from the MAUI HR app, Teal) and light, dark or
  system mode.
- System text is capped at 1.5×. Widget tests render each screen on a 360×640 phone at 1.5×
  text in light and dark mode, and fail on any layout overflow.

## Structure

```
lib/
  main.dart, app.dart        Error boundary, DI, MaterialApp.router
  core/                      Shared with the employee app (API client, auth interceptor,
                             errors, JSON reader, load-state cubit and view, theme, widgets)
    config/app_config.dart   Base URL; HR-only portals
    di/injection.dart        get_it registrations
    router/                  Routes, shell branches, auth redirect
    theme/                   HR tokens, palettes, status colours
    widgets/hr_logo.dart     The logo
    widgets/hr_widgets.dart  Header, status pill, segmented tabs, key/value cards
    widgets/hr_kpi_tile.dart Reference 01's wave tile
  features/
    auth/                    Sign in, change password, session (AuthBloc)
    recruitment/             Models and repository for jobs, applications, interviews
    dashboard/               Home
    jobs/                    Manage tab, job card, job details sheet
    applicants/              Applicant list, details sheet, invite form
    interviews/              Interview Status tab, interview card and details
    notifications/           General and Interview Schedule tabs, unread count
    settings/                Profile, Setting
    shell/                   Header, bottom bar, drawer, quick actions
test/                        bloc_test + mocktail; widget tests for every screen
tool/preview_main.dart       Fake-data entry point
```
