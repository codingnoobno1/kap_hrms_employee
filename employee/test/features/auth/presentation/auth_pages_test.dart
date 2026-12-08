import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/features/auth/domain/entities/auth_session.dart';
import 'package:kapson_hrms/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:kapson_hrms/features/auth/presentation/change_password/change_password_page.dart';
import 'package:kapson_hrms/features/auth/presentation/change_password/cubit/change_password_cubit.dart';
import 'package:kapson_hrms/features/auth/presentation/sign_in/cubit/sign_in_cubit.dart';
import 'package:kapson_hrms/features/auth/presentation/sign_in/sign_in_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/pump.dart';

class _MockSignInCubit extends MockCubit<SignInState> implements SignInCubit {}

class _MockChangePasswordCubit extends MockCubit<ChangePasswordState> implements ChangePasswordCubit {}

const _forced = AuthSession(userName: 'emp1003', displayName: 'Asha', portal: 'Employee', mustChangePassword: true);

bool _obscured(WidgetTester tester, String label) {
  final field = tester.widget<TextField>(find.ancestor(of: find.text(label), matching: find.byType(TextField)));
  return field.obscureText;
}

void main() {
  group('SignInView', () {
    late _MockSignInCubit cubit;

    setUp(() {
      cubit = _MockSignInCubit();
      when(() => cubit.state).thenReturn(const SignInState());
      when(() => cubit.submit(
            userName: any(named: 'userName'),
            password: any(named: 'password'),
            tenant: any(named: 'tenant'),
            profile: any(named: 'profile'),
            rememberMe: any(named: 'rememberMe'),
          )).thenAnswer((_) async {});
    });

    Future<void> pump(WidgetTester tester, {double textScale = 1, Brightness brightness = Brightness.light}) =>
        pumpScreen(
          tester,
          BlocProvider<SignInCubit>.value(value: cubit, child: const SignInView()),
          textScale: textScale,
          brightness: brightness,
        );

    testWidgets('submits what was typed', (tester) async {
      await pump(tester);
      await tester.enterText(find.byKey(const Key('sign_in_username')), 'emp1003');
      await tester.enterText(find.byKey(const Key('sign_in_password')), 'secret');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Login'));
      await tester.tap(find.widgetWithText(FilledButton, 'Login'));

      verify(() => cubit.submit(
            userName: 'emp1003',
            password: 'secret',
            tenant: 'kapson',
            profile: 'Admin',
            rememberMe: false,
          )).called(1);
    });

    testWidgets('the password can be shown and hidden', (tester) async {
      await pump(tester);
      expect(tester.widget<TextField>(find.byKey(const Key('sign_in_password'))).obscureText, isTrue);

      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(tester.widget<TextField>(find.byKey(const Key('sign_in_password'))).obscureText, isFalse);

      await tester.tap(find.byTooltip('Hide password'));
      await tester.pump();
      expect(tester.widget<TextField>(find.byKey(const Key('sign_in_password'))).obscureText, isTrue);
    });

    testWidgets('shows the error', (tester) async {
      when(() => cubit.state).thenReturn(const SignInState(
        status: SignInStatus.failure,
        errorMessage: 'That username and password do not match.',
      ));
      await pump(tester);
      expect(find.text('That username and password do not match.'), findsOneWidget);
    });

    testWidgets('shows a busy button while signing in', (tester) async {
      when(() => cubit.state).thenReturn(const SignInState(status: SignInStatus.submitting));
      await pump(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    });

    for (final brightness in Brightness.values) {
      testWidgets('fits a 360×640 phone at 1.5× text ($brightness), keyboard open', (tester) async {
        useSmallPhone(tester);
        tester.view.viewInsets = const FakeViewPadding(bottom: 260 * 3);
        when(() => cubit.state).thenReturn(const SignInState(
          status: SignInStatus.failure,
          errorMessage: 'This account has not been given mobile access. Ask HR or your administrator to enable it.',
        ));
        await pump(tester, textScale: 1.5, brightness: brightness);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('ChangePasswordView', () {
    late _MockChangePasswordCubit cubit;

    setUp(() {
      cubit = _MockChangePasswordCubit();
      when(() => cubit.state).thenReturn(const ChangePasswordState());
    });

    Future<void> pump(WidgetTester tester, {double textScale = 1, AuthSession session = _forced}) => pumpScreen(
          tester,
          BlocProvider<ChangePasswordCubit>.value(value: cubit, child: const ChangePasswordView()),
          session: session,
          textScale: textScale,
        );

    testWidgets('ticks each rule as the new password is typed', (tester) async {
      await pump(tester);
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);

      await tester.enterText(find.widgetWithText(TextField, 'New password'), 'abc');
      await tester.pump();
      expect(find.bySemanticsLabel('A lowercase letter: met'), findsOneWidget);
      expect(find.bySemanticsLabel('A number: not met'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'New password'), 'Kapsons#2026');
      await tester.pump();
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(5));
    });

    testWidgets('warns while the confirmation does not match', (tester) async {
      await pump(tester);
      await tester.enterText(find.widgetWithText(TextField, 'New password'), 'Kapsons#2026');
      await tester.enterText(find.widgetWithText(TextField, 'Confirm new password'), 'Kapsons#20');
      await tester.pump();
      expect(find.text('The passwords do not match.'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Confirm new password'), 'Kapsons#2026');
      await tester.pump();
      expect(find.text('The passwords do not match.'), findsNothing);
    });

    testWidgets('every password field has its own show/hide toggle', (tester) async {
      await pump(tester);
      expect(find.byTooltip('Show password'), findsNWidgets(3));
      await tester.tap(find.byTooltip('Show password').first);
      await tester.pump();
      expect(_obscured(tester, 'Current password'), isFalse);
      expect(_obscured(tester, 'New password'), isTrue);
    });

    testWidgets('a forced change offers Sign out instead of Back', (tester) async {
      final bloc = authBlocFor(_forced);
      await pumpScreen(
        tester,
        BlocProvider<ChangePasswordCubit>.value(value: cubit, child: const ChangePasswordView()),
        authBloc: bloc,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
      verify(() => bloc.add(const AuthSignOutRequested())).called(1);
    });

    testWidgets('submits all three fields', (tester) async {
      when(() => cubit.submit(
            currentPassword: any(named: 'currentPassword'),
            newPassword: any(named: 'newPassword'),
            confirmPassword: any(named: 'confirmPassword'),
          )).thenAnswer((_) async {});
      await pump(tester);
      await tester.enterText(find.widgetWithText(TextField, 'Current password'), 'old');
      await tester.enterText(find.widgetWithText(TextField, 'New password'), 'Kapsons#2026');
      await tester.enterText(find.widgetWithText(TextField, 'Confirm new password'), 'Kapsons#2026');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Change password'));
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      verify(() => cubit.submit(currentPassword: 'old', newPassword: 'Kapsons#2026', confirmPassword: 'Kapsons#2026')).called(1);
    });

    testWidgets('fits a 360×640 phone at 1.5× text with server errors', (tester) async {
      useSmallPhone(tester);
      when(() => cubit.state).thenReturn(const ChangePasswordState(
        status: ChangePasswordStatus.failure,
        errorMessage: 'The password could not be changed.',
        errors: ['Incorrect password.', 'Passwords must have at least one non alphanumeric character.'],
      ));
      await pump(tester, textScale: 1.5);
      expect(tester.takeException(), isNull);
    });
  });
}
