import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kapson_hr/core/di/injection.dart';
import 'package:kapson_hr/core/error/app_exception.dart';
import 'package:kapson_hr/core/network/api_client.dart';
import 'package:kapson_hr/core/router/app_router.dart';
import 'package:kapson_hr/core/router/routes.dart';
import 'package:kapson_hr/core/storage/preferences_store.dart';
import 'package:kapson_hr/core/theme/app_theme.dart';
import 'package:kapson_hr/core/theme/app_tokens.dart';
import 'package:kapson_hr/core/theme/theme_cubit.dart';
import 'package:kapson_hr/core/widgets/hr_logo.dart';
import 'package:kapson_hr/features/applicants/presentation/applicant_detail_sheet.dart';
import 'package:kapson_hr/features/applicants/presentation/applicants_page.dart';
import 'package:kapson_hr/features/applicants/presentation/invite_interview_sheet.dart';
import 'package:kapson_hr/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:kapson_hr/features/dashboard/presentation/dashboard_page.dart';
import 'package:kapson_hr/features/interviews/presentation/interviews_page.dart';
import 'package:kapson_hr/features/jobs/presentation/job_detail_sheet.dart';
import 'package:kapson_hr/features/jobs/presentation/manage_page.dart';
import 'package:kapson_hr/features/notifications/domain/notifications_repository.dart';
import 'package:kapson_hr/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:kapson_hr/features/notifications/presentation/pages/notifications_page.dart';
import 'package:kapson_hr/features/recruitment/domain/recruitment_models.dart';
import 'package:kapson_hr/features/recruitment/domain/recruitment_repository.dart';
import 'package:kapson_hr/features/settings/settings_pages.dart';
import 'package:kapson_hr/features/shell/app_shell.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

class _MemoryStore implements PreferencesStore {
  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {}
}

late MockRecruitmentRepository repo;

void _registerFakes() {
  repo = MockRecruitmentRepository();
  final upcoming = [interviewAt('9', DateTime.now().add(const Duration(days: 1))), ...interviews];
  when(() => repo.getDashboard()).thenAnswer((_) async => RecruitmentDashboard(
        kpis: dashboard.kpis,
        pipelineCounts: dashboard.pipelineCounts,
        upcomingInterviews: upcoming,
      ));
  when(() => repo.getApplications(stage: any(named: 'stage'))).thenAnswer((_) async => applications);
  when(() => repo.getApplications()).thenAnswer((_) async => applications);
  when(() => repo.getJobs()).thenAnswer((_) async => jobs);
  when(() => repo.getJob(any())).thenAnswer((_) async => JobDetail(
        job: jobs[2],
        responsibilities: const ['Web application development', 'Database design', 'API integration'],
        requirements: const ["Bachelor's in IT/Computer Science", '3+ years development'],
        publishedAt: DateTime(2024, 12, 12),
      ));
  when(() => repo.getApplication(any())).thenAnswer((_) async => ApplicationDetail(
        summary: applications[1],
        source: 'Careers page',
        documentCount: 2,
        rowVersion: 'RV',
        activity: [ActivityEntry(summary: 'Applied', actor: 'System', at: DateTime(2026, 10, 19))],
      ));
  when(() => repo.getCandidate(any())).thenAnswer((_) async => const CandidateProfile(
        email: 'priya@email.com',
        phone: '9876543210',
        skills: ['Retail operations', 'Inventory', 'Team leadership', 'Visual merchandising'],
        experienceYears: 4,
      ));
  when(() => repo.getInterviews(mineOnly: any(named: 'mineOnly'), status: any(named: 'status'))).thenAnswer((_) async => interviews);
  when(() => repo.getInterview(any())).thenAnswer((_) async => InterviewDetail(summary: interviews.first, panel: const ['Meera Shah']));

  final notificationsRepo = MockNotificationsRepository();
  when(() => notificationsRepo.list(cursor: any(named: 'cursor'))).thenAnswer((_) async => CursorPage(items: notifications));

  sl
    ..registerSingleton<RecruitmentRepository>(repo)
    ..registerSingleton<NotificationsRepository>(notificationsRepo);
}

void main() {
  setUp(_registerFakes);
  tearDown(sl.reset);

  final screens = <String, (Widget, String)>{
    'Home': (const DashboardPage(), 'Applicants Analytics'),
    'Manage': (const ManagePage(), 'Storage Manager'),
    'Interview Status': (const InterviewsPage(), 'Interview Schedule'),
    'Notifications': (const NotificationsPage(), 'New application'),
    'Stalled applicants': (const ApplicantsPage(filter: ApplicantFilter.pending, title: 'Stalled Applicants'), 'Priya Gupta'),
    'Profile': (const ProfilePage(), ': hr.michael'),
  };

  for (final MapEntry(key: name, value: (screen, expected)) in screens.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('$name renders on a 360×640 phone at 1.5× text (${brightness.name})', (tester) async {
        useSmallPhone(tester);
        await pumpScreen(tester, screen, textScale: 1.5, brightness: brightness);
        await settle(tester);
        expect(tester.takeException(), isNull);
        for (var i = 0; i < 15 && find.text(expected).evaluate().isEmpty; i++) {
          await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
          await tester.pump(const Duration(milliseconds: 60));
        }
        expect(find.text(expected), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('every header shows the HR logo and the unread count', (tester) async {
    await pumpScreen(tester, const DashboardPage());
    await settle(tester);
    expect(find.byType(HrLogo), findsOneWidget);
    expect(find.text('Management'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('Manage switches between Jobs, Applicants and Shortlisted', (tester) async {
    await pumpScreen(tester, const ManagePage());
    await settle(tester);
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('Expired'), findsOneWidget);

    await tester.tap(find.text('Applicants'));
    await settle(tester);
    expect(find.text('Rajesh Kumar'), findsWidgets);
    expect(find.text('Invite Interview'), findsWidgets);
  });

  testWidgets('applicant filters and search narrow the list', (tester) async {
    await pumpScreen(tester, const ApplicantsPage());
    await settle(tester);
    expect(find.text('Neha Singh'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Shortlisted'));
    await settle(tester);
    expect(find.text('Neha Singh'), findsNothing);
    expect(find.text('Rajesh Kumar'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.enterText(find.byType(TextField), 'neha');
    await settle(tester);
    expect(find.text('Neha Singh'), findsOneWidget);
    expect(find.text('Rajesh Kumar'), findsNothing);
  });

  testWidgets('a screen that cannot reach the server shows offline with retry', (tester) async {
    when(() => repo.getDashboard()).thenThrow(const NetworkException());
    await pumpScreen(tester, const DashboardPage());
    await settle(tester);
    expect(find.text("You're offline"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a 501 shows coming soon', (tester) async {
    when(() => repo.getInterviews(mineOnly: any(named: 'mineOnly'), status: any(named: 'status')))
        .thenThrow(const FeatureNotReadyException('Interviews'));
    await pumpScreen(tester, const InterviewsPage());
    await settle(tester);
    expect(find.text('Coming soon'), findsOneWidget);
  });

  group('sheets on a small phone at 1.5× text', () {
    Future<void> openSheet(WidgetTester tester, Future<void> Function(BuildContext) open) async {
      useSmallPhone(tester);
      await pumpScreen(
        tester,
        Builder(builder: (context) => Scaffold(body: Center(child: TextButton(onPressed: () => open(context), child: const Text('open'))))),
        textScale: 1.5,
      );
      await tester.tap(find.text('open'));
      await settle(tester);
      expect(tester.takeException(), isNull);
    }

    testWidgets('job details (reference 03)', (tester) async {
      await openSheet(tester, (c) => showJobDetail(c, jobs[2]));
      expect(find.text('View Job Details'), findsOneWidget);
      expect(find.text('Job Summary'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
    });

    testWidgets('applicant details (reference 07) with shortlist and reject', (tester) async {
      await openSheet(tester, (c) => showApplicantDetail(c, applications[1]));
      expect(find.text('Full Application Details'), findsOneWidget);
      expect(find.text(': priya@email.com'), findsOneWidget);
      for (var i = 0; i < 15 && find.text('Shortlist').evaluate().isEmpty; i++) {
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
        await settle(tester);
      }
      expect(find.text('Shortlist'), findsOneWidget);
      expect(find.text('Reject'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('invite to interview', (tester) async {
      await openSheet(tester, (c) => showInviteInterview(c, applications[1]));
      expect(find.text('Invite to Interview'), findsOneWidget);
      expect(find.text('Round 1 - Screening'), findsOneWidget);
      // Online by default, so the place is an optional meeting link.
      expect(find.text('Meeting link (optional)'), findsOneWidget);
      expect(find.text('Location'), findsNothing);
    });
  });

  testWidgets('Setting renders and changes the palette', (tester) async {
    useSmallPhone(tester);
    final theme = ThemeCubit(_MemoryStore());
    addTearDown(theme.close);
    await pumpScreen(tester, BlocProvider.value(value: theme, child: const SettingsPage()), textScale: 1.5);
    await settle(tester);
    await tester.tap(find.text('Navy'));
    await tester.pump();
    expect(theme.state.presetKey, 'navy');
  });

  group('shell', () {
    Future<void> pumpShell(WidgetTester tester, {double textScale = 1}) async {
      Widget page(String name) => Scaffold(body: Center(child: Text('$name page')));
      final router = GoRouter(
        initialLocation: Routes.home,
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) => AppShell(navigationShell: shell),
            branches: [
              StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, _) => page('Home'))]),
              StatefulShellBranch(routes: [GoRoute(path: Routes.manage, builder: (_, _) => page('Manage'))]),
              StatefulShellBranch(routes: [GoRoute(path: Routes.interviews, builder: (_, _) => page('Interviews'))]),
            ],
          ),
          GoRoute(path: Routes.applicants, builder: (_, s) => page('Applicants ${s.uri.queryParameters['filter']}')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBlocFor(hrSession)),
          BlocProvider<UnreadCountCubit>.value(value: unreadCubit()),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(ThemePreset.hr),
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    final bar = find.byType(HrTabBar);
    Finder tab(String label) => find.descendant(of: bar, matching: find.text(label));

    testWidgets('has Home, Manage, Interview Status, Menu and the centre button', (tester) async {
      await pumpShell(tester);
      for (final label in ['Home', 'Manage', 'Interview Status', 'Menu']) {
        expect(tab(label), findsOneWidget, reason: label);
      }
      expect(find.byTooltip('Quick actions'), findsOneWidget);

      await tester.tap(tab('Interview Status'));
      await tester.pumpAndSettle();
      expect(find.text('Interviews page'), findsOneWidget);
    });

    testWidgets('Menu opens the drawer (reference 05) and its links work', (tester) async {
      await pumpShell(tester);
      await tester.tap(tab('Menu'));
      await tester.pumpAndSettle();
      expect(find.text('Michael Brown'), findsOneWidget);
      expect(find.text('Stalled Applicants'), findsOneWidget);
      expect(find.text('Rejected Applicants'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Logout'), 100, scrollable: find.descendant(of: find.byType(Drawer), matching: find.byType(Scrollable)));
      expect(find.text('Logout'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Rejected Applicants'), -100, scrollable: find.descendant(of: find.byType(Drawer), matching: find.byType(Scrollable)));

      await tester.tap(find.text('Rejected Applicants'));
      await tester.pumpAndSettle();
      expect(find.text('Applicants rejected page'), findsOneWidget);
    });

    testWidgets('the bar fits a small phone at large text', (tester) async {
      useSmallPhone(tester);
      await pumpShell(tester, textScale: 1.5);
      expect(tester.takeException(), isNull);
    });
  });

  group('routing', () {
    test('drawer links open the right applicant list', () {
      expect(applicantsPageFor({'filter': 'pending'}).title, 'Stalled Applicants');
      expect(applicantsPageFor({'filter': 'rejected'}).filter, ApplicantFilter.rejected);
      expect(applicantsPageFor({'search': '1'}).searchFocus, isTrue);
      expect(applicantsPageFor({}).title, 'Applicants');
    });

    test('auth redirects', () {
      expect(authRedirect(AuthStatus.unauthenticated, Routes.manage), Routes.signIn);
      expect(authRedirect(AuthStatus.authenticated, Routes.signIn), Routes.home);
      expect(authRedirect(AuthStatus.passwordChangeRequired, Routes.home), Routes.changePassword);
      expect(authRedirect(AuthStatus.authenticated, Routes.applicants), isNull);
    });
  });

  test('HR status colours follow the visual map', () {
    expect(HrStatusColors.of('Shortlisted'), HrStatusColors.shortlisted);
    expect(HrStatusColors.of('Active'), HrStatusColors.active);
    expect(HrStatusColors.of('Draft'), HrStatusColors.draft);
    expect(HrStatusColors.of('Pending Review'), HrStatusColors.pending);
    expect(HrStatusColors.of('Rejected'), HrStatusColors.danger);
    expect(HrStatusColors.of('Expired'), HrStatusColors.danger);
    expect(HrStatusColors.of('Inactive'), HrStatusColors.inactive);
    expect(HrStatusColors.of('Something new'), isNull);
  });
}
