import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/bloc/load_cubit.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/core/network/api_client.dart';
import 'package:kapson_hrms/features/leave/domain/leave_models.dart';
import 'package:kapson_hrms/features/leave/presentation/cubit/leave_cubits.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

void main() {
  late MockLeaveRepository repository;
  final query = LeaveQuery(typeCode: 'CL', from: DateTime(2026, 11, 10), to: DateTime(2026, 11, 11));
  const calculation = LeaveCalculation(token: 'tok', requestedDays: 2, chargeableDays: 2, balanceBefore: 7, balanceAfter: 5);

  setUpAll(() => registerFallbackValue(query));

  setUp(() {
    repository = MockLeaveRepository();
    when(() => repository.getBalances()).thenAnswer((_) async => balances);
    when(() => repository.getMyRequests(cursor: any(named: 'cursor')))
        .thenAnswer((_) async => CursorPage(items: leaveRequests, nextCursor: 'c2', hasMore: true));
  });

  group('LeaveCubit', () {
    blocTest<LeaveCubit, LoadState<LeaveOverview>>(
      'loads balances and requests',
      build: () => LeaveCubit(repository),
      act: (cubit) => cubit.load(),
      verify: (cubit) {
        expect(cubit.state.data!.balances, balances);
        expect(cubit.state.data!.requests, leaveRequests);
        expect(cubit.state.data!.hasMore, isTrue);
      },
    );

    blocTest<LeaveCubit, LoadState<LeaveOverview>>(
      'withdraws a pending request',
      setUp: () => when(() => repository.withdraw('r1')).thenAnswer((_) async {}),
      build: () => LeaveCubit(repository),
      act: (cubit) async {
        await cubit.load();
        expect(await cubit.withdraw(leaveRequests.first), isNull);
      },
      verify: (_) => verify(() => repository.withdraw('r1')).called(1),
    );

    test('a refused withdrawal returns the error', () async {
      when(() => repository.withdraw('r1')).thenThrow(const ConflictException());
      final cubit = LeaveCubit(repository);
      await cubit.load();
      expect(await cubit.withdraw(leaveRequests.first), isA<ConflictException>());
      await cubit.close();
    });
  });

  group('ApplyLeaveCubit', () {
    blocTest<ApplyLeaveCubit, ApplyLeaveState>(
      'loads the leave types',
      build: () => ApplyLeaveCubit(repository),
      act: (cubit) => cubit.loadTypes(),
      expect: () => [
        const ApplyLeaveState(),
        const ApplyLeaveState(status: ApplyLeaveStatus.ready, types: balances),
      ],
    );

    blocTest<ApplyLeaveCubit, ApplyLeaveState>(
      'refuses an end date before the start date without calling the server',
      build: () => ApplyLeaveCubit(repository),
      seed: () => const ApplyLeaveState(status: ApplyLeaveStatus.ready, types: balances),
      act: (cubit) => cubit.calculate(LeaveQuery(typeCode: 'CL', from: DateTime(2026, 11, 12), to: DateTime(2026, 11, 10))),
      expect: () => [
        const ApplyLeaveState(
          status: ApplyLeaveStatus.failure,
          types: balances,
          errorMessage: 'The end date is before the start date.',
        ),
      ],
      verify: (_) => verifyNever(() => repository.calculate(any())),
    );

    blocTest<ApplyLeaveCubit, ApplyLeaveState>(
      'prices the request, then submits with the server token',
      setUp: () {
        when(() => repository.calculate(query)).thenAnswer((_) async => calculation);
        when(() => repository.submit(
              query: query,
              reason: 'Family function',
              calculationToken: 'tok',
              idempotencyKey: any(named: 'idempotencyKey'),
            )).thenAnswer((_) async {});
      },
      build: () => ApplyLeaveCubit(repository),
      seed: () => const ApplyLeaveState(status: ApplyLeaveStatus.ready, types: balances),
      act: (cubit) async {
        await cubit.calculate(query);
        await cubit.submit('  Family function ');
      },
      expect: () => [
        const ApplyLeaveState(status: ApplyLeaveStatus.calculating, types: balances),
        ApplyLeaveState(status: ApplyLeaveStatus.ready, types: balances, calculation: calculation, calculatedFor: query),
        ApplyLeaveState(status: ApplyLeaveStatus.submitting, types: balances, calculation: calculation, calculatedFor: query),
        ApplyLeaveState(status: ApplyLeaveStatus.submitted, types: balances, calculation: calculation, calculatedFor: query),
      ],
    );

    test('a retried submit reuses the idempotency key; a changed form drops the price', () async {
      final keys = <String>[];
      var attempt = 0;
      when(() => repository.calculate(query)).thenAnswer((_) async => calculation);
      when(() => repository.submit(
            query: query,
            reason: any(named: 'reason'),
            calculationToken: any(named: 'calculationToken'),
            idempotencyKey: any(named: 'idempotencyKey'),
          )).thenAnswer((i) async {
        keys.add(i.namedArguments[#idempotencyKey] as String);
        if (attempt++ == 0) throw const NetworkException();
      });

      final cubit = ApplyLeaveCubit(repository);
      await cubit.calculate(query);
      await cubit.submit('Reason');
      expect(cubit.state.status, ApplyLeaveStatus.failure);
      expect(cubit.state.calculation, isNotNull, reason: 'the price survives a failed submit');
      await cubit.submit('Reason');
      expect(cubit.state.status, ApplyLeaveStatus.submitted);
      expect(keys[0], keys[1]);

      cubit.formChanged();
      expect(cubit.state.calculation, isNull);
      await cubit.close();
    });

    blocTest<ApplyLeaveCubit, ApplyLeaveState>(
      'shows server validation errors',
      setUp: () => when(() => repository.calculate(query))
          .thenThrow(const ApiException('Some details need correcting.', statusCode: 400, errors: ['No balance left.'])),
      build: () => ApplyLeaveCubit(repository),
      seed: () => const ApplyLeaveState(status: ApplyLeaveStatus.ready, types: balances),
      act: (cubit) => cubit.calculate(query),
      verify: (cubit) {
        expect(cubit.state.status, ApplyLeaveStatus.failure);
        expect(cubit.state.errors, ['No balance left.']);
      },
    );

    blocTest<ApplyLeaveCubit, ApplyLeaveState>(
      'submitApplication validates missing fields before calling server',
      build: () => ApplyLeaveCubit(repository),
      seed: () => const ApplyLeaveState(status: ApplyLeaveStatus.ready, types: balances),
      act: (cubit) => cubit.submitApplication(typeCode: null, from: null, to: null, reason: ''),
      verify: (cubit) {
        expect(cubit.state.status, ApplyLeaveStatus.failure);
        expect(cubit.state.errorMessage, 'Please select a leave type.');
        verifyNever(() => repository.calculate(any()));
      },
    );

    blocTest<ApplyLeaveCubit, ApplyLeaveState>(
      'submitApplication auto-calculates and submits when not yet priced',
      setUp: () {
        when(() => repository.calculate(query)).thenAnswer((_) async => calculation);
        when(() => repository.submit(
              query: query,
              reason: 'Family function',
              calculationToken: 'tok',
              idempotencyKey: any(named: 'idempotencyKey'),
            )).thenAnswer((_) async {});
      },
      build: () => ApplyLeaveCubit(repository),
      seed: () => const ApplyLeaveState(status: ApplyLeaveStatus.ready, types: balances),
      act: (cubit) => cubit.submitApplication(
        typeCode: 'CL',
        from: query.from,
        to: query.to,
        reason: ' Family function ',
      ),
      verify: (cubit) {
        expect(cubit.state.status, ApplyLeaveStatus.submitted);
        verify(() => repository.calculate(query)).called(1);
        verify(() => repository.submit(
              query: query,
              reason: 'Family function',
              calculationToken: 'tok',
              idempotencyKey: any(named: 'idempotencyKey'),
            )).called(1);
      },
    );

    blocTest<ApplyLeaveCubit, ApplyLeaveState>(
      'submitApplication reuses existing calculation for identical query',
      setUp: () {
        when(() => repository.calculate(query)).thenAnswer((_) async => calculation);
        when(() => repository.submit(
              query: query,
              reason: 'Wedding',
              calculationToken: 'tok',
              idempotencyKey: any(named: 'idempotencyKey'),
            )).thenAnswer((_) async {});
      },
      build: () => ApplyLeaveCubit(repository),
      seed: () => const ApplyLeaveState(status: ApplyLeaveStatus.ready, types: balances),
      act: (cubit) async {
        await cubit.calculate(query);
        await cubit.submitApplication(
          typeCode: 'CL',
          from: query.from,
          to: query.to,
          reason: 'Wedding',
        );
      },
      verify: (cubit) {
        expect(cubit.state.status, ApplyLeaveStatus.submitted);
        verify(() => repository.calculate(query)).called(1);
      },
    );
  });
}
