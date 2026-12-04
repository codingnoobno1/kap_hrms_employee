import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/bloc/load_cubit.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/features/home/domain/home_models.dart';
import 'package:kapson_hrms/features/home/presentation/cubit/home_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

void main() {
  late MockHomeRepository repository;

  setUp(() => repository = MockHomeRepository());

  blocTest<HomeCubit, LoadState<HomeData>>(
    'loads the summary and the interview schedule',
    setUp: () {
      when(() => repository.getSummary()).thenAnswer((_) async => const HomeSummary(identity: identity, kpis: kpis));
      when(() => repository.getMyInterviews())
          .thenAnswer((_) async => InterviewSchedule(isInterviewer: true, interviews: [interview]));
    },
    build: () => HomeCubit(repository),
    act: (cubit) => cubit.load(),
    expect: () => [
      const LoadState<HomeData>(status: LoadStatus.loading),
      LoadState<HomeData>(
        status: LoadStatus.success,
        data: HomeData(
          summary: const HomeSummary(identity: identity, kpis: kpis),
          schedule: InterviewSchedule(isInterviewer: true, interviews: [interview]),
        ),
      ),
    ],
    verify: (cubit) => expect(cubit.state.data!.tiles.length, 3, reason: 'unavailable tiles are hidden'),
  );

  blocTest<HomeCubit, LoadState<HomeData>>(
    'still shows Home when the interview schedule fails',
    setUp: () {
      when(() => repository.getSummary()).thenAnswer((_) async => const HomeSummary(identity: identity));
      when(() => repository.getMyInterviews()).thenThrow(const NetworkException());
    },
    build: () => HomeCubit(repository),
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data!.schedule, isNull);
    },
  );

  blocTest<HomeCubit, LoadState<HomeData>>(
    'reports offline when the summary cannot be loaded',
    setUp: () {
      when(() => repository.getSummary()).thenThrow(const NetworkException());
      when(() => repository.getMyInterviews()).thenAnswer((_) async => const InterviewSchedule());
    },
    build: () => HomeCubit(repository),
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.error, isA<NetworkException>());
    },
  );

  blocTest<HomeCubit, LoadState<HomeData>>(
    'keeps the old data when a refresh fails',
    setUp: () {
      when(() => repository.getMyInterviews()).thenAnswer((_) async => const InterviewSchedule());
    },
    build: () => HomeCubit(repository),
    seed: () => const LoadState(
      status: LoadStatus.success,
      data: HomeData(summary: HomeSummary(identity: identity)),
    ),
    act: (cubit) {
      when(() => repository.getSummary()).thenThrow(const NetworkException());
      return cubit.refresh();
    },
    verify: (cubit) {
      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.data, isNotNull);
    },
  );
}
