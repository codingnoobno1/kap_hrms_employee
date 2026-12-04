import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/features/auth/domain/entities/auth_session.dart';
import 'package:kapson_hrms/features/auth/domain/repositories/auth_repository.dart';
import 'package:kapson_hrms/features/auth/presentation/change_password/cubit/change_password_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

const _good = 'N3w-Passw0rd!';

void main() {
  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'rejects mismatched confirmation',
    build: () => ChangePasswordCubit(repository),
    act: (cubit) => cubit.submit(
      currentPassword: 'old',
      newPassword: _good,
      confirmPassword: '${_good}x',
    ),
    expect: () => [
      const ChangePasswordState(
        status: ChangePasswordStatus.failure,
        errorMessage: 'The new passwords do not match.',
      ),
    ],
  );

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'lists unmet password rules',
    build: () => ChangePasswordCubit(repository),
    act: (cubit) =>
        cubit.submit(currentPassword: 'old', newPassword: 'short', confirmPassword: 'short'),
    expect: () => [
      const ChangePasswordState(
        status: ChangePasswordStatus.failure,
        errorMessage: 'The new password does not meet the rules.',
        errors: ['At least 10 characters', 'An uppercase letter', 'A number', 'A symbol'],
      ),
    ],
  );

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'changes the password',
    setUp: () => when(
      () => repository.changePassword(currentPassword: 'old', newPassword: _good),
    ).thenAnswer(
      (_) async => const AuthSession(userName: 'emp1003', displayName: 'Asha', portal: 'Employee'),
    ),
    build: () => ChangePasswordCubit(repository),
    act: (cubit) =>
        cubit.submit(currentPassword: 'old', newPassword: _good, confirmPassword: _good),
    expect: () => [
      const ChangePasswordState(status: ChangePasswordStatus.submitting),
      const ChangePasswordState(status: ChangePasswordStatus.success),
    ],
  );

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'shows server-side rule errors',
    setUp: () => when(
      () => repository.changePassword(currentPassword: 'wrong', newPassword: _good),
    ).thenThrow(const ApiException(
      'The password could not be changed.',
      statusCode: 400,
      errors: ['Incorrect password.'],
    )),
    build: () => ChangePasswordCubit(repository),
    act: (cubit) =>
        cubit.submit(currentPassword: 'wrong', newPassword: _good, confirmPassword: _good),
    expect: () => [
      const ChangePasswordState(status: ChangePasswordStatus.submitting),
      const ChangePasswordState(
        status: ChangePasswordStatus.failure,
        errorMessage: 'The password could not be changed.',
        errors: ['Incorrect password.'],
      ),
    ],
  );
}
