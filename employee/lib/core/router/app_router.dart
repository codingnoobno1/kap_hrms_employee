import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/attendance/presentation/pages/analytics_page.dart';
import '../../features/attendance/presentation/pages/attendance_page.dart';
import '../../features/attendance/presentation/pages/full_month_page.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/change_password/change_password_page.dart';
import '../../features/auth/presentation/sign_in/sign_in_page.dart';
import '../../features/auth/presentation/splash/splash_page.dart';
import '../../features/home/presentation/pages/company_information_page.dart';
import '../../features/home/presentation/pages/hiring_guide_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/interviews/presentation/pages/interviews_page.dart';
import '../../features/leave/presentation/pages/apply_leave_page.dart';
import '../../features/leave/presentation/pages/leave_page.dart';
import '../../features/manage/presentation/pages/applicant_filter_page.dart';
import '../../features/manage/presentation/pages/manage_page.dart';
import '../../features/menu/presentation/pages/menu_page.dart';
import '../../features/menu/presentation/pages/self_service_pages.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_wizard_page.dart';
import '../../features/presence/presentation/pages/approvals_page.dart';
import '../../features/presence/presentation/pages/corrections_pages.dart';
import '../../features/presence/presentation/pages/gate_pass_pages.dart';
import '../../features/presence/presentation/pages/going_out_page.dart';
import '../../features/presence/presentation/pages/on_duty_pages.dart';
import '../../features/search/presentation/search_page.dart';
import '../../features/settings/presentation/pages/security_settings_page.dart';
import '../../features/settings/presentation/pages/theme_settings_page.dart';
import '../../features/shell/presentation/app_shell.dart';
import 'routes.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter createRouter(AuthBloc authBloc) => GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: Routes.splash,
      refreshListenable: StreamListenable(authBloc.stream),
      redirect: (context, state) => authRedirect(
        authBloc.state.status,
        state.matchedLocation,
        isHr: authBloc.state.session?.isHr ?? false,
      ),
      routes: [
        GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
        GoRoute(path: Routes.signIn, builder: (_, _) => const SignInPage()),
        GoRoute(path: Routes.changePassword, builder: (_, _) => const ChangePasswordPage()),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(navigationShell: shell),
          // Order must match ShellBranch.
          branches: [
            StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, _) => const HomePage())]),
            StatefulShellBranch(routes: [GoRoute(path: Routes.leave, builder: (_, _) => const LeavePage())]),
            StatefulShellBranch(routes: [GoRoute(path: Routes.attendance, builder: (_, _) => const AttendancePage())]),
            StatefulShellBranch(routes: [GoRoute(path: Routes.menu, builder: (_, _) => const MenuPage())]),
            StatefulShellBranch(routes: [GoRoute(path: Routes.manage, builder: (_, _) => const ManagePage())]),
            StatefulShellBranch(routes: [GoRoute(path: Routes.interviews, builder: (_, _) => const InterviewsPage())]),
          ],
        ),
        GoRoute(path: Routes.notifications, builder: (_, _) => const NotificationsPage()),
        GoRoute(path: Routes.search, builder: (_, _) => const SearchPage()),
        GoRoute(path: Routes.company, builder: (_, _) => const CompanyInformationPage()),
        GoRoute(path: Routes.fullMonth, builder: (_, _) => const FullMonthPage()),
        GoRoute(path: Routes.analytics, builder: (_, _) => const AnalyticsPage()),
        GoRoute(path: Routes.applyLeave, builder: (_, _) => const ApplyLeavePage()),
        GoRoute(path: Routes.themeSettings, builder: (_, _) => const ThemeSettingsPage()),
        GoRoute(path: Routes.securitySettings, builder: (_, _) => const SecuritySettingsPage()),
        GoRoute(path: Routes.profile, builder: (_, _) => const ProfilePage()),
        GoRoute(path: Routes.salary, builder: (_, _) => const SalaryPage()),
        GoRoute(path: Routes.salarySlip, builder: (_, _) => const SalarySlipPage()),
        GoRoute(path: Routes.bank, builder: (_, _) => const BankDetailsPage()),
        GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingWizardPage(standalone: true)),
        GoRoute(path: Routes.joiningGuide, builder: (_, _) => const HiringGuidePage()),
        GoRoute(
          path: Routes.stalledApplicants,
          builder: (_, _) => const ApplicantFilterPage(title: 'Stalled Applicants'),
        ),
        GoRoute(
          path: Routes.rejectedApplicants,
          builder: (_, _) => const ApplicantFilterPage(title: 'Rejected Applicants', stage: 'Rejected'),
        ),
        GoRoute(path: Routes.gatePasses, builder: (_, _) => const MyGatePassesPage()),
        GoRoute(path: Routes.applyGatePass, builder: (_, _) => const ApplyGatePassPage()),
        GoRoute(path: Routes.goingOut, builder: (_, _) => const GoingOutPage()),
        GoRoute(path: Routes.declareOut, builder: (_, _) => const DeclareOutPage()),
        GoRoute(path: Routes.corrections, builder: (_, _) => const MyCorrectionsPage()),
        GoRoute(
          path: Routes.requestCorrection,
          builder: (_, state) => RequestCorrectionPage(date: state.extra is DateTime ? state.extra! as DateTime : null),
        ),
        GoRoute(path: Routes.onDuty, builder: (_, _) => const MyOnDutyPage()),
        GoRoute(path: Routes.applyOnDuty, builder: (_, _) => const ApplyOnDutyPage()),
        GoRoute(
          path: Routes.approvals,
          builder: (_, state) => ApprovalsPage(
            initial: ApprovalTab.values.where((t) => t.name == state.uri.queryParameters['tab']).firstOrNull ?? ApprovalTab.leave,
          ),
        ),
      ],
    );

const _authScreens = {Routes.splash, Routes.signIn};
const _hrOnly = {Routes.manage, Routes.interviews, Routes.stalledApplicants, Routes.rejectedApplicants};

/// Where the app may be for a given session state. Returns `null` to stay put.
@visibleForTesting
String? authRedirect(AuthStatus status, String location, {bool isHr = false}) {
  switch (status) {
    case AuthStatus.unknown:
      return location == Routes.splash ? null : Routes.splash;
    case AuthStatus.unauthenticated:
      return location == Routes.signIn ? null : Routes.signIn;
    case AuthStatus.passwordChangeRequired:
      return location == Routes.changePassword ? null : Routes.changePassword;
    case AuthStatus.authenticated:
      if (_authScreens.contains(location)) return Routes.home;
      // HR-only tabs are not reachable by deep link for everyone else.
      if (!isHr && _hrOnly.contains(location)) return Routes.home;
      return null;
  }
}

/// Adapts a stream to a [Listenable] so go_router re-runs `redirect` on each event.
class StreamListenable extends ChangeNotifier {
  StreamListenable(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
