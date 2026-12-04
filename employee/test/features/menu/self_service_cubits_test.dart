import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/bloc/load_cubit.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/core/models/common_models.dart';
import 'package:kapson_hrms/features/home/domain/home_models.dart';
import 'package:kapson_hrms/features/menu/domain/self_service_models.dart';
import 'package:kapson_hrms/features/menu/presentation/cubit/self_service_cubits.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

void main() {
  late MockSelfServiceRepository repository;
  late MockHomeRepository home;

  setUp(() {
    repository = MockSelfServiceRepository();
    home = MockHomeRepository();
  });

  blocTest<MenuCubit, LoadState<AppFeatures>>(
    'MenuCubit loads which rows HR switched on',
    setUp: () => when(() => repository.getAppFeatures()).thenAnswer((_) async => const AppFeatures(showSalaryDetails: true)),
    build: () => MenuCubit(repository),
    act: (cubit) => cubit.load(),
    expect: () => [
      const LoadState<AppFeatures>(status: LoadStatus.loading),
      const LoadState<AppFeatures>(status: LoadStatus.success, data: AppFeatures(showSalaryDetails: true)),
    ],
  );

  blocTest<ProfileCubit, LoadState<EmployeeProfile>>(
    'ProfileCubit takes the identity from the home summary and the contact from profile',
    setUp: () {
      when(() => home.getSummary()).thenAnswer((_) async => const HomeSummary(identity: identity));
      when(() => repository.getOwnProfile()).thenAnswer((_) async => const OwnProfile(email: 'asha@kapsons.com', phone: '9876543210'));
    },
    build: () => ProfileCubit(home, repository),
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.data!.identity, identity);
      expect(cubit.state.data!.contact?.email, 'asha@kapsons.com');
    },
  );

  blocTest<SalaryCubit, LoadState<SalaryDetails>>(
    'SalaryCubit loads the salary structure',
    setUp: () => when(() => repository.getSalary()).thenAnswer((_) async => const SalaryDetails(isConfigured: true, netMonthly: 42000)),
    build: () => SalaryCubit(repository),
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(cubit.state.data!.netMonthly, 42000),
  );

  blocTest<SalaryCubit, LoadState<SalaryDetails>>(
    'SalaryCubit reports a module that is not ready',
    setUp: () => when(() => repository.getSalary()).thenThrow(const FeatureNotReadyException('Payroll')),
    build: () => SalaryCubit(repository),
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(
      cubit.state.error,
      isA<FeatureNotReadyException>().having((e) => e.module, 'module', 'Payroll'),
    ),
  );

  blocTest<BankAccountCubit, LoadState<BankAccount>>(
    'BankAccountCubit loads the masked account',
    setUp: () => when(() => repository.getBankAccount())
        .thenAnswer((_) async => const BankAccount(hasAccount: true, maskedAccountNumber: 'XXXX1234')),
    build: () => BankAccountCubit(repository),
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(cubit.state.data!.maskedAccountNumber, 'XXXX1234'),
  );

  blocTest<OnboardingCubit, LoadState<Onboarding>>(
    'OnboardingCubit reports access denied',
    setUp: () => when(() => repository.getOnboarding()).thenThrow(const AccessDeniedException()),
    build: () => OnboardingCubit(repository),
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(cubit.state.error, isA<AccessDeniedException>()),
  );
}
