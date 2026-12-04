import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/applicants/presentation/applicants_page.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/change_password/change_password_page.dart';
import '../../features/auth/presentation/sign_in/sign_in_page.dart';
import '../../features/auth/presentation/splash/splash_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/interviews/presentation/interviews_page.dart';
import '../../features/jobs/presentation/manage_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/recruitment/domain/recruitment_models.dart';
import '../../features/settings/settings_pages.dart';
import '../../features/shell/app_shell.dart';
import 'routes.dart';

GoRouter createRouter(AuthBloc authBloc) => GoRouter(
      initialLocation: Routes.splash,
      refreshListenable: StreamListenable(authBloc.stream),
      redirect: (context, state) => authRedirect(authBloc.state.status, state.matchedLocation),
      routes: [
        GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
        GoRoute(path: Routes.signIn, builder: (_, _) => const SignInPage()),
        GoRoute(path: Routes.changePassword, builder: (_, _) => const ChangePasswordPage()),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(navigationShell: shell),
          // Order must match ShellBranch.
          branches: [
            StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, _) => const DashboardPage())]),
            StatefulShellBranch(routes: [GoRoute(path: Routes.manage, builder: (_, _) => const ManagePage())]),
            StatefulShellBranch(routes: [GoRoute(path: Routes.interviews, builder: (_, _) => const InterviewsPage())]),
          ],
        ),
        GoRoute(path: Routes.notifications, builder: (_, _) => const NotificationsPage()),
        GoRoute(
          path: Routes.applicants,
          builder: (_, state) => applicantsPageFor(state.uri.queryParameters),
        ),
        GoRoute(path: Routes.profile, builder: (_, _) => const ProfilePage()),
        GoRoute(path: Routes.settings, builder: (_, _) => const SettingsPage()),
      ],
    );

/// `/applicants?filter=pending|rejected&search=1`.
@visibleForTesting
ApplicantsPage applicantsPageFor(Map<String, String> query) => switch (query['filter']) {
      'pending' => const ApplicantsPage(filter: ApplicantFilter.pending, title: 'Stalled Applicants'),
      'rejected' => const ApplicantsPage(filter: ApplicantFilter.rejected, title: 'Rejected Applicants'),
      _ => ApplicantsPage(searchFocus: query['search'] == '1'),
    };

/// Where the app may be for a given session state. Returns `null` to stay put.
@visibleForTesting
String? authRedirect(AuthStatus status, String location) {
  switch (status) {
    case AuthStatus.unknown:
      return location == Routes.splash ? null : Routes.splash;
    case AuthStatus.unauthenticated:
      return location == Routes.signIn ? null : Routes.signIn;
    case AuthStatus.passwordChangeRequired:
      return location == Routes.changePassword ? null : Routes.changePassword;
    case AuthStatus.authenticated:
      return location == Routes.splash || location == Routes.signIn ? Routes.home : null;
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
