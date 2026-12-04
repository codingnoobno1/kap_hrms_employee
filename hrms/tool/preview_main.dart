// Dev-only entry point: the real HR app UI over fake data, for screenshots and design
// review without a server or an account. Starts signed in.
//
//   flutter run -t tool/preview_main.dart
//   flutter run -t tool/preview_main.dart --dart-define=PREVIEW_SIGNED_OUT=true
//
// Not part of the shipped app: nothing in lib/ imports it.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:kapson_hr/app.dart';
import 'package:kapson_hr/core/models/common_models.dart';
import 'package:kapson_hr/core/network/api_client.dart';
import 'package:kapson_hr/core/storage/preferences_store.dart';
import 'package:kapson_hr/core/theme/theme_cubit.dart';
import 'package:kapson_hr/features/auth/domain/entities/auth_session.dart';
import 'package:kapson_hr/features/auth/domain/repositories/auth_repository.dart';
import 'package:kapson_hr/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:kapson_hr/features/notifications/domain/notification_models.dart';
import 'package:kapson_hr/features/notifications/domain/notifications_repository.dart';
import 'package:kapson_hr/features/recruitment/domain/recruitment_models.dart';
import 'package:kapson_hr/features/recruitment/domain/recruitment_repository.dart';

const _delay = Duration(milliseconds: 500);

void main() {
  registerPreviewDependencies();
  runApp(const KapsonHrApp());
}

/// Everything the app resolves from GetIt, faked. `test/tool/preview_main_test.dart` fails
/// when this falls out of step with `configureDependencies`.
void registerPreviewDependencies() {
  final sl = GetIt.instance;
  sl
    ..registerLazySingleton<PreferencesStore>(_MemoryPrefs.new)
    ..registerLazySingleton<AuthRepository>(_FakeAuth.new)
    ..registerFactory<AuthBloc>(() => AuthBloc(repository: sl()))
    ..registerFactory<ThemeCubit>(() => ThemeCubit(sl()))
    ..registerLazySingleton<RecruitmentRepository>(_FakeRecruitment.new)
    ..registerLazySingleton<NotificationsRepository>(_FakeNotifications.new);
}

class _MemoryPrefs implements PreferencesStore {
  final _values = <String, String>{};
  @override
  Future<String?> read(String key) async => _values[key];
  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

const _session = AuthSession(
  userName: 'hr.michael',
  displayName: 'Michael Brown',
  portal: 'Hr',
  tenantKey: 'kapsons',
  permissions: ['RECRUITMENT.VIEW', 'RECRUITMENT.INTERVIEWS', 'RECRUITMENT.INTERVIEWS_MANAGE', 'RECRUITMENT.PUBLISH'],
);

class _FakeAuth implements AuthRepository {
  final _changes = StreamController<AuthSession?>.broadcast();
  AuthSession? _current;

  @override
  Stream<AuthSession?> get sessionChanges => _changes.stream;
  @override
  AuthSession? get currentSession => _current;

  @override
  Future<AuthSession?> restoreSession() async =>
      _current = const bool.fromEnvironment('PREVIEW_SIGNED_OUT') ? null : _session;

  @override
  Future<AuthSession> signIn({required String userName, required String password}) async {
    await Future<void>.delayed(_delay);
    _changes.add(_current = _session);
    return _session;
  }

  @override
  Future<AuthSession> changePassword({required String currentPassword, required String newPassword}) async => _session;

  @override
  Future<void> signOut() async => _changes.add(_current = null);
}

final _now = DateTime.now();
DateTime _days(int n, [int hour = 10, int minute = 30]) => DateTime(_now.year, _now.month, _now.day + n, hour, minute);

InterviewItem _interview(String id, String name, String job, String round, DateTime at, {String status = 'Scheduled'}) => InterviewItem(
      id: id,
      candidate: PersonRef(id: 'c$id', displayName: name),
      jobTitle: job,
      round: round,
      startsAt: at,
      durationMinutes: 45,
      mode: 'Online',
      status: StatusInfo(code: status, name: status, tone: 'info'),
    );

final _interviews = [
  _interview('1', 'Rajesh Kumar', 'Store Manager', 'Round 1 - Screening', _days(-1)),
  _interview('2', 'Amit Patel', 'Sales Executive', 'Round 2 - Technical', _days(-1, 14)),
  _interview('3', 'Neha Singh', 'HR Coordinator - HR Department', 'Round 1 - Screening', _days(1, 11)),
  _interview('4', 'Priya Gupta', 'Store Engineer - Technology', 'Round 2 - Technical', _days(2, 15)),
];

ApplicationItem _app(String id, String name, String job, String stage, double? rating, int daysAgo) => ApplicationItem(
      id: id,
      candidate: PersonRef(id: 'c$id', displayName: name),
      jobTitle: job,
      stage: StatusInfo(code: stage, name: stage),
      rating: rating,
      appliedAt: _days(-daysAgo),
    );

final _applications = [
  _app('1', 'Rajesh Kumar', 'Store Manager', 'Shortlisted', 4.5, 16),
  _app('2', 'Priya Gupta', 'Store Engineer', 'Pending Review', 4.0, 9),
  _app('3', 'Neha Singh', 'HR Coordinator', 'Rejected', 2.2, 12),
  _app('4', 'Amit Patel', 'Sales Executive', 'Applied', null, 3),
  _app('5', 'Udeep Singh', 'Sales Executive', 'Screening', 3.8, 5),
  _app('6', 'Kavita Rao', 'Financial Analyst', 'Shortlisted', 4.2, 7),
  _app('7', 'Arjun Mehta', 'Store Manager', 'Applied', null, 1),
];

final _jobs = [
  JobItem(
    id: 1, title: 'Storage Manager', department: 'Retail', location: 'Chandigarh, Mohali', employmentType: 'Full-time',
    experience: '5-8 years', salaryRange: '₹8,00,000 - ₹11,00,000 p.a.', status: 'Draft',
    expiresOn: _days(40), lastStatusUpdatedOn: _days(-3),
  ),
  JobItem(
    id: 2, title: 'Financial Analyst', department: 'Finance & Operations', location: 'Mohali', employmentType: 'Full-time',
    experience: '3-6 years', salaryRange: '₹6,00,000 - ₹8,50,000 p.a.', status: 'Active',
    expiresOn: _days(40), lastStatusUpdatedOn: _days(-3),
  ),
  JobItem(
    id: 3, title: 'Human Resources Executive', department: 'HR & Administration', location: 'Mohali, Chandigarh',
    employmentType: 'Full-time', experience: '2-5 years', salaryRange: '₹4,50,000 - ₹6,50,000 p.a.', status: 'Inactive',
    summary: 'Develop and maintain web applications for our e-commerce and retail platforms. Work with modern technologies and contribute to innovative solutions.',
    expiresOn: _days(40), lastStatusUpdatedOn: _days(-3),
  ),
  JobItem(
    id: 4, title: 'E-Commerce Manager', department: 'E-Commerce', location: 'Mohali', employmentType: 'Full-time',
    experience: '4-7 years', salaryRange: '₹7,00,000 - ₹10,00,000 p.a.', status: 'Expired',
    expiresOn: _days(-2), lastStatusUpdatedOn: _days(-3),
  ),
];

class _FakeRecruitment implements RecruitmentRepository {
  @override
  Future<RecruitmentDashboard> getDashboard() async {
    await Future<void>.delayed(_delay);
    return RecruitmentDashboard(
      kpis: const [
        Kpi(key: 'total-jobs', title: 'Total Jobs', value: '4'),
        Kpi(key: 'active-jobs', title: 'Active Jobs', value: '1'),
        Kpi(key: 'total-applicants', title: 'Total Applicants', value: '7'),
      ],
      pipelineCounts: const {'Applied': 2, 'Screening': 1, 'Pending Review': 1, 'Shortlisted': 2, 'Rejected': 1},
      upcomingInterviews: _interviews.take(2).toList(),
    );
  }

  @override
  Future<List<JobItem>> getJobs() async {
    await Future<void>.delayed(_delay);
    return _jobs;
  }

  @override
  Future<JobDetail> getJob(int id) async {
    await Future<void>.delayed(_delay);
    return JobDetail(
      job: _jobs.firstWhere((j) => j.id == id, orElse: () => _jobs.first),
      publishedAt: _days(-30),
      responsibilities: const ['Web application development', 'Database design', 'API integration', 'Code testing', 'Documentation'],
      requirements: const ["Bachelor's in IT/Computer Science", '3+ years development', 'Java/Python proficiency', 'Database knowledge'],
    );
  }

  @override
  Future<void> changeJobStatus(int id, String status, {String? comment}) => Future<void>.delayed(_delay);

  @override
  Future<List<ApplicationItem>> getApplications({String? stage}) async {
    await Future<void>.delayed(_delay);
    return stage == null ? _applications : _applications.where((a) => a.stage.name == stage).toList();
  }

  @override
  Future<ApplicationDetail> getApplication(String id) async {
    await Future<void>.delayed(_delay);
    return ApplicationDetail(
      summary: _applications.firstWhere((a) => a.id == id, orElse: () => _applications.first),
      source: 'Kapsons careers page',
      documentCount: 2,
      rowVersion: 'preview',
      activity: [
        ActivityEntry(summary: 'Applied', actor: 'Candidate', at: _days(-16)),
        ActivityEntry(summary: 'Moved to screening', actor: 'Michael Brown', at: _days(-10)),
      ],
    );
  }

  @override
  Future<CandidateProfile> getCandidate(String candidateId) async => const CandidateProfile(
        email: 'rajesh@email.com',
        phone: '9876543211',
        skills: ['Retail operations', 'Team leadership', 'Inventory'],
        experienceYears: 4,
      );

  @override
  Future<void> decide(String applicationId, ApplicationDecision decision, String reason, {required String rowVersion}) =>
      Future<void>.delayed(_delay);

  @override
  Future<List<InterviewItem>> getInterviews({bool mineOnly = false, String? status}) async {
    await Future<void>.delayed(_delay);
    return _interviews;
  }

  @override
  Future<InterviewDetail> getInterview(String id) async => InterviewDetail(
        summary: _interviews.firstWhere((i) => i.id == id, orElse: () => _interviews.first),
        panel: const ['Michael Brown', 'Meera Shah'],
        joinUrl: 'https://meet.example.com/kapsons-interview',
      );

  @override
  Future<void> scheduleInterview(InterviewInvite invite, {required String idempotencyKey}) => Future<void>.delayed(_delay);
}

class _FakeNotifications implements NotificationsRepository {
  @override
  Future<CursorPage<NotificationItem>> list({String? cursor}) async {
    await Future<void>.delayed(_delay);
    return CursorPage(items: [
      NotificationItem(id: 'n1', category: 'Recruitment', title: 'New application', preview: 'Arjun Mehta applied for Store Manager.', occurredAt: _now.subtract(const Duration(minutes: 40))),
      NotificationItem(id: 'n2', category: 'Interview', title: 'Interview tomorrow', preview: 'Neha Singh · HR Coordinator · Round 1 - Screening at 11:30.', occurredAt: _now.subtract(const Duration(hours: 3))),
      NotificationItem(id: 'n3', category: 'Recruitment', title: 'Job expiring soon', preview: 'E-Commerce Manager stops taking applications in 2 days.', isRead: true, occurredAt: _days(-1)),
      NotificationItem(id: 'n4', category: 'Recruitment', title: 'Candidate shortlisted', preview: 'Kavita Rao was shortlisted for Financial Analyst.', isRead: true, occurredAt: _days(-2)),
      NotificationItem(id: 'n5', category: 'Interview', title: 'Feedback due', preview: 'Add your evaluation for Amit Patel (Round 2 - Technical).', isRead: true, occurredAt: _days(-3)),
    ]);
  }

  @override
  Future<void> markRead(List<String> ids) async {}
  @override
  Future<void> delete(String id) async {}
}
