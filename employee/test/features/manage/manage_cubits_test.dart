import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/bloc/load_cubit.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/core/models/common_models.dart';
import 'package:kapson_hrms/features/manage/domain/recruitment_models.dart';
import 'package:kapson_hrms/features/manage/presentation/cubit/manage_cubits.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

const _job = JobItem(id: 1, title: 'Store Manager', status: 'Published');
const _application = ApplicationItem(
  id: '7',
  candidate: PersonRef(id: 'c1', displayName: 'Amit Patel'),
  jobTitle: 'Store Manager',
  stage: StatusInfo(code: 'Applied', name: 'Applied'),
);

void main() {
  late MockRecruitmentRepository repository;

  setUpAll(() => registerFallbackValue(ApplicationDecision.shortlist));

  setUp(() => repository = MockRecruitmentRepository());

  blocTest<JobsCubit, LoadState<JobsOverview>>(
    'loads jobs even when the dashboard fails',
    setUp: () {
      when(() => repository.getDashboard()).thenThrow(const AccessDeniedException());
      when(() => repository.getJobs()).thenAnswer((_) async => const [_job]);
    },
    build: () => JobsCubit(repository),
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.data!.jobs, const [_job]);
      expect(cubit.state.data!.dashboard, isNull);
    },
  );

  blocTest<ApplicationsCubit, LoadState<List<ApplicationItem>>>(
    'loads applicants for a stage',
    setUp: () => when(() => repository.getApplications(stage: 'Shortlisted')).thenAnswer((_) async => const [_application]),
    build: () => ApplicationsCubit(repository, stage: 'Shortlisted'),
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(cubit.state.data, const [_application]),
  );

  test('a decision needs a reason', () async {
    final cubit = ApplicationsCubit(repository);
    expect(await cubit.decide(_application, ApplicationDecision.reject, '  '), isA<ValidationException>());
    verifyNever(() => repository.decide(any(), any(), any()));
    await cubit.close();
  });

  test('shortlisting refreshes the list', () async {
    when(() => repository.getApplications()).thenAnswer((_) async => const [_application]);
    when(() => repository.decide('7', ApplicationDecision.shortlist, 'Strong fit')).thenAnswer((_) async {});

    final cubit = ApplicationsCubit(repository);
    await cubit.load();
    expect(await cubit.decide(_application, ApplicationDecision.shortlist, ' Strong fit '), isNull);
    verify(() => repository.getApplications()).called(2);
    await cubit.close();
  });

  test('a stale application returns the conflict', () async {
    when(() => repository.decide(any(), any(), any())).thenThrow(const ConflictException());
    final cubit = ApplicationsCubit(repository);
    expect(await cubit.decide(_application, ApplicationDecision.reject, 'No'), isA<ConflictException>());
    await cubit.close();
  });
}
