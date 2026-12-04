import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/theme/app_theme.dart';
import 'package:kapson_hrms/core/theme/app_tokens.dart';
import 'package:kapson_hrms/features/auth/domain/entities/auth_session.dart';
import 'package:kapson_hrms/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:kapson_hrms/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockUnreadCountCubit extends MockCubit<int> implements UnreadCountCubit {}

const employeeSession = AuthSession(
  userName: 'emp1003',
  displayName: 'Asha Rao',
  portal: 'Employee',
  permissions: ['LEAVE.APPLY'],
);

const hrSession = AuthSession(
  userName: 'hr01',
  displayName: 'Meera Shah',
  portal: 'Hr',
  permissions: ['RECRUITMENT.VIEW'],
);

MockAuthBloc authBlocFor(AuthSession session) {
  final bloc = MockAuthBloc();
  when(() => bloc.state).thenReturn(AuthState.fromSession(session));
  return bloc;
}

MockUnreadCountCubit unreadCubit([int count = 0]) {
  final cubit = MockUnreadCountCubit();
  when(() => cubit.state).thenReturn(count);
  when(() => cubit.refresh()).thenAnswer((_) async {});
  return cubit;
}

/// A 360×640 phone.
void useSmallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360 * 3, 640 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Pumps [child] in the app theme with the global providers, at [textScale].
Future<void> pumpScreen(
  WidgetTester tester,
  Widget child, {
  AuthSession session = employeeSession,
  double textScale = 1.0,
  Brightness brightness = Brightness.light,
  AuthBloc? authBloc,
}) async {
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc ?? authBlocFor(session)),
        BlocProvider<UnreadCountCubit>.value(value: unreadCubit(2)),
      ],
      child: MaterialApp(
        theme: brightness == Brightness.light ? AppTheme.light(ThemePreset.kapsons) : AppTheme.dark(ThemePreset.kapsons),
        builder: (context, inner) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: inner!,
        ),
        home: child,
      ),
    ),
  );
}

/// Lets futures resolve and frames build without waiting for looping animations.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
