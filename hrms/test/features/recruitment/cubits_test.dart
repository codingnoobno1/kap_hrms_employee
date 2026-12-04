import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hr/core/bloc/load_cubit.dart';
import 'package:kapson_hr/core/error/app_exception.dart';
import 'package:kapson_hr/core/models/common_models.dart';
import 'package:kapson_hr/features/applicants/presentation/applicants_cubits.dart';
import 'package:kapson_hr/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:kapson_hr/features/interviews/presentation/interviews_cubits.dart';
import 'package:kapson_hr/features/jobs/presentation/jobs_cubits.dart';
import 'package:kapson_hr/features/recruitment/domain/recruitment_models.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

void main() {
  late MockRecruitmentRepository repo;

  setUpAll(() {
    registerFallbackValue(ApplicationDecision.shortlist);
    registerFallbackValue(InterviewInvite(applicationId: '', roundCode: '', startsAt: DateTime(2000)));
  });

  setUp(() => repo = MockRecruitmentRepository());

  group('DashboardCubit', () {
    blocTest<DashboardCubit, LoadState<DashboardData>>(
      'loads the dashboard and counts applicants per job title',
      setUp: () {
        when(() => repo.getDashboard()).thenAnswer((_) async => dashboard);
        when(() => repo.getApplications()).thenAnswer((_) async => applications);
      },
      build: () => DashboardCubit(repo),
      act: (c) => c.load(),
      verify: (c) {
        final data = c.state.data!;
        expect(data.byJobTitle!.first, const CountRow('Store Manager', 2));
        expect(data.byStage.first, const CountRow('Applied', 6));
      },
    );

    blocTest<DashboardCubit, LoadState<DashboardData>>(
      'still shows the dashboard when applications cannot be read',
      setUp: () {
        when(() => repo.getDashboard()).thenAnswer((_) async => dashboard);
        when(() => repo.getApplications()).thenThrow(const AccessDeniedException());
      },
      build: () => DashboardCubit(repo),
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.status, LoadStatus.success);
        expect(c.state.data!.byJobTitle, isNull);
      },
    );

    blocTest<DashboardCubit, LoadState<DashboardData>>(
      'offline with nothing loaded is a failure the screen can retry',
      setUp: () {
        when(() => repo.getDashboard()).thenThrow(const NetworkException());
        when(() => repo.getApplications()).thenAnswer((_) async => applications);
      },
      build: () => DashboardCubit(repo),
      act: (c) => c.load(),
      verify: (c) => expect(c.state.error, isA<NetworkException>()),
    );
  });

  group('JobsCubit', () {
    blocTest<JobsCubit, LoadState<List<JobItem>>>(
      'loads jobs',
      setUp: () => when(() => repo.getJobs()).thenAnswer((_) async => jobs),
      build: () => JobsCubit(repo),
      act: (c) => c.load(),
      verify: (c) => expect(c.state.data, jobs),
    );

    test('a status change reloads the list; a refusal comes back as the error', () async {
      when(() => repo.getJobs()).thenAnswer((_) async => jobs);
      when(() => repo.changeJobStatus(2, 'Inactive')).thenAnswer((_) async {});
      final cubit = JobsCubit(repo);
      await cubit.load();
      expect(await cubit.changeStatus(jobs[1], 'Inactive'), isNull);
      verify(() => repo.getJobs()).called(2);

      when(() => repo.changeJobStatus(2, 'Active')).thenThrow(const AccessDeniedException('Needs RECRUITMENT.PUBLISH.'));
      expect(await cubit.changeStatus(jobs[1], 'Active'), isA<AccessDeniedException>());
      await cubit.close();
    });
  });

  group('Applicants', () {
    test('the query applies the chip and the search text', () {
      expect(const ApplicantQuery(filter: ApplicantFilter.shortlisted).apply(applications).map((a) => a.id), ['1']);
      expect(const ApplicantQuery(filter: ApplicantFilter.rejected).apply(applications).map((a) => a.id), ['3']);
      expect(const ApplicantQuery(filter: ApplicantFilter.pending).apply(applications).map((a) => a.id), ['2', '4']);
      expect(const ApplicantQuery(text: 'store man').apply(applications).map((a) => a.id), ['1', '4']);
      expect(const ApplicantQuery(text: 'NEHA').apply(applications).map((a) => a.id), ['3']);
    });

    blocTest<ApplicantQueryCubit, ApplicantQuery>(
      'query cubit keeps filter and text together',
      build: ApplicantQueryCubit.new,
      act: (c) => c
        ..setFilter(ApplicantFilter.rejected)
        ..setText('neha'),
      expect: () => const [
        ApplicantQuery(filter: ApplicantFilter.rejected),
        ApplicantQuery(filter: ApplicantFilter.rejected, text: 'neha'),
      ],
    );

    blocTest<ApplicantsCubit, LoadState<List<ApplicationItem>>>(
      'loads one stage from the server',
      setUp: () => when(() => repo.getApplications(stage: 'Shortlisted')).thenAnswer((_) async => [applications.first]),
      build: () => ApplicantsCubit(repo, stage: 'Shortlisted'),
      act: (c) => c.load(),
      verify: (c) => expect(c.state.data!.single.id, '1'),
    );
  });

  group('ApplicantDetailCubit', () {
    final detail = ApplicationDetail(summary: applications[3], rowVersion: 'RV1');

    blocTest<ApplicantDetailCubit, LoadState<ApplicantDetailData>>(
      'loads the application and its candidate; a hidden profile is not an error',
      setUp: () {
        when(() => repo.getApplication('4')).thenAnswer((_) async => detail);
        when(() => repo.getCandidate('cand-4')).thenThrow(const AccessDeniedException());
      },
      build: () => ApplicantDetailCubit(repo, '4'),
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.data!.detail, detail);
        expect(c.state.data!.candidate, isNull);
      },
    );

    test('decides with the row version, and refuses an empty reason', () async {
      when(() => repo.getApplication('4')).thenAnswer((_) async => detail);
      when(() => repo.getCandidate(any())).thenAnswer((_) async => const CandidateProfile(email: 'a@b.c'));
      when(() => repo.decide('4', ApplicationDecision.shortlist, 'Good', rowVersion: 'RV1')).thenAnswer((_) async {});

      final cubit = ApplicantDetailCubit(repo, '4');
      await cubit.load();
      expect(await cubit.decide(ApplicationDecision.shortlist, '  '), isA<ValidationException>());
      expect(await cubit.decide(ApplicationDecision.shortlist, ' Good '), isNull);
      verify(() => repo.decide('4', ApplicationDecision.shortlist, 'Good', rowVersion: 'RV1')).called(1);
      await cubit.close();
    });
  });

  group('InviteInterviewCubit', () {
    final invite = InterviewInvite(applicationId: '4', roundCode: 'Round 1', startsAt: DateTime(2026, 11, 5, 10));

    blocTest<InviteInterviewCubit, InviteState>(
      'needs a round, and a place for an in-person interview',
      build: () => InviteInterviewCubit(repo),
      act: (c) async {
        await c.send(InterviewInvite(applicationId: '4', roundCode: ' ', startsAt: DateTime(2026)));
        await c.send(InterviewInvite(applicationId: '4', roundCode: 'R1', startsAt: DateTime(2026), mode: 'InPerson'));
      },
      expect: () => [
        isA<InviteState>().having((s) => s.status, 'status', InviteStatus.failure),
        isA<InviteState>().having((s) => s.message, 'message', 'Add where the interview takes place.'),
      ],
      verify: (_) => verifyNever(() => repo.scheduleInterview(any(), idempotencyKey: any(named: 'idempotencyKey'))),
    );

    test('a retry of the same invite reuses its idempotency key', () async {
      final keys = <String>[];
      var calls = 0;
      when(() => repo.scheduleInterview(invite, idempotencyKey: any(named: 'idempotencyKey'))).thenAnswer((i) async {
        keys.add(i.namedArguments[#idempotencyKey] as String);
        if (calls++ == 0) throw const NetworkException();
      });

      final cubit = InviteInterviewCubit(repo);
      await cubit.send(invite);
      expect(cubit.state.status, InviteStatus.failure);
      await cubit.send(invite);
      expect(cubit.state.status, InviteStatus.sent);
      expect(keys[0], keys[1]);
      await cubit.close();
    });
  });

  group('InterviewsCubit', () {
    test('upcoming first (soonest first), then past (latest first), then undated', () {
      final items = [
        interviewAt('past-old', DateTime(2026, 10, 1)),
        interviewAt('soon', DateTime(2026, 11, 5)),
        interviewAt('undated', null),
        interviewAt('later', DateTime(2026, 11, 20)),
        interviewAt('past-recent', DateTime(2026, 11, 3)),
      ];
      expect(InterviewsCubit.sortForSchedule(items, now).map((i) => i.id), ['soon', 'later', 'past-recent', 'past-old', 'undated']);
    });

    blocTest<InterviewsCubit, LoadState<List<InterviewItem>>>(
      'loads and sorts',
      setUp: () => when(() => repo.getInterviews()).thenAnswer((_) async => interviews),
      build: () => InterviewsCubit(repo, clock: () => now),
      act: (c) => c.load(),
      verify: (c) => expect(c.state.data!.map((i) => i.id), ['2', '1']),
    );

    blocTest<InterviewsCubit, LoadState<List<InterviewItem>>>(
      'a module that is not ready reads as coming soon',
      setUp: () => when(() => repo.getInterviews()).thenThrow(const FeatureNotReadyException('Interviews')),
      build: () => InterviewsCubit(repo),
      act: (c) => c.load(),
      verify: (c) => expect(c.state.error, isA<FeatureNotReadyException>()),
    );
  });
}
