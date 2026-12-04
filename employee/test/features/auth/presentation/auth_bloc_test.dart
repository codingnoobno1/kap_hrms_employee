import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/features/auth/domain/entities/auth_session.dart';
import 'package:kapson_hrms/features/auth/domain/repositories/auth_repository.dart';
import 'package:kapson_hrms/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

const _session = AuthSession(userName: 'emp1003', displayName: 'Asha Rao', portal: 'Employee');
const _forcedSession = AuthSession(
  userName: 'emp1003',
  displayName: 'Asha Rao',
  portal: 'Employee',
  mustChangePassword: true,
);

void main() {
  late _MockAuthRepository repository;
  late StreamController<AuthSession?> changes;

  setUp(() {
    repository = _MockAuthRepository();
    changes = StreamController<AuthSession?>.broadcast();
    when(() => repository.sessionChanges).thenAnswer((_) => changes.stream);
  });

  tearDown(() => changes.close());

  test('starts in the unknown state', () {
    expect(AuthBloc(repository: repository).state, const AuthState.unknown());
  });

  group('AuthStarted', () {
    blocTest<AuthBloc, AuthState>(
      'emits unauthenticated when there is no stored session',
      setUp: () => when(() => repository.restoreSession()).thenAnswer((_) async => null),
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [const AuthState.unauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'emits authenticated with the restored session',
      setUp: () => when(() => repository.restoreSession()).thenAnswer((_) async => _session),
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [AuthState.fromSession(_session)],
      verify: (bloc) => expect(bloc.state.status, AuthStatus.authenticated),
    );

    blocTest<AuthBloc, AuthState>(
      'emits passwordChangeRequired when the restored session must change its password',
      setUp: () =>
          when(() => repository.restoreSession()).thenAnswer((_) async => _forcedSession),
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(const AuthStarted()),
      verify: (bloc) {
        expect(bloc.state.status, AuthStatus.passwordChangeRequired);
        expect(bloc.state.session, _forcedSession);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'treats a failed restore as signed out',
      setUp: () => when(() => repository.restoreSession())
          .thenThrow(const NetworkException()),
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [const AuthState.unauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'follows session changes: forced change, then changed, then signed out',
      setUp: () => when(() => repository.restoreSession()).thenAnswer((_) async => null),
      build: () => AuthBloc(repository: repository),
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await Future<void>.delayed(Duration.zero);
        changes.add(_forcedSession);
        await Future<void>.delayed(Duration.zero);
        changes.add(_session);
        await Future<void>.delayed(Duration.zero);
        changes.add(null);
      },
      expect: () => [
        const AuthState.unauthenticated(),
        AuthState.fromSession(_forcedSession),
        AuthState.fromSession(_session),
        const AuthState.unauthenticated(),
      ],
    );
  });

  group('AuthSignOutRequested', () {
    blocTest<AuthBloc, AuthState>(
      'signs out through the repository and emits unauthenticated',
      setUp: () => when(() => repository.signOut()).thenAnswer((_) async {}),
      build: () => AuthBloc(repository: repository),
      seed: () => AuthState.fromSession(_session),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => [const AuthState.unauthenticated()],
      verify: (_) => verify(() => repository.signOut()).called(1),
    );
  });
}
