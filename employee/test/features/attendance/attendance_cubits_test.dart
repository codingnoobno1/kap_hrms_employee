import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/bloc/load_cubit.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/core/models/common_models.dart';
import 'package:kapson_hrms/features/attendance/domain/attendance_models.dart';
import 'package:kapson_hrms/features/attendance/presentation/cubit/attendance_cubits.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

void main() {
  late MockAttendanceRepository repository;
  final now = DateTime(2026, 11, 3, 10);
  DateTime clock() => now;

  setUpAll(() {
    registerFallbackValue(DateTime(2000));
    registerFallbackValue(AnalyticsPeriod.thisMonth);
  });

  setUp(() {
    repository = MockAttendanceRepository();
    when(() => repository.getMonth(any(), any())).thenAnswer((i) async => monthFor(i.positionalArguments[0] as int, i.positionalArguments[1] as int));
    when(() => repository.getDays(any(), any())).thenAnswer((_) async => attendanceDays);
  });

  group('AttendanceCubit', () {
    blocTest<AttendanceCubit, LoadState<AttendanceOverview>>(
      'loads the month, recent days and the punch card when app punching is on',
      setUp: () {
        when(() => repository.getAppFeatures()).thenAnswer((_) async => const AppFeatures(allowAppPunch: true));
        when(() => repository.getPunchState()).thenAnswer((_) async => const PunchState(state: 'not-started', nextAction: 'in'));
      },
      build: () => AttendanceCubit(repository, clock: clock),
      act: (cubit) => cubit.load(),
      verify: (cubit) {
        final data = cubit.state.data!;
        expect(data.month.month, 11);
        expect(data.recent, attendanceDays);
        expect(data.punch?.nextAction, 'in');
        verify(() => repository.getMonth(2026, 11)).called(1);
      },
    );

    blocTest<AttendanceCubit, LoadState<AttendanceOverview>>(
      'skips the punch card when app punching is off, and survives a failed settings call',
      setUp: () => when(() => repository.getAppFeatures()).thenThrow(const NetworkException()),
      build: () => AttendanceCubit(repository, clock: clock),
      act: (cubit) => cubit.load(),
      verify: (cubit) {
        expect(cubit.state.status, LoadStatus.success);
        expect(cubit.state.data!.punch, isNull);
        verifyNever(() => repository.getPunchState());
      },
    );

    blocTest<AttendanceCubit, LoadState<AttendanceOverview>>(
      'shows coming soon when attendance is not built',
      setUp: () {
        when(() => repository.getAppFeatures()).thenAnswer((_) async => const AppFeatures());
        when(() => repository.getMonth(any(), any())).thenThrow(const FeatureNotReadyException('Attendance'));
      },
      build: () => AttendanceCubit(repository, clock: clock),
      act: (cubit) => cubit.load(),
      verify: (cubit) => expect(cubit.state.error, isA<FeatureNotReadyException>()),
    );
  });

  group('PunchCubit', () {
    blocTest<PunchCubit, PunchCubitState>(
      'checks in',
      setUp: () => when(() => repository.punch(action: 'in', clientEventId: any(named: 'clientEventId')))
          .thenAnswer((_) async => const PunchResult(state: 'accepted', nextAction: 'out')),
      build: () => PunchCubit(repository),
      act: (cubit) => cubit.punch('in'),
      expect: () => [
        const PunchCubitState(status: PunchStatus.submitting),
        const PunchCubitState(status: PunchStatus.success, message: 'Checked in.'),
      ],
    );

    test('a retry after a failure reuses the same client event id', () async {
      final ids = <String>[];
      var calls = 0;
      when(() => repository.punch(action: 'in', clientEventId: any(named: 'clientEventId'))).thenAnswer((i) async {
        ids.add(i.namedArguments[#clientEventId] as String);
        if (calls++ == 0) throw const NetworkException();
        return const PunchResult(state: 'accepted');
      });

      final cubit = PunchCubit(repository);
      await cubit.punch('in');
      expect(cubit.state.status, PunchStatus.failure);
      await cubit.punch('in');
      expect(cubit.state.status, PunchStatus.success);
      expect(ids, hasLength(2));
      expect(ids[0], ids[1]);
      await cubit.close();
    });
  });

  group('FullMonthCubit', () {
    blocTest<FullMonthCubit, LoadState<AttendanceMonth>>(
      'cannot move past the current month',
      build: () => FullMonthCubit(repository, clock: clock),
      act: (cubit) async {
        await cubit.load();
        await cubit.nextMonth();
      },
      verify: (cubit) {
        expect(cubit.canGoForward, isFalse);
        verify(() => repository.getMonth(2026, 11)).called(1);
        verifyNever(() => repository.getMonth(2026, 12));
      },
    );

    blocTest<FullMonthCubit, LoadState<AttendanceMonth>>(
      'goes back a month (across a year) and clears the old data first',
      build: () => FullMonthCubit(repository, clock: () => DateTime(2026, 1, 15)),
      act: (cubit) async {
        await cubit.load();
        await cubit.previousMonth();
      },
      verify: (cubit) {
        expect(cubit.month, DateTime(2025, 12));
        expect(cubit.canGoForward, isTrue);
        verify(() => repository.getMonth(2025, 12)).called(1);
      },
      expect: () => [
        isA<LoadState<AttendanceMonth>>().having((s) => s.status, 'status', LoadStatus.loading),
        isA<LoadState<AttendanceMonth>>().having((s) => s.data?.month, 'month', 1),
        const LoadState<AttendanceMonth>(),
        isA<LoadState<AttendanceMonth>>().having((s) => s.status, 'status', LoadStatus.loading),
        isA<LoadState<AttendanceMonth>>().having((s) => s.data?.month, 'month', 12),
      ],
    );
  });

  group('AnalyticsCubit', () {
    blocTest<AnalyticsCubit, LoadState<AttendanceAnalytics>>(
      'loads the selected period',
      setUp: () => when(() => repository.getAnalytics(any()))
          .thenAnswer((i) async => AttendanceAnalytics(periodLabel: (i.positionalArguments[0] as AnalyticsPeriod).label)),
      build: () => AnalyticsCubit(repository),
      act: (cubit) async {
        await cubit.load();
        await cubit.selectPeriod(AnalyticsPeriod.last3Months);
      },
      verify: (cubit) {
        expect(cubit.period, AnalyticsPeriod.last3Months);
        expect(cubit.state.data!.periodLabel, 'Last 3 Months');
        verify(() => repository.getAnalytics(AnalyticsPeriod.thisMonth)).called(1);
        verify(() => repository.getAnalytics(AnalyticsPeriod.last3Months)).called(1);
      },
    );
  });

  group('AttendanceReportCubit', () {
    blocTest<AttendanceReportCubit, AttendanceReportState>(
      'download emits the file and email emits the send result',
      setUp: () {
        when(() => repository.downloadReport(2026, 12)).thenAnswer(
          (_) async => AttendanceReportFile(fileName: 'dec.pdf', contentType: 'application/pdf', bytes: Uint8List.fromList([1])),
        );
        when(() => repository.emailReport(2026, 12)).thenAnswer(
          (_) async => const AttendanceReportEmail(sent: true, sentTo: 'asha@kapsons.com'),
        );
      },
      build: () => AttendanceReportCubit(repository),
      act: (cubit) async {
        await cubit.download(2026, 12);
        await cubit.email(2026, 12);
      },
      verify: (cubit) {
        expect(cubit.state.email?.sentTo, 'asha@kapsons.com');
        expect(cubit.state.action, ReportAction.idle);
      },
    );
  });
}
