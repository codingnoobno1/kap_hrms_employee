import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/di/injection.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/core/models/common_models.dart';
import 'package:kapson_hrms/core/network/api_client.dart';
import 'package:kapson_hrms/core/storage/preferences_store.dart';
import 'package:kapson_hrms/core/theme/theme_cubit.dart';
import 'package:kapson_hrms/core/widgets/app_sheet.dart';
import 'package:kapson_hrms/features/attendance/domain/attendance_models.dart';
import 'package:kapson_hrms/features/attendance/domain/attendance_repository.dart';
import 'package:kapson_hrms/features/attendance/presentation/pages/analytics_page.dart';
import 'package:kapson_hrms/features/attendance/presentation/pages/attendance_page.dart';
import 'package:kapson_hrms/features/attendance/presentation/pages/full_month_page.dart';
import 'package:kapson_hrms/features/home/domain/home_models.dart';
import 'package:kapson_hrms/features/home/domain/home_repository.dart';
import 'package:kapson_hrms/features/home/presentation/pages/home_page.dart';
import 'package:kapson_hrms/features/interviews/domain/interviews_repository.dart';
import 'package:kapson_hrms/features/interviews/presentation/pages/interviews_page.dart';
import 'package:kapson_hrms/features/leave/domain/leave_repository.dart';
import 'package:kapson_hrms/features/leave/presentation/pages/apply_leave_page.dart';
import 'package:kapson_hrms/features/leave/presentation/pages/leave_page.dart';
import 'package:kapson_hrms/features/manage/domain/recruitment_models.dart';
import 'package:kapson_hrms/features/manage/domain/recruitment_repository.dart';
import 'package:kapson_hrms/features/manage/presentation/pages/create_job_page.dart';
import 'package:kapson_hrms/features/manage/presentation/pages/hr_dashboard_page.dart';
import 'package:kapson_hrms/features/manage/presentation/pages/manage_page.dart';
import 'package:kapson_hrms/features/menu/domain/self_service_models.dart';
import 'package:kapson_hrms/features/menu/domain/self_service_repository.dart';
import 'package:kapson_hrms/features/menu/presentation/pages/menu_page.dart';
import 'package:kapson_hrms/features/menu/presentation/pages/self_service_pages.dart';
import 'package:kapson_hrms/features/notifications/domain/notifications_repository.dart';
import 'package:kapson_hrms/features/notifications/presentation/pages/notifications_page.dart';
import 'package:kapson_hrms/features/onboarding/domain/candidate_onboarding_repository.dart';
import 'package:kapson_hrms/features/onboarding/domain/onboarding_wizard_models.dart';
import 'package:kapson_hrms/features/onboarding/presentation/pages/onboarding_wizard_page.dart';
import 'package:kapson_hrms/features/auth/domain/entities/auth_session.dart';
import 'package:kapson_hrms/features/presence/domain/presence_models.dart';
import 'package:kapson_hrms/features/presence/domain/presence_repository.dart';
import 'package:kapson_hrms/features/presence/presentation/pages/approvals_page.dart';
import 'package:kapson_hrms/features/presence/presentation/pages/corrections_pages.dart';
import 'package:kapson_hrms/features/presence/presentation/pages/gate_pass_pages.dart';
import 'package:kapson_hrms/features/presence/presentation/pages/going_out_page.dart';
import 'package:kapson_hrms/features/presence/presentation/pages/on_duty_pages.dart';
import 'package:kapson_hrms/features/settings/presentation/pages/theme_settings_page.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fixtures.dart';
import '../helpers/pump.dart';

class _MemoryStore implements PreferencesStore {
  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {}
}

const _longIdentity = IdentityCard(
  employeeId: 'e1',
  employeeNumber: 'EMP-000123',
  displayName: 'Venkata Subramanian Ramakrishnan Iyer',
  jobTitle: 'Senior Regional Visual Merchandising Manager',
  department: 'Retail Operations and Store Experience',
  phone: '+91 98765 43210',
);

const _analytics = AttendanceAnalytics(
  periodLabel: 'This Month',
  comparisonLabel: 'vs Last Month',
  kpis: [
    AnalyticsKpi(key: 'overall-attendance', label: 'Overall Attendance', value: '92.5%', deltaText: '2.5% vs Last Month', direction: 'up', tone: 'good'),
    AnalyticsKpi(key: 'days-present', label: 'Days Present', value: '18', deltaText: '1 vs Last Month', direction: 'down', tone: 'bad'),
    AnalyticsKpi(key: 'days-absent', label: 'Days Absent', value: '2'),
    AnalyticsKpi(key: 'half-days', label: 'Half Days', value: '1'),
  ],
  months: [
    AnalyticsBar(label: 'Sep', percent: 88),
    AnalyticsBar(label: 'Oct', percent: 95),
    AnalyticsBar(label: 'Nov', percent: 72),
  ],
  weeks: [AnalyticsBar(label: 'Week 1', percent: 100), AnalyticsBar(label: 'Week 2', percent: 60)],
  insights: [AnalyticsInsight(kind: 'trend', emoji: '📈', title: 'Improving', text: 'Your attendance is up on last month.')],
  workingDays: 20,
  present: 18,
  absent: 2,
  halfDays: 1,
  attendanceRate: 92.5,
);

void _registerFakes() {
  final home = MockHomeRepository();
  when(() => home.getSummary()).thenAnswer((_) async => const HomeSummary(identity: _longIdentity, kpis: kpis));
  when(() => home.getMyInterviews()).thenAnswer((_) async => InterviewSchedule(isInterviewer: true, interviews: [interview]));

  final attendance = MockAttendanceRepository();
  when(() => attendance.getMonth(any(), any())).thenAnswer((i) async => monthFor(i.positionalArguments[0] as int, i.positionalArguments[1] as int));
  when(() => attendance.getDays(any(), any())).thenAnswer((_) async => attendanceDays);
  when(() => attendance.getAppFeatures()).thenAnswer((_) async => const AppFeatures(allowAppPunch: true, requireLocationForPunch: true));
  when(() => attendance.getPunchState()).thenAnswer((_) async => PunchState(
        state: 'checked-in',
        nextAction: 'out',
        lastPunch: AttendancePunch(type: 'in', occurredAt: DateTime(2026, 11, 3, 9, 15)),
        policySummary: 'General shift 9:30 AM – 6:30 PM, 15 minutes grace.',
      ));
  when(() => attendance.getAnalytics(any())).thenAnswer((_) async => _analytics);

  final leave = MockLeaveRepository();
  when(() => leave.getBalances()).thenAnswer((_) async => balances);
  when(() => leave.getMyRequests(cursor: any(named: 'cursor'))).thenAnswer((_) async => CursorPage(items: leaveRequests, nextCursor: 'c', hasMore: true));

  final notificationsRepo = MockNotificationsRepository();
  when(() => notificationsRepo.list(cursor: any(named: 'cursor'))).thenAnswer((_) async => CursorPage(items: notifications));

  final selfService = MockSelfServiceRepository();
  when(() => selfService.getAppFeatures())
      .thenAnswer((_) async => const AppFeatures(showSalaryDetails: true, showBankDetails: true, showOnboarding: true));
  when(() => selfService.getSalary()).thenAnswer((_) async => const SalaryDetails(
        isConfigured: true,
        gradeName: 'G4',
        basicMonthly: 30000,
        allowances: [SalaryLine(name: 'House Rent Allowance (Metro City Rate)', amount: 12000)],
        grossMonthly: 42000,
        deductions: [SalaryLine(name: 'Provident Fund', amount: 3600)],
        totalDeductionsMonthly: 3600,
        netMonthly: 38400,
        annualGross: 504000,
        paymentFrequency: 'Monthly',
        paymentMode: 'Bank transfer',
        paymentSchedule: 'Last working day',
      ));
  when(() => selfService.getBankAccount()).thenAnswer((_) async => const BankAccount(
        hasAccount: true,
        bankName: 'State Bank of India',
        accountHolderName: 'Venkata Subramanian Ramakrishnan Iyer',
        maskedAccountNumber: 'XXXXXXXX4321',
        ifsc: 'SBIN0001234',
        accountType: 'Savings',
      ));
  when(() => selfService.getOnboarding()).thenThrow(const FeatureNotReadyException('Onboarding'));

  final recruitment = MockRecruitmentRepository();
  when(() => recruitment.getDashboard()).thenAnswer((_) async => const RecruitmentDashboard(kpis: [
        Kpi(key: 'open-jobs', title: 'Open Jobs', value: '4'),
        Kpi(key: 'applications', title: 'Applications', value: '37'),
      ]));
  when(() => recruitment.getJobs()).thenAnswer((_) async => [
        JobItem(
          id: 1,
          title: 'Senior Store Manager – Flagship',
          department: 'Retail',
          location: 'Mumbai',
          employmentType: 'Full time',
          workMode: 'On site',
          status: 'Published',
          expiresOn: DateTime(2026, 12, 1),
          salaryRange: '₹6–8 LPA',
        ),
      ]);
  when(() => recruitment.getApplications(stage: any(named: 'stage'))).thenAnswer((_) async => const []);

  final interviews = MockInterviewsRepository();
  when(() => interviews.list(mineOnly: any(named: 'mineOnly'), status: any(named: 'status'))).thenAnswer((_) async => [interview]);

  const pending = StatusInfo(code: 'Pending', name: 'Pending', tone: 'pending');
  final pass = GatePass(
    id: 'p1',
    displayName: 'Venkata Subramanian Ramakrishnan Iyer',
    designation: 'Senior Visual Merchandising Executive',
    passType: 'MultiDayPass',
    fromDate: DateTime(2026, 11, 3),
    toDate: DateTime(2026, 11, 5),
    purpose: 'Family function in Ludhiana with travel on both days',
    status: pending,
    canWithdraw: true,
  );
  final correction = AttendanceCorrection(
    id: 'c1',
    date: DateTime(2026, 10, 23),
    reason: 'Forgot to punch out after the stock count ran late',
    status: pending,
    employeeName: 'Venkata Subramanian Ramakrishnan Iyer',
    originalPunches: [CorrectionPunch(type: 'In', at: DateTime(2026, 10, 23, 9, 1))],
    requestedPunches: [CorrectionPunch(type: 'In', at: DateTime(2026, 10, 23, 9, 1)), CorrectionPunch(type: 'Out', at: DateTime(2026, 10, 23, 18, 10))],
  );
  final onDuty = OnDutyRequest(
    id: 'o1',
    displayName: 'Venkata Subramanian Ramakrishnan Iyer',
    purpose: 'Quarterly store audit and visual merchandising review',
    location: 'Kapsons Flagship, Mall Road, Ludhiana',
    reason: 'Audit',
    status: pending,
    fromDate: DateTime(2026, 11, 10),
    toDate: DateTime(2026, 11, 12),
    canWithdraw: true,
  );
  final presence = MockPresenceRepository();
  when(() => presence.getMyPasses()).thenAnswer((_) async => [pass]);
  when(() => presence.getMyMovements()).thenAnswer((_) async => [
        Movement(id: 'm1', kind: 'Personal', detail: 'Doctor appointment at the Sector 17 clinic', state: 'Open', goingOut: DateTime(2026, 11, 3, 14), expectedReturn: DateTime(2026, 11, 3, 15), isOverdue: true),
      ]);
  when(() => presence.getMyCorrections()).thenAnswer((_) async => [correction]);
  when(() => presence.getMyOnDuty()).thenAnswer((_) async => [onDuty]);
  when(() => presence.getApprovalQueues(any())).thenAnswer((_) async => ApprovalQueues(
        leave: [
          LeaveApproval(
            requestId: 'l1',
            displayName: 'Venkata Subramanian Ramakrishnan Iyer',
            employeeNumber: 'EMP-1022',
            leaveType: 'Casual Leave',
            days: 2,
            reason: 'Sister’s wedding',
            from: DateTime(2026, 11, 10),
            to: DateTime(2026, 11, 11),
            submittedAt: DateTime(2026, 11, 2),
            designation: 'Senior Visual Merchandising Executive',
            department: 'Retail Operations',
          ),
        ],
        passes: [pass],
        corrections: [correction],
        onDuty: [onDuty],
      ));

  final candidateOnboarding = _MockCandidateOnboardingRepository();
  when(() => candidateOnboarding.load()).thenAnswer((_) async => const CandidateOnboardingData(
        onboardingId: 12,
        candidateName: 'Ananya Sharma',
        email: 'ananya@example.com',
        jobTitle: 'Store Manager',
        tasks: [CandidateTaskDto(id: 1, code: 'PERSONAL_DETAILS', title: 'Personal Details')],
      ));

  sl
    ..registerSingleton<PresenceRepository>(presence)
    ..registerSingleton<HomeRepository>(home)
    ..registerSingleton<AttendanceRepository>(attendance)
    ..registerSingleton<LeaveRepository>(leave)
    ..registerSingleton<NotificationsRepository>(notificationsRepo)
    ..registerSingleton<SelfServiceRepository>(selfService)
    ..registerSingleton<RecruitmentRepository>(recruitment)
    ..registerSingleton<InterviewsRepository>(interviews)
    ..registerSingleton<CandidateOnboardingRepository>(candidateOnboarding);
}

class _MockCandidateOnboardingRepository extends Mock implements CandidateOnboardingRepository {}

class MockPresenceRepository extends Mock implements PresenceRepository {}

const approverSession = AuthSession(
  userName: 'mgr01',
  displayName: 'Kiran Bedi',
  portal: 'Employee',
  permissions: ['LEAVE.APPROVE', 'GATEPASS.APPROVE', 'ATTENDANCE.APPROVE', 'ONDUTY.APPROVE'],
);

void main() {
  setUpAll(() {
    registerFallbackValue(DateTime(2000));
    registerFallbackValue(AnalyticsPeriod.thisMonth);
    registerFallbackValue(const ApprovalRights());
  });

  setUp(_registerFakes);
  tearDown(sl.reset);

  final screens = <String, (Widget, String)>{
    'Home': (const HomePage(), 'Venkata Subramanian Ramakrishnan Iyer'),
    'Attendance': (const AttendancePage(), 'Check out'),
    'Full month': (const FullMonthPage(), 'Days'),
    'Analytics': (const AnalyticsPage(), 'Monthly trend'),
    'Leave': (const LeavePage(), 'Casual Leave:'),
    'Apply leave': (const ApplyLeavePage(), 'Submit Application'),
    'Apply leave sheet': (const Scaffold(body: AppSheetFrame(title: 'Apply Leave', child: ApplyLeavePage(asSheet: true))), 'Submit Application'),
    'Leave history sheet': (const Scaffold(body: AppSheetFrame(title: 'Leave History', child: LeaveHistorySheet())), 'Casual Leave'),
    'Leave pending approval sheet': (const Scaffold(body: AppSheetFrame(title: 'Leave Pending for Approval', child: LeavePendingApprovalSheet())), '1 Leave request(s) awaiting approval'),
    'Notifications': (const NotificationsPage(), 'Leave approved'),
    'Menu': (const MenuPage(), 'Salary Details'),
    'Profile': (const ProfilePage(), 'Employee ID'),
    'Salary': (const SalaryPage(), 'Net monthly'),
    'Bank': (const BankDetailsPage(), 'XXXXXXXX4321'),
    'Onboarding (501)': (const OnboardingPage(), 'Coming soon'),
    'Onboarding Wizard': (const OnboardingWizardPage(), 'Employee Onboarding'),
    'Admin Home': (const HrDashboardPage(), 'Applicants Analytics'),
    'Create Job': (const CreateJobPage(), 'Create New Job Opportunity'),
    'Manage': (const ManagePage(), 'Senior Store Manager – Flagship'),
    'Interviews': (const InterviewsPage(), 'Rajesh Kumar'),
    'Gate passes': (const MyGatePassesPage(), 'MULTI-DAY PASS'),
    'Apply gate pass': (const ApplyGatePassPage(), 'Request pass'),
    'Going out': (const GoingOutPage(), "I'm back"),
    'Going out form': (const DeclareOutPage(), 'Record going out'),
    'Corrections': (const MyCorrectionsPage(), 'Withdraw'),
    'Request correction': (const RequestCorrectionPage(), 'Send for approval'),
    'On duty': (const MyOnDutyPage(), 'Withdraw'),
    'Apply on duty': (const ApplyOnDutyPage(), 'Request on duty'),
    'Approvals': (const ApprovalsPage(), 'Casual Leave'),
  };

  for (final MapEntry(key: name, value: (screen, expected)) in screens.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('$name renders on a 360×640 phone at 1.5× text (${brightness.name})', (tester) async {
        useSmallPhone(tester);
        await pumpScreen(tester, screen, session: name == 'Manage' || name == 'Interviews' ? hrSession : (name == 'Approvals' ? approverSession : employeeSession), textScale: 1.5, brightness: brightness);
        await settle(tester);

        expect(tester.takeException(), isNull);
        // Scroll the page (lists build lazily) until the expected content exists.
        for (var i = 0; i < 15 && find.text(expected).evaluate().isEmpty; i++) {
          await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(find.text(expected), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Appearance renders on a small phone', (tester) async {
    useSmallPhone(tester);
    final theme = ThemeCubit(_MemoryStore());
    addTearDown(theme.close);
    await pumpScreen(tester, BlocProvider.value(value: theme, child: const ThemeSettingsPage()), textScale: 1.5);
    await settle(tester);
    expect(find.text('Kapsons Coral'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Ocean'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Ocean'));
    await tester.pump();
    expect(theme.state.presetKey, 'ocean');
  });

  testWidgets('a screen that cannot reach the server shows offline with retry', (tester) async {
    when(() => sl<HomeRepository>().getSummary()).thenThrow(const NetworkException());
    useSmallPhone(tester);
    await pumpScreen(tester, const HomePage());
    await settle(tester);
    expect(find.text("You're offline"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
