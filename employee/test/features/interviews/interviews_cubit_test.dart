import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/bloc/load_cubit.dart';
import 'package:kapson_hrms/core/models/common_models.dart';
import 'package:kapson_hrms/features/interviews/domain/interviews_repository.dart';
import 'package:kapson_hrms/features/interviews/presentation/cubit/interviews_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

InterviewItem _at(String id, DateTime? at) => InterviewItem(
      id: id,
      candidate: const PersonRef(id: 'c', displayName: 'C'),
      jobTitle: 'Job',
      round: 'R1',
      startsAt: at,
      durationMinutes: 30,
      mode: 'Online',
      status: const StatusInfo(code: 'Scheduled', name: 'Scheduled'),
    );

void main() {
  late MockInterviewsRepository repository;

  setUp(() {
    repository = MockInterviewsRepository();
    when(() => repository.list(mineOnly: any(named: 'mineOnly'), status: any(named: 'status'))).thenAnswer((_) async => [
          _at('late', DateTime(2026, 11, 5)),
          _at('undated', null),
          _at('early', DateTime(2026, 11, 4)),
        ]);
  });

  blocTest<InterviewsCubit, LoadState<List<InterviewItem>>>(
    'lists interviews soonest first, undated last',
    build: () => InterviewsCubit(repository),
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(cubit.state.data!.map((i) => i.id), ['early', 'late', 'undated']),
  );

  blocTest<InterviewsCubit, LoadState<List<InterviewItem>>>(
    'filters by status and by "mine"',
    build: () => InterviewsCubit(repository),
    act: (cubit) async {
      await cubit.load();
      await cubit.setFilter(InterviewFilter.upcoming);
      await cubit.setMineOnly(true);
    },
    verify: (cubit) {
      verify(() => repository.list(mineOnly: false, status: null)).called(1);
      verify(() => repository.list(mineOnly: false, status: 'Scheduled')).called(1);
      verify(() => repository.list(mineOnly: true, status: 'Scheduled')).called(1);
    },
  );
}
