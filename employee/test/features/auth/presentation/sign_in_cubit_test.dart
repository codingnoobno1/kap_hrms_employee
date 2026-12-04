import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/features/auth/domain/entities/auth_session.dart';
import 'package:kapson_hrms/features/auth/domain/repositories/auth_repository.dart';
import 'package:kapson_hrms/features/auth/presentation/sign_in/cubit/sign_in_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  blocTest<SignInCubit, SignInState>(
    'rejects empty fields without calling the server',
    build: () => SignInCubit(repository),
    act: (cubit) => cubit.submit(userName: '  ', password: ''),
    expect: () => [
      const SignInState(
        status: SignInStatus.failure,
        errorMessage: 'Enter your username and password.',
      ),
    ],
    verify: (_) => verifyNever(
      () => repository.signIn(userName: any(named: 'userName'), password: any(named: 'password')),
    ),
  );

  blocTest<SignInCubit, SignInState>(
    'emits submitting then success',
    setUp: () => when(() => repository.signIn(userName: 'emp1003', password: 'secret'))
        .thenAnswer((_) async => const AuthSession(
              userName: 'emp1003',
              displayName: 'Asha',
              portal: 'Employee',
            )),
    build: () => SignInCubit(repository),
    act: (cubit) => cubit.submit(userName: 'emp1003', password: 'secret'),
    expect: () => [
      const SignInState(status: SignInStatus.submitting),
      const SignInState(status: SignInStatus.success),
    ],
  );

  blocTest<SignInCubit, SignInState>(
    'shows the repository error message',
    setUp: () => when(() => repository.signIn(userName: 'emp1003', password: 'wrong'))
        .thenThrow(const UnauthorizedException('That username and password do not match.')),
    build: () => SignInCubit(repository),
    act: (cubit) => cubit.submit(userName: 'emp1003', password: 'wrong'),
    expect: () => [
      const SignInState(status: SignInStatus.submitting),
      const SignInState(
        status: SignInStatus.failure,
        errorMessage: 'That username and password do not match.',
      ),
    ],
  );
}
