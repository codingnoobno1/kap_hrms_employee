# Kapsons HRMS — Flutter employee app

A Flutter client for the Kapsons HRMS employee mobile API (`api/mobile/v1`), built with
BLoC. It mirrors the .NET MAUI employee app in `kapson/Vispl.HRManagement.EmployeeApp`
and talks to the same endpoints.

## Run it

Requires the Flutter SDK (built with Flutter 3.47 / Dart 3.13).

```bash
flutter pub get
flutter run
```

The API base URL defaults to `https://chair-bird-endangered-ultra.trycloudflare.com`.
Point it somewhere else at build time:

```bash
flutter run --dart-define=API_BASE_URL=https://your-server.example.com
```

To look at every screen without a server or an account, run the preview entry point. It is
the real UI over fake repositories (`tool/` is not part of the shipped app):

```bash
flutter run -t tool/preview_main.dart
```

```bash
flutter run -t tool/preview_main.dart --dart-define=PREVIEW_HR=true
```

The preview starts signed in (add `--dart-define=PREVIEW_SIGNED_OUT=true` to start on Sign in,
where any username and password works).

Screenshots of each screen are in [docs/screenshots](docs/screenshots). They were taken
from the preview's web build at 390×844, because the development machine has no CPU
virtualisation for the Android emulator. In the web build, emoji (leave-type icons) show as
boxes because the sandbox could not download the web emoji font. Android uses the system
emoji font.

Checks:

```bash
flutter analyze
```

```bash
flutter test
```

## Screens and endpoints

All paths are under `api/mobile/v1/`. Every list and detail screen has a loading skeleton,
an empty state, error-with-retry, pull-to-refresh, an offline state (stale data stays on
screen with a banner), and a "coming soon" state when the server answers
`501 FEATURE_NOT_READY`.

| Screen | Route | Endpoints |
| --- | --- | --- |
| Sign in | `/sign-in` | `POST auth/token` |
| Change password | `/change-password` | `POST auth/change-password` |
| Sign out (Menu) | — | `POST auth/revoke` |
| Session refresh (any screen) | — | `POST auth/refresh` |
| Home | `/` | `GET me/summary`, `GET me/interviews`, `GET notifications` (bell count) |
| Leave | `/leave` | `GET leave/balances`, `GET leave/requests`, `POST leave/requests/{id}/withdraw` |
| Apply leave | `/apply-leave` | `GET leave/balances`, `POST leave/requests/calculate`, `POST leave/requests` |
| Attendance | `/attendance` | `GET me/kpis/attendance?month=`, `GET attendance/me?from=&to=`, `GET me/app-settings`, `GET attendance/punch`, `POST attendance/punch` |
| Full month attendance | `/attendance-month` | `GET me/kpis/attendance?month=`, `GET attendance/me?from=&to=` |
| Attendance analytics | `/attendance-analytics` | `GET me/attendance/analytics?period=` |
| Notifications | `/notifications` | `GET notifications?cursor=`, `POST notifications/read`, `DELETE notifications/{id}` |
| Menu | `/menu` | `GET me/app-settings` (which rows HR switched on) |
| Employee profile | `/profile` | `GET me/summary` |
| Salary details | `/salary` | `GET me/salary` |
| Bank details | `/bank` | `GET me/bank-account` |
| Employee onboarding | `/onboarding` | `GET me/onboarding` |
| Appearance | `/settings/appearance` | none (stored on the device) |
| Manage (HR) | `/manage` | `GET recruitment/dashboard`, `GET recruitment/jobs`, `GET recruitment/applications?stage=`, `GET recruitment/applications/{id}`, `POST recruitment/applications/{id}/decision` |
| Interview status (HR) | `/interviews` | `GET recruitment/interviews?assignedToMeOnly=&status=` |

### Tabs

The bottom bar matches the MAUI app's tab bar:

- Employees: Home · Leave · Attendance · Menu.
- HR users (accounts with the `RECRUITMENT.VIEW` permission): Home · Manage · Interviews ·
  Menu. Leave and Attendance move into Menu. Manage and Interviews redirect to Home for
  anyone else.

## Structure

Feature-first, with `data` / `domain` / `presentation` layers inside each feature.

```
lib/
  main.dart                 Error boundary, DI, runApp
  app.dart                  MaterialApp.router; app-wide AuthBloc, ThemeCubit, UnreadCountCubit
  core/
    bloc/load_cubit.dart    LoadState<T> + LoadCubit<T>: the shared load/refresh/failure pattern
    config/                 AppConfig (base URL, allowed portals, timeouts)
    di/injection.dart       get_it registrations (`sl`)
    error/                  AppException types; ErrorReporter (global error handlers)
    json/json_reader.dart   Tolerant JSON access: missing/null/wrong-type fields never throw
    models/                 Shared models (Kpi, StatusInfo, InterviewItem, AppFeatures)
    network/                ApiClient (envelope, errors, idempotency), Dio, AuthInterceptor
    router/                 go_router setup, shell branches, auth redirect
    storage/                Secure token storage, device id, preferences
    theme/                  Tokens, palettes, light/dark ThemeData, ThemeCubit
    utils/formatters.dart   Dates, times, money, greetings
    widgets/                Buttons, text fields, cards, KPI tiles, skeletons, state views,
                            LoadStateView, snackbars, app bar, error widget
  features/
    auth/                   Sign in, change password, session (AuthBloc)
    home/                   Identity card, KPI tiles, quick actions, interview schedule
    attendance/             Tab, punch card, full month calendar, analytics
    leave/                  Balances, requests, withdraw, apply (calculate → submit)
    notifications/          List, paging, read, delete; the bell's unread count
    menu/                   Menu, profile, salary, bank, onboarding
    settings/               Appearance
    manage/                 HR: jobs, applicants, shortlist decisions
    interviews/             HR: interview status
    shell/                  Bottom navigation
test/                       Mirrors lib/; bloc_test + mocktail, widget tests
tool/preview_main.dart      Fake-data entry point for screenshots and design review
```

### How it fits together

- **Auth.** `AuthRepository` owns the session and publishes every change on
  `sessionChanges`. `AuthBloc` turns that into `unknown`, `unauthenticated`,
  `passwordChangeRequired` or `authenticated`, and the router redirects on it.
- **Network.** Two Dio instances: a plain one for token, refresh and revoke calls (and
  interceptor retries), and one with `AuthInterceptor`, which adds the bearer token,
  refreshes before expiry, and on a 401 refreshes once and retries. It is a
  `QueuedInterceptor`, so parallel 401s cause a single refresh (the server rotates refresh
  tokens). `ApiClient` sits on top: it unwraps the `{data, meta}` envelope, adds an
  `Idempotency-Key` to every POST, and maps failures to `AppException`s.
- **Errors.** One mapping, one rendering:
  - offline / 503 / 504 → `NetworkException`: offline state, or a banner over stale data.
  - 401 that survives refresh → `UnauthorizedException`: the session ends everywhere and
    the router goes to Sign in.
  - 403 → `AccessDeniedException`: a "No access" state.
  - 404 → `NotFoundException`.
  - 409 / 412 → `ConflictException`.
  - 501 → `FeatureNotReadyException`: a "Coming soon" state naming the module.
  - 400 → `ApiException` with the server's `errors` listed under the form.

  `ErrorReporter.install()` catches framework, platform and bloc errors, and
  `ErrorWidget.builder` replaces the red error screen with a calm placeholder. The app has
  no `print` calls.
- **Screens.** Each screen has its own cubit, mostly a `LoadCubit<T>` with one `fetch()`,
  and renders through `LoadStateView`. That widget handles loading, empty, error, offline,
  coming soon and pull-to-refresh the same way everywhere. Optional parts (the interview
  schedule, the punch card, the recruitment dashboard) load through `optional()`, so their
  failure never blanks the screen.
- **Writes.** A punch reuses its client event id, and a leave submit reuses its
  idempotency key on retry, so a dropped connection cannot record twice. Leave always goes
  calculate → submit with the server's signed token. Withdraw and shortlist/reject ask for
  confirmation.
- **Layout.** Every screen scrolls; tiles and rows grow with text instead of using fixed
  heights. System text scale is capped at 1.5× (`AppMediaQuery`). Widget tests render every
  screen on a 360×640 phone at 1.5× text, in light and dark, and fail on any overflow.

### Behaviour mirrored from the MAUI app

- Whitespace is stripped from the username. 400/401 on sign-in shows "That username and
  password do not match."; 403/423 shows the server's message.
- Only `Employee`, `Candidate` and `Hr` portal accounts may sign in
  (`AppConfig.allowedPortals`).
- `mustChangePassword` routes to Change password, which shows a live checklist of the rules
  (at least 10 characters, upper, lower, digit, symbol). The server returns a fresh token
  pair on success. If a server ever answers 204 instead, the app signs in again with the new
  password.
- Home hides KPI tiles the server marks unavailable. The Menu shows Salary, Bank and
  Onboarding only when HR has switched them on (`me/app-settings`).
- Sign out calls `auth/revoke` best effort, then clears local state even when offline.
