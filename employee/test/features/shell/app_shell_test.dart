import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kapson_hrms/core/router/app_router.dart';
import 'package:kapson_hrms/core/router/routes.dart';
import 'package:kapson_hrms/core/theme/app_theme.dart';
import 'package:kapson_hrms/core/theme/app_tokens.dart';
import 'package:kapson_hrms/features/auth/domain/entities/auth_session.dart';
import 'package:kapson_hrms/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:kapson_hrms/features/home/presentation/cubit/work_phase_cubit.dart';
import 'package:kapson_hrms/features/menu/domain/self_service_models.dart';
import 'package:kapson_hrms/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:kapson_hrms/features/shell/presentation/app_shell.dart';

import '../../helpers/pump.dart';

/// The real shell around placeholder tab pages.
Future<void> _pumpShell(WidgetTester tester, AuthSession session, {double textScale = 1, Onboarding? phase}) async {
  Widget page(String name) => Scaffold(body: Center(child: Text('$name page')));
  final router = GoRouter(
    initialLocation: Routes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, _) => page('Home'))]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.leave, builder: (_, _) => page('Leave'))]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.attendance, builder: (_, _) => page('Attendance'))]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.menu, builder: (_, _) => page('Menu'))]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.manage, builder: (_, _) => page('Manage'))]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.interviews, builder: (_, _) => page('Interviews'))]),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>.value(value: authBlocFor(session)),
      BlocProvider<UnreadCountCubit>.value(value: unreadCubit()),
      if (phase != null) BlocProvider<WorkPhaseCubit>.value(value: WorkPhaseCubit(null, initial: phase)),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light(ThemePreset.kapsons),
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

final _bar = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_EmployeeTabBar');

Finder _tab(String label) => find.descendant(of: _bar, matching: find.text(label));

void main() {
  testWidgets('employees get Home, Leave, Attendance and Menu', (tester) async {
    await _pumpShell(tester, employeeSession);

    for (final label in ['Home', 'Leave', 'Attendance', 'Menu']) {
      expect(_tab(label), findsOneWidget, reason: label);
    }
    expect(_tab('Manage'), findsNothing);
    expect(_tab('Interviews'), findsNothing);
    expect(find.text('Home page'), findsOneWidget);
  });

  testWidgets('someone still joining gets Yours and With HR instead of Leave and Attendance', (tester) async {
    await _pumpShell(
      tester,
      employeeSession,
      phase: const Onboarding(hasOnboarding: true, stage: 'InProgress'),
    );

    for (final label in ['Home', 'Yours', 'With HR', 'Menu']) {
      expect(_tab(label), findsOneWidget, reason: label);
    }
    expect(_tab('Leave'), findsNothing);
    expect(_tab('Attendance'), findsNothing);

    await tester.tap(_tab('Yours'));
    await tester.pumpAndSettle();
    expect(find.text('Home page'), findsOneWidget);
    expect(_tab('Yours'), findsOneWidget);
  });

  testWidgets('HR users get Manage and Interviews instead of Leave and Attendance', (tester) async {
    await _pumpShell(tester, hrSession);

    for (final label in ['Home', 'Manage', 'Interviews', 'Menu']) {
      expect(_tab(label), findsOneWidget, reason: label);
    }
    expect(_tab('Leave'), findsNothing);
    expect(_tab('Attendance'), findsNothing);
  });

  testWidgets('tapping a tab switches page and keeps the bar', (tester) async {
    await _pumpShell(tester, employeeSession);

    await tester.tap(_tab('Attendance'));
    await tester.pumpAndSettle();
    expect(find.text('Attendance page'), findsOneWidget);

    await tester.tap(_tab('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Menu page'), findsOneWidget);
    expect(_bar, findsOneWidget);
    expect(find.byTooltip('Quick actions'), findsOneWidget);
  });

  testWidgets('the bar fits a small phone at large text', (tester) async {
    useSmallPhone(tester);
    await _pumpShell(tester, hrSession, textScale: 1.5);
    expect(_tab('Interviews'), findsOneWidget);
  });

  testWidgets('the + button opens the quick actions', (tester) async {
    await _pumpShell(tester, employeeSession);

    await tester.tap(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();
    expect(find.text('Apply Gate Pass'), findsOneWidget);
    expect(find.text('Attendance correction'), findsOneWidget);
  });

  test('destinationsFor matches the MAUI tab swap', () {
    expect(destinationsFor(isHr: false), [ShellBranch.home, ShellBranch.leave, ShellBranch.attendance, ShellBranch.menu]);
    expect(destinationsFor(isHr: false, boarding: true), [ShellBranch.home, ShellBranch.home, ShellBranch.home, ShellBranch.menu]);
    expect(destinationsFor(isHr: true), [ShellBranch.home, ShellBranch.manage, ShellBranch.interviews, ShellBranch.menu]);
  });

  group('authRedirect', () {
    test('keeps employees out of HR-only tabs', () {
      expect(authRedirect(AuthStatus.authenticated, Routes.manage), Routes.home);
      expect(authRedirect(AuthStatus.authenticated, Routes.manage, isHr: true), isNull);
    });

    test('sends each auth state to its screen', () {
      expect(authRedirect(AuthStatus.unknown, Routes.home), Routes.splash);
      expect(authRedirect(AuthStatus.unauthenticated, Routes.leave), Routes.signIn);
      expect(authRedirect(AuthStatus.passwordChangeRequired, Routes.home), Routes.changePassword);
      expect(authRedirect(AuthStatus.authenticated, Routes.signIn), Routes.home);
      expect(authRedirect(AuthStatus.authenticated, Routes.changePassword), isNull);
    });
  });
}
