// Dev-only entry point: the real app UI over fake repositories, for screenshots and
// design review without a server or an account.
//
//   flutter run -t tool/preview_main.dart                       # employee
//   flutter run -t tool/preview_main.dart --dart-define=PREVIEW_HR=true
//
// Not part of the shipped app: nothing in lib/ imports it.
import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:kapson_hrms/app.dart';
import 'package:kapson_hrms/features/app_gate/data/app_lock_service.dart';
import 'package:kapson_hrms/features/app_gate/data/app_status_service.dart';
import 'package:kapson_hrms/features/app_gate/domain/app_status.dart';
import 'package:kapson_hrms/features/attendance/data/attendance_reports.dart';
import 'package:kapson_hrms/features/search/domain/search_models.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/core/models/common_models.dart';
import 'package:kapson_hrms/core/network/api_client.dart';
import 'package:kapson_hrms/core/storage/preferences_store.dart';
import 'package:kapson_hrms/core/theme/theme_cubit.dart';
import 'package:kapson_hrms/features/attendance/domain/attendance_models.dart';
import 'package:kapson_hrms/features/attendance/domain/attendance_repository.dart';
import 'package:kapson_hrms/features/auth/domain/entities/auth_session.dart';
import 'package:kapson_hrms/features/auth/domain/repositories/auth_repository.dart';
import 'package:kapson_hrms/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:kapson_hrms/features/home/domain/home_models.dart';
import 'package:kapson_hrms/features/home/domain/home_repository.dart';
import 'package:kapson_hrms/features/interviews/domain/interviews_repository.dart';
import 'package:kapson_hrms/features/leave/domain/leave_models.dart';
import 'package:kapson_hrms/features/leave/domain/leave_repository.dart';
import 'package:kapson_hrms/features/manage/domain/recruitment_models.dart';
import 'package:kapson_hrms/features/manage/domain/recruitment_repository.dart';
import 'package:kapson_hrms/features/menu/domain/self_service_models.dart';
import 'package:kapson_hrms/features/menu/domain/self_service_repository.dart';
import 'package:kapson_hrms/features/notifications/domain/notification_models.dart';
import 'package:kapson_hrms/features/notifications/domain/notifications_repository.dart';
import 'package:kapson_hrms/features/onboarding/domain/candidate_onboarding_repository.dart';
import 'package:kapson_hrms/features/onboarding/domain/onboarding_wizard_models.dart';
import 'package:kapson_hrms/features/presence/domain/presence_models.dart';
import 'package:kapson_hrms/features/presence/domain/presence_repository.dart';

const _isHr = bool.fromEnvironment('PREVIEW_HR');
const _delay = Duration(milliseconds: 600);

void main() {
  registerPreviewDependencies();
  runApp(const KapsonApp());
}

/// Everything `KapsonApp` and its screens resolve from GetIt, faked. Keep this in step with
/// `configureDependencies` in lib/core/di/injection.dart; `test/tool/preview_main_test.dart`
/// fails when a registration is missing.
void registerPreviewDependencies() {
  final sl = GetIt.instance;
  sl
    ..registerLazySingleton<PreferencesStore>(_MemoryPrefs.new)
    // App gate: the preview never blocks on a version check, and the app lock starts off.
    ..registerLazySingleton<AppStatusService>(_PreviewStatus.new)
    ..registerLazySingleton<AppLockService>(() => AppLockService(sl()))
    ..registerLazySingleton<SearchRepository>(_FakeSearch.new)
    ..registerLazySingleton<AttendanceReports>(_PreviewReports.new)
    ..registerLazySingleton<AuthRepository>(_FakeAuth.new)
    ..registerFactory<AuthBloc>(() => AuthBloc(repository: sl()))
    ..registerFactory<ThemeCubit>(() => ThemeCubit(sl()))
    ..registerLazySingleton<HomeRepository>(_FakeHome.new)
    ..registerLazySingleton<AttendanceRepository>(_FakeAttendance.new)
    ..registerLazySingleton<LeaveRepository>(_FakeLeave.new)
    ..registerLazySingleton<NotificationsRepository>(_FakeNotifications.new)
    ..registerLazySingleton<CandidateOnboardingRepository>(_FakeCandidateOnboarding.new)
    ..registerLazySingleton<SelfServiceRepository>(_FakeSelfService.new)
    ..registerLazySingleton<RecruitmentRepository>(_FakeRecruitment.new)
    ..registerLazySingleton<InterviewsRepository>(_FakeInterviews.new)
    ..registerLazySingleton<PresenceRepository>(_FakePresence.new);
}

class _PreviewStatus extends AppStatusService {
  _PreviewStatus() : super(Dio(), currentVersion: () async => '', defaultUpdateUrl: '');

  @override
  Future<AppStatus> check() async => const AppStatusOk();
}

/// Report download and email answer "coming soon" in the preview.
class _PreviewReports extends AttendanceReports {
  _PreviewReports() : super(ApiClient(Dio(), onSessionExpired: () async {}));

  @override
  Future<AttendanceReportFile> download(int year, int month) async =>
      throw const FeatureNotReadyException('Attendance reports');

  @override
  Future<AttendanceReportEmail> email(int year, int month) async =>
      throw const FeatureNotReadyException('Attendance reports');
}

class _FakeSearch implements SearchRepository {
  @override
  Future<List<SearchGroup>> search(String query) async {
    await Future<void>.delayed(_delay);
    final q = query.toLowerCase();
    const people = [
      SearchHit(type: 'employee', id: 'e1', title: 'Asha Rao', subtitle: 'Store Manager · Operations'),
      SearchHit(type: 'employee', id: 'e9', title: 'Meera Shah', subtitle: 'HR Manager · People'),
    ];
    final hits = people.where((h) => h.title.toLowerCase().contains(q)).toList();
    return hits.isEmpty ? const [] : [SearchGroup(scope: 'employees', hits: hits, total: hits.length)];
  }
}

class _MemoryPrefs implements PreferencesStore {
  final _values = <String, String>{};
  @override
  Future<String?> read(String key) async => _values[key];
  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

final _session = AuthSession(
  userName: _isHr ? 'hr.meera' : 'emp1003',
  displayName: _isHr ? 'Meera Shah' : 'Asha Rao',
  portal: _isHr ? 'Hr' : 'Employee',
  permissions: _isHr ? const ['RECRUITMENT.VIEW', 'LEAVE.APPROVE', 'GATEPASS.APPROVE'] : const ['LEAVE.APPLY'],
);

class _FakeAuth implements AuthRepository {
  final _changes = StreamController<AuthSession?>.broadcast();
  AuthSession? _current;

  @override
  Stream<AuthSession?> get sessionChanges => _changes.stream;
  @override
  AuthSession? get currentSession => _current;
  @override
  /// Starts signed in, so each screen can be opened straight from its URL.
  /// Pass --dart-define=PREVIEW_SIGNED_OUT=true to start on Sign in.
  Future<AuthSession?> restoreSession() async => _current = const bool.fromEnvironment('PREVIEW_SIGNED_OUT') ? null : _session;

  @override
  Future<AuthSession> signIn({required String userName, required String password, String? tenant}) async {
    await Future<void>.delayed(_delay);
    _current = _session;
    _changes.add(_current);
    return _session;
  }

  @override
  Future<AuthSession> changePassword({required String currentPassword, required String newPassword}) async => _session;

  @override
  Future<void> signOut() async {
    _current = null;
    _changes.add(null);
  }
}

final _now = DateTime.now();
DateTime _day(int daysAgo) => DateTime(_now.year, _now.month, _now.day).subtract(Duration(days: daysAgo));

const _identityHr = IdentityCard(employeeId: 'e9', employeeNumber: 'EMP-014', displayName: 'Meera Shah', jobTitle: 'HR Manager', department: 'People', phone: '+91 98200 11223');
const _identity = IdentityCard(employeeId: 'e1', employeeNumber: 'EMP-001', displayName: 'Asha Rao', jobTitle: 'Store Manager', department: 'Operations', phone: '+91 98765 43210');

final _interviews = [
  InterviewItem(
    id: 'i1',
    candidate: const PersonRef(id: 'c1', displayName: 'Rajesh Kumar'),
    jobTitle: 'Store Manager',
    round: 'Round 1 · Screening',
    startsAt: _day(1).add(const Duration(hours: 10, minutes: 30)),
    durationMinutes: 45,
    mode: 'In person',
    status: const StatusInfo(code: 'Scheduled', name: 'Scheduled', tone: 'info'),
  ),
  InterviewItem(
    id: 'i2',
    candidate: const PersonRef(id: 'c2', displayName: 'Amit Patel'),
    jobTitle: 'Sales Executive',
    round: 'Round 2 · Technical',
    startsAt: _day(-2).add(const Duration(hours: 14)),
    durationMinutes: 60,
    mode: 'Video',
    status: const StatusInfo(code: 'Scheduled', name: 'Scheduled', tone: 'info'),
  ),
];

class _FakeHome implements HomeRepository {
  @override
  Future<HomeSummary> getSummary() async {
    await Future<void>.delayed(_delay);
    return HomeSummary(
      identity: _isHr ? _identityHr : _identity,
      kpis: const [
        Kpi(key: 'present-days', title: 'Present Days', value: '18'),
        Kpi(key: 'leave-balance', title: 'Leave Balance', value: '7'),
        Kpi(key: 'pending-requests', title: 'Pending Requests', value: '1'),
        Kpi(key: 'gate-passes', title: 'Gate Passes', value: '2'),
      ],
    );
  }

  @override
  Future<InterviewSchedule> getMyInterviews() async => InterviewSchedule(isInterviewer: _isHr, interviews: _isHr ? _interviews : const []);
}

AttendanceDay _att(int daysAgo, String code, String name, {String? badge, int inH = 9, int inM = 15}) {
  final date = _day(daysAgo);
  if (date.weekday >= 6) {
    return AttendanceDay(date: date, status: const StatusInfo(code: 'weekly-off', name: 'Weekly off'));
  }
  return AttendanceDay(
    date: date,
    status: StatusInfo(code: code, name: name),
    badge: badge == null ? null : StatusInfo(code: badge, name: badge == 'on-time' ? 'On Time' : (badge == 'late' ? 'Late' : 'Leave')),
    checkIn: code == 'absent' ? null : Duration(hours: inH, minutes: inM),
    checkOut: code == 'absent' ? null : const Duration(hours: 18, minutes: 30),
    worked: code == 'absent' ? Duration.zero : const Duration(hours: 9, minutes: 15),
  );
}

final _days = [
  for (var i = 1; i <= 30; i++)
    i % 11 == 0
        ? _att(i, 'absent', 'Absent', badge: 'leave')
        : i % 7 == 3
            ? _att(i, 'half-day', 'Half Day', badge: 'late', inH: 10, inM: 40)
            : _att(i, 'present', 'Present', badge: 'on-time'),
];

class _FakeAttendance implements AttendanceRepository {
  @override
  Future<AttendanceMonth> getMonth(int year, int month) async {
    await Future<void>.delayed(_delay);
    const names = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return AttendanceMonth(
      year: year,
      month: month,
      monthName: names[month - 1],
      workingDays: 21,
      kpis: const [
        Kpi(key: 'present-days', title: 'Present Days', value: '18'),
        Kpi(key: 'absent-days', title: 'Absent Days', value: '2'),
        Kpi(key: 'half-days', title: 'Half Days', value: '4'),
        Kpi(key: 'holidays', title: 'Holidays', value: '3'),
      ],
      days: _days.where((d) => d.date.month == month && d.date.year == year).toList(),
    );
  }

  @override
  Future<List<AttendanceDay>> getDays(DateTime from, DateTime to) async => _days;

  @override
  Future<AppFeatures> getAppFeatures() async => const AppFeatures(allowAppPunch: true);

  @override
  Future<PunchState> getPunchState() async => PunchState(
        state: 'checked-in',
        nextAction: 'out',
        lastPunch: AttendancePunch(type: 'in', occurredAt: _day(0).add(const Duration(hours: 9, minutes: 12))),
        policySummary: 'General shift 9:30 AM – 6:30 PM · 15 min grace',
      );

  @override
  Future<PunchResult> punch({required String action, required String clientEventId}) async {
    await Future<void>.delayed(_delay);
    return const PunchResult(state: 'accepted', nextAction: 'in');
  }

  @override
  Future<AttendanceReportFile> downloadReport(int year, int month) async =>
      throw const FeatureNotReadyException('Attendance reports');

  @override
  Future<AttendanceReportEmail> emailReport(int year, int month) async =>
      throw const FeatureNotReadyException('Attendance reports');

  @override
  Future<AttendanceAnalytics> getAnalytics(AnalyticsPeriod period) async {
    await Future<void>.delayed(_delay);
    return AttendanceAnalytics(
      periodLabel: period.label,
      from: _day(90),
      to: _day(0),
      comparisonLabel: 'vs previous period',
      kpis: const [
        AnalyticsKpi(key: 'overall-attendance', label: 'Overall Attendance', value: '92.5%', deltaText: '2.5% vs last month', direction: 'up', tone: 'good'),
        AnalyticsKpi(key: 'days-present', label: 'Days Present', value: '58', deltaText: '3 vs last month', direction: 'up', tone: 'good'),
        AnalyticsKpi(key: 'days-absent', label: 'Days Absent', value: '4', deltaText: '1 vs last month', direction: 'up', tone: 'bad'),
        AnalyticsKpi(key: 'half-days', label: 'Half Days', value: '3', deltaText: 'Same as last month'),
      ],
      months: const [
        AnalyticsBar(label: 'Aug', percent: 86),
        AnalyticsBar(label: 'Sep', percent: 91),
        AnalyticsBar(label: 'Oct', percent: 95),
        AnalyticsBar(label: 'Nov', percent: 78),
      ],
      weeks: const [
        AnalyticsBar(label: 'Week 1', percent: 100),
        AnalyticsBar(label: 'Week 2', percent: 90),
        AnalyticsBar(label: 'Week 3', percent: 70),
        AnalyticsBar(label: 'Week 4', percent: 95),
      ],
      insights: const [
        AnalyticsInsight(kind: 'trend', emoji: '📈', title: 'Trending up', text: 'Attendance is 2.5% higher than last month.'),
        AnalyticsInsight(kind: 'watch-out', emoji: '⏰', title: 'Late on Mondays', text: 'Three of your four late arrivals were on a Monday.'),
      ],
      workingDays: 63,
      present: 58,
      absent: 4,
      halfDays: 3,
      attendanceRate: 92.5,
    );
  }
}

class _FakeLeave implements LeaveRepository {
  @override
  Future<List<LeaveBalance>> getBalances() async {
    await Future<void>.delayed(_delay);
    return const [
      LeaveBalance(typeCode: 'CL', typeName: 'Casual Leave', entitled: 12, used: 4, pending: 1, available: 7, tone: 'blue', emoji: '🌴'),
      LeaveBalance(typeCode: 'SL', typeName: 'Sick Leave', entitled: 6, used: 1, available: 5, tone: 'pink', emoji: '🤒'),
      LeaveBalance(typeCode: 'EL', typeName: 'Earned Leave', entitled: 15, used: 3, available: 12, tone: 'green', emoji: '🏖️'),
      LeaveBalance(typeCode: 'CO', typeName: 'Comp Off', entitled: 2, available: 2, tone: 'purple', emoji: '🔁'),
    ];
  }

  @override
  Future<CursorPage<LeaveRequestItem>> getMyRequests({String? cursor}) async => CursorPage(items: [
        LeaveRequestItem(id: 'r1', typeCode: 'CL', typeName: 'Casual Leave', from: _day(-5), to: _day(-4), days: 2, status: const StatusInfo(code: 'Pending', name: 'Pending', tone: 'warning'), submittedAt: _day(1), emoji: '🌴'),
        LeaveRequestItem(id: 'r2', typeCode: 'SL', typeName: 'Sick Leave', from: _day(20), to: _day(20), days: 1, status: const StatusInfo(code: 'Approved', name: 'Approved', tone: 'success'), submittedAt: _day(21), emoji: '🤒'),
        LeaveRequestItem(id: 'r3', typeCode: 'EL', typeName: 'Earned Leave', from: _day(60), to: _day(56), days: 5, status: const StatusInfo(code: 'Rejected', name: 'Rejected', tone: 'danger'), submittedAt: _day(70), emoji: '🏖️'),
      ]);

  @override
  Future<LeaveCalculation> calculate(LeaveQuery query) async {
    await Future<void>.delayed(_delay);
    final days = query.to.difference(query.from).inDays + 1.0;
    return LeaveCalculation(token: 't', requestedDays: days, chargeableDays: days, balanceBefore: 7, balanceAfter: 7 - days);
  }

  @override
  Future<void> submit({required LeaveQuery query, required String reason, required String calculationToken, required String idempotencyKey}) =>
      Future<void>.delayed(_delay);

  @override
  Future<void> withdraw(String requestId, {String? comment}) => Future<void>.delayed(_delay);
}

class _FakeNotifications implements NotificationsRepository {
  @override
  Future<CursorPage<NotificationItem>> list({String? cursor}) async {
    await Future<void>.delayed(_delay);
    return CursorPage(items: [
      NotificationItem(id: 'n1', category: 'Leave', title: 'Leave approved', preview: 'Your sick leave on ${_day(20).day}/${_day(20).month} was approved by Priya.', occurredAt: _now.subtract(const Duration(minutes: 25))),
      NotificationItem(id: 'n2', category: 'Interview', title: 'Interview tomorrow', preview: 'Rajesh Kumar · Store Manager · 10:30 AM', occurredAt: _now.subtract(const Duration(hours: 3))),
      NotificationItem(id: 'n3', category: 'Attendance', title: 'Correction approved', preview: 'Your missed punch was corrected.', isRead: true, occurredAt: _day(2)),
      NotificationItem(id: 'n4', category: 'Gate pass', title: 'Gate pass ready', preview: 'Show the QR at the gate.', isRead: true, occurredAt: _day(5)),
    ]);
  }

  @override
  Future<void> markRead(List<String> ids) async {}
  @override
  Future<void> delete(String id) async {}
}

class _FakeSelfService implements SelfServiceRepository {
  @override
  Future<AppFeatures> getAppFeatures() async => const AppFeatures(
        showSalaryDetails: true,
        showBankDetails: true,
        showOnboarding: true,
        allowGatePassRequests: true,
        allowAttendanceCorrections: true,
        allowAppPunch: true,
      );

  @override
  Future<SalaryDetails> getSalary() async {
    await Future<void>.delayed(_delay);
    return const SalaryDetails(
      isConfigured: true,
      gradeName: 'G4 · Store Management',
      basicMonthly: 30000,
      allowances: [SalaryLine(name: 'House rent allowance', amount: 12000), SalaryLine(name: 'Conveyance', amount: 1600)],
      grossMonthly: 43600,
      deductions: [SalaryLine(name: 'Provident fund', amount: 3600), SalaryLine(name: 'Professional tax', amount: 200)],
      totalDeductionsMonthly: 3800,
      netMonthly: 39800,
      annualGross: 523200,
      paymentFrequency: 'Monthly',
      paymentMode: 'Bank transfer',
      paymentSchedule: 'Last working day',
    );
  }

  @override
  Future<PayslipSlip> getLatestPayslip() async {
    await Future<void>.delayed(_delay);
    return const PayslipSlip(
      hasSlip: true,
      id: 'slip-1',
      period: 'December 2024',
      netPay: 42000,
      yearToDateGross: 50000,
      yearToDateTax: 4500,
      earnings: [
        SalaryLine(name: 'Basic', amount: 40000),
        SalaryLine(name: 'Dearness Allowance', amount: 5000),
        SalaryLine(name: 'House Rent Allowance', amount: 5000),
      ],
      deductions: [
        SalaryLine(name: 'Professional Tax', amount: 500),
        SalaryLine(name: 'Tax Deducted at Source', amount: 4500),
        SalaryLine(name: 'Provident Fund', amount: 3000),
      ],
    );
  }

  @override
  Future<BankAccount> getBankAccount() async => BankAccount(
        hasAccount: true,
        bankName: 'State Bank of India',
        accountHolderName: _isHr ? 'Meera Shah' : 'Asha Rao',
        maskedAccountNumber: 'XXXXXXXX4321',
        ifsc: 'SBIN0001234',
        accountType: 'Savings',
        updatedAt: _day(40),
      );

  /// Shows the 501 "coming soon" state.
  @override
  Future<Onboarding> getOnboarding() async {
    await Future<void>.delayed(_delay);
    throw const FeatureNotReadyException('Onboarding');
  }

  @override
  Future<OwnProfile> getOwnProfile() async =>
      const OwnProfile(email: 'asha.rao@kapson.in', phone: '+91 98765 43210', canEditEmail: true, canEditPhone: true);

  @override
  Future<void> updateOwnProfile({String? phone, String? personalEmail}) async {
    await Future<void>.delayed(_delay);
    throw const FeatureNotReadyException('Profile Updates');
  }
}

class _FakePresence implements PresenceRepository {
  static const _pending = StatusInfo(code: 'Pending', name: 'Pending', tone: 'pending');
  static const _approved = StatusInfo(code: 'Approved', name: 'Approved', tone: 'success');

  final _passes = [
    GatePass(
      id: 'p1', displayName: 'Asha Rao', passType: 'DayPass', fromDate: _day(0), toDate: _day(0),
      fromTime: const Duration(hours: 15), toTime: const Duration(hours: 17), purpose: 'Bank visit',
      status: _approved, canWithdraw: true, canShowCredential: true,
    ),
    GatePass(
      id: 'p2', displayName: 'Asha Rao', passType: 'MultiDayPass', fromDate: _day(-3), toDate: _day(-5),
      purpose: 'Family function in Ludhiana', status: _pending, canWithdraw: true,
    ),
  ];

  @override
  Future<List<GatePass>> getMyPasses() async {
    await Future<void>.delayed(_delay);
    return [..._passes];
  }

  @override
  Future<GatePassCredential> getCredential(String passId) async =>
      GatePassCredential(passId: passId, token: 'KAPSONS-PASS-$passId-PREVIEW', validFrom: _day(0), validTo: _day(0));

  @override
  Future<void> requestPass({
    required bool multiDay, required DateTime fromDate, required DateTime toDate, Duration? fromTime,
    Duration? toTime, required String purpose, String? destination, required String idempotencyKey,
  }) async => Future<void>.delayed(_delay);

  @override
  Future<void> withdrawPass(String passId) async {}

  @override
  Future<List<Movement>> getMyMovements() async => [
        Movement(
          id: 'm1', kind: 'Official', detail: 'Supplier meeting', state: 'Returned',
          goingOut: _day(2).add(const Duration(hours: 12)), expectedReturn: _day(2).add(const Duration(hours: 14)),
          actualReturn: _day(2).add(const Duration(hours: 13, minutes: 40)), minutesOut: 100,
        ),
      ];

  @override
  Future<void> declareOut({
    required bool official, required DateTime expectedReturn, required String detail, String? destination,
    required String idempotencyKey,
  }) async {}

  @override
  Future<void> recordReturn(String movementId) async {}

  @override
  Future<List<AttendanceCorrection>> getMyCorrections() async => [
        AttendanceCorrection(
          id: 'c1', date: _day(3), reason: 'Forgot to punch out', status: _pending,
          originalPunches: [CorrectionPunch(type: 'In', at: _day(3).add(const Duration(hours: 9, minutes: 2)))],
          requestedPunches: [
            CorrectionPunch(type: 'In', at: _day(3).add(const Duration(hours: 9, minutes: 2))),
            CorrectionPunch(type: 'Out', at: _day(3).add(const Duration(hours: 18, minutes: 30))),
          ],
        ),
      ];

  @override
  Future<void> requestCorrection({
    required DateTime date, required String reasonCode, String? comment, required Duration checkIn,
    Duration? checkOut, required String idempotencyKey,
  }) async {}

  @override
  Future<void> withdrawCorrection(String correctionId) async {}

  @override
  Future<List<OnDutyRequest>> getMyOnDuty() async => [
        OnDutyRequest(
          id: 'o1', displayName: 'Asha Rao', purpose: 'Store audit', location: 'Kapsons Ludhiana',
          reason: 'Quarterly audit', status: _approved, fromDate: _day(10), toDate: _day(9),
        ),
      ];

  @override
  Future<void> requestOnDuty({
    required String purpose, required DateTime fromDate, required DateTime toDate, required String location,
    required String reason, required String idempotencyKey,
  }) async {}

  @override
  Future<void> withdrawOnDuty(String requestId) async {}

  @override
  Future<ApprovalQueues> getApprovalQueues(ApprovalRights rights) async {
    await Future<void>.delayed(_delay);
    return ApprovalQueues(
      leave: rights.leave
          ? [
              LeaveApproval(
                requestId: 'l1', displayName: 'Rohit Verma', employeeNumber: 'EMP-022', leaveType: 'Casual Leave',
                days: 2, reason: 'Sister’s wedding', from: _day(-4), to: _day(-5), submittedAt: _day(1),
                designation: 'Sales Associate', department: 'Retail',
              ),
            ]
          : const [],
    );
  }

  @override
  Future<void> decideLeave(String requestId, String decision, {String? comment}) async {}
  @override
  Future<void> decidePass(String passId, String decision, {String? comment}) async {}
  @override
  Future<void> decideCorrection(AttendanceCorrection correction, String decision, {String? comment}) async {}
  @override
  Future<void> decideOnDuty(String requestId, String decision, {String? comment}) async {}
}


class _FakeRecruitment implements RecruitmentRepository {
  @override
  Future<List<EmployeeMasterOption>> getEmployeeMaster() async => const [
        EmployeeMasterOption(
          id: '1',
          employeeNumber: 'EMP-1001',
          displayName: 'Simran Kaur',
          jobTitle: 'HR Manager',
          department: 'Human Resources',
          email: 'simran.kaur@kapsons.com',
          phone: '+919876543210',
        ),
      ];

  @override
  Future<RecruitmentDashboard> getDashboard() async => RecruitmentDashboard(
        kpis: const [
          Kpi(key: 'total-jobs', title: 'Total Jobs', value: '3'),
          Kpi(key: 'active-jobs', title: 'Active Jobs', value: '2'),
          Kpi(key: 'total-applicants', title: 'Total Applicants', value: '3'),
        ],
        upcomingInterviews: _interviews,
        byJobTitle: const [CountRow('Store Manager', 2), CountRow('Sales Executive', 1)],
        byStage: const [CountRow('Applied', 2), CountRow('Shortlisted', 1)],
      );

  @override
  Future<List<JobItem>> getJobs() async {
    await Future<void>.delayed(_delay);
    return [
      JobItem(id: 1, title: 'Store Manager', department: 'Retail', location: 'Mumbai', employmentType: 'Full time', workMode: 'On site', experience: '5-8 years', status: 'Active', isPublished: true, expiresOn: _day(-20), salaryRange: '₹6–8 LPA', updatedAt: _day(2)),
      JobItem(id: 2, title: 'Sales Executive', department: 'Retail', location: 'Pune', employmentType: 'Full time', workMode: 'On site', experience: '2-4 years', status: 'Active', isPublished: true, expiresOn: _day(-12), salaryRange: '₹3–4 LPA', updatedAt: _day(4)),
      JobItem(id: 3, title: 'Visual Merchandiser', department: 'Design', location: 'Delhi', employmentType: 'Contract', workMode: 'Hybrid', experience: '3-5 years', status: 'Draft', updatedAt: _day(9)),
    ];
  }

  @override
  Future<JobDetail> getJob(int id) async => JobDetail(
        job: (await getJobs()).firstWhere((j) => j.id == id, orElse: () => const JobItem(id: 1, title: 'Store Manager')),
        responsibilities: const ['Lead retail store team', 'Achieve monthly targets'],
        requirements: const ['Bachelor degree', '3+ years retail management'],
      );

  @override
  Future<CreateJobResult> createJob(CreateJobInput input) async =>
      CreateJobResult(id: '99', status: input.status, slug: 'new-job', isPublished: input.status == 'Active');

  @override
  Future<void> changeJobStatus(int id, String status, {String? comment}) async {}

  @override
  Future<List<ApplicationItem>> getApplications({String? stage}) async {
    await Future<void>.delayed(_delay);
    final all = [
      ApplicationItem(id: '1', candidate: const PersonRef(id: 'c1', displayName: 'Rajesh Kumar'), jobTitle: 'Store Manager', email: 'rajesh@example.com', phone: '+91 9876543210', stage: const StatusInfo(code: 'Shortlisted', name: 'Shortlisted', tone: 'success'), appliedAt: _day(6), rating: 4.5),
      ApplicationItem(id: '2', candidate: const PersonRef(id: 'c2', displayName: 'Amit Patel'), jobTitle: 'Sales Executive', email: 'amit@example.com', phone: '+91 9876543211', stage: const StatusInfo(code: 'Applied', name: 'Applied', tone: 'info'), appliedAt: _day(2)),
      ApplicationItem(id: '3', candidate: const PersonRef(id: 'c3', displayName: 'Sneha Iyer'), jobTitle: 'Visual Merchandiser', email: 'sneha@example.com', phone: '+91 9876543212', stage: const StatusInfo(code: 'Screening', name: 'Screening', tone: 'warning'), appliedAt: _day(3)),
    ];
    return stage == null ? all : all.where((a) => a.stage.code == stage).toList();
  }

  @override
  Future<ApplicationDetail> getApplication(String id) async {
    final items = await getApplications();
    return ApplicationDetail(summary: items.firstWhere((a) => a.id == id, orElse: () => items.first));
  }

  @override
  Future<DecisionResult> decide(
    String applicationId,
    ApplicationDecision decision,
    String reason, {
    Map<String, dynamic>? structuredFields,
  }) async {
    await Future<void>.delayed(_delay);
    if (decision == ApplicationDecision.shortlist) {
      return const DecisionResult(
        status: 'Shortlisted',
        message: 'Shortlisted and temporary credentials issued.',
        credentials: OnboardingCredentials(
          candidateName: 'Amit Patel',
          loginId: 'KAP-ONB-0002',
          email: 'amit@example.com',
          temporaryPassword: 'Kapsons#1234',
          downloadUrl: 'https://app-kapson-dev-um4u7q.azurewebsites.net/download',
        ),
      );
    }
    return const DecisionResult(status: 'Rejected', message: 'Applicant rejected.');
  }

  @override
  Future<void> scheduleInterview(InterviewInvite invite, {String? idempotencyKey}) async {}
}

class _FakeCandidateOnboarding implements CandidateOnboardingRepository {
  @override
  Future<({int currentStep, Map<String, dynamic> stepData, bool isSubmitted})?> loadDraft() async => null;

  @override
  Future<void> saveDraft({
    required int currentStep,
    required Map<String, dynamic> stepData,
    bool isSubmitted = false,
  }) async {}
  @override
  Future<CandidateOnboardingData> load() async => const CandidateOnboardingData(
        onboardingId: 1,
        candidateName: 'Amit Patel',
        email: 'amit@example.com',
        jobTitle: 'Sales Executive',
        stage: 'InProgress',
        completionPercent: 12,
        tasks: [
          CandidateTaskDto(id: 1, code: 'PERSONAL_DETAILS', title: 'Personal Details'),
          CandidateTaskDto(id: 2, code: 'EDUCATION_HISTORY', title: 'Education History'),
          CandidateTaskDto(id: 3, code: 'PREVIOUS_EMPLOYMENT', title: 'Previous Employment'),
          CandidateTaskDto(id: 4, code: 'BANK_ACCOUNT', title: 'Bank Details'),
          CandidateTaskDto(id: 5, code: 'ADDRESS_EMERGENCY', title: 'Emergency Contact'),
        ],
      );

  @override
  Future<void> submitForm({required int onboardingId, required int taskId, required Map<String, String> values}) async {}

  @override
  Future<void> uploadDocument({
    required int onboardingId,
    required String categoryCode,
    required String fileName,
    required Uint8List bytes,
  }) async {}
}

class _FakeInterviews implements InterviewsRepository {
  @override
  Future<List<InterviewItem>> list({bool mineOnly = false, String? status}) async {
    await Future<void>.delayed(_delay);
    return _interviews;
  }
}
