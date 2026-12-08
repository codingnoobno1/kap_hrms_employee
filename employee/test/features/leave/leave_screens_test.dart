import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/di/injection.dart';
import 'package:kapson_hrms/core/models/common_models.dart';
import 'package:kapson_hrms/core/network/api_client.dart';
import 'package:kapson_hrms/core/widgets/app_sheet.dart';
import 'package:kapson_hrms/features/leave/domain/leave_models.dart';
import 'package:kapson_hrms/features/leave/domain/leave_repository.dart';
import 'package:kapson_hrms/features/leave/presentation/pages/apply_leave_page.dart';
import 'package:kapson_hrms/features/leave/presentation/pages/leave_page.dart';
import 'package:kapson_hrms/features/presence/domain/presence_models.dart';
import 'package:kapson_hrms/features/presence/domain/presence_repository.dart';
import 'package:kapson_hrms/features/presence/presentation/pages/approvals_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump.dart';

class _MockPresenceRepository extends Mock implements PresenceRepository {}

void main() {
  late MockLeaveRepository leaveRepo;
  late _MockPresenceRepository presenceRepo;

  setUpAll(() {
    registerFallbackValue(LeaveQuery(typeCode: 'CL', from: DateTime(2026, 1, 1), to: DateTime(2026, 1, 1)));
    registerFallbackValue(const ApprovalRights());
  });

  setUp(() {
    leaveRepo = MockLeaveRepository();
    presenceRepo = _MockPresenceRepository();

    when(() => leaveRepo.getBalances()).thenAnswer((_) async => const [
          LeaveBalance(typeCode: 'CL', typeName: 'Casual Leave', available: 3, entitled: 12),
          LeaveBalance(typeCode: 'SL', typeName: 'Sick Leave', available: 5, entitled: 8),
          LeaveBalance(typeCode: 'EL', typeName: 'Earned Leave', available: 10, entitled: 15),
        ]);
    when(() => leaveRepo.getMyRequests(cursor: any(named: 'cursor'))).thenAnswer((_) async => CursorPage(
          items: [
            LeaveRequestItem(
              id: 'r1',
              typeCode: 'CL',
              typeName: 'Casual Leave',
              from: DateTime(2024, 12, 5),
              to: DateTime(2024, 12, 7),
              days: 3,
              status: const StatusInfo(code: 'Approved', name: 'Approved', tone: 'success'),
              submittedAt: DateTime(2024, 12, 1),
            ),
            LeaveRequestItem(
              id: 'r2',
              typeCode: 'SL',
              typeName: 'Sick Leave',
              from: DateTime(2024, 11, 15),
              to: DateTime(2024, 11, 15),
              days: 1,
              status: const StatusInfo(code: 'Approved', name: 'Approved', tone: 'success'),
              submittedAt: DateTime(2024, 11, 14),
            ),
          ],
        ));
    when(() => presenceRepo.getApprovalQueues(any())).thenAnswer((_) async => ApprovalQueues(
          leave: [
            LeaveApproval(
              requestId: 'req-1',
              displayName: 'Rahul Sharma',
              employeeNumber: 'KAP-1042',
              leaveType: 'Sick Leave',
              days: 1,
              reason: 'High fever and doctor has advised rest for the day',
              from: DateTime(2025, 4, 16),
              to: DateTime(2025, 4, 16),
              submittedAt: DateTime(2025, 4, 15),
              designation: 'Store Manager',
              department: 'Sales & Retail',
            ),
            LeaveApproval(
              requestId: 'req-2',
              displayName: 'Amit Malhotra',
              employeeNumber: 'KAP-0655',
              leaveType: 'Earned Leave',
              days: 5,
              reason: 'Annual vacation - planned trip to Himachal Pradesh with family',
              from: DateTime(2025, 4, 22),
              to: DateTime(2025, 4, 26),
              submittedAt: DateTime(2025, 4, 14),
              designation: 'Senior Accountant',
              department: 'Finance',
            ),
          ],
        ));
    when(() => presenceRepo.decideLeave(any(), any(), comment: any(named: 'comment'))).thenAnswer((_) async {});

    sl
      ..registerSingleton<LeaveRepository>(leaveRepo)
      ..registerSingleton<PresenceRepository>(presenceRepo);
  });

  tearDown(sl.reset);

  testWidgets('Apply Leave sheet shows Leave Balance card, dd/mm/yyyy date fields, and validates on Submit Application',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpScreen(
      tester,
      const Scaffold(body: AppSheetFrame(title: 'Apply Leave', child: ApplyLeavePage(asSheet: true))),
    );
    await settle(tester);

    expect(find.text('Apply Leave'), findsOneWidget);
    expect(find.text('Leave Balance'), findsOneWidget);
    expect(find.text('Casual Leave:'), findsOneWidget);
    expect(find.text('3 days'), findsOneWidget);
    expect(find.text('Sick Leave:'), findsOneWidget);
    expect(find.text('5 days'), findsOneWidget);
    expect(find.text('Earned Leave:'), findsOneWidget);
    expect(find.text('10 days'), findsOneWidget);
    expect(find.text('Select Leave Type'), findsOneWidget);
    expect(find.text('dd/mm/yyyy'), findsNWidgets(2));
    expect(find.text('Submit Application'), findsOneWidget);

    await tester.ensureVisible(find.text('Submit Application'));
    await tester.tap(find.text('Submit Application'));
    await settle(tester);

    expect(find.text('Please select a leave type.'), findsOneWidget);
  });

  testWidgets('Leave History sheet renders Figma inline date range, days, and status', (tester) async {
    await pumpScreen(
      tester,
      const Scaffold(body: AppSheetFrame(title: 'Leave History', child: LeaveHistorySheet())),
    );
    await settle(tester);

    expect(find.text('Leave History'), findsOneWidget);
    expect(find.text('Casual Leave'), findsOneWidget);
    expect(find.textContaining('5 Dec 2024 - 7 Dec 2024 (3 days) • Approved', findRichText: true), findsOneWidget);
    expect(find.text('Sick Leave'), findsOneWidget);
    expect(find.textContaining('15 Nov 2024 (1 day) • Approved', findRichText: true), findsOneWidget);
  });

  testWidgets('Leave Pending for Approval sheet renders banner, cards, and Approve / Disapprove / Cancel Request',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpScreen(
      tester,
      const Scaffold(body: AppSheetFrame(title: 'Leave Pending for Approval', child: LeavePendingApprovalSheet())),
    );
    await settle(tester);

    expect(find.text('Leave Pending for Approval'), findsOneWidget);
    expect(find.text('2 Leave request(s) awaiting approval'), findsOneWidget);
    expect(find.text('Sick Leave'), findsOneWidget);
    expect(find.text('Rahul Sharma'), findsOneWidget);
    expect(find.text('KAP-1042'), findsOneWidget);
    expect(find.text('Pending'), findsWidgets);
    expect(find.text('Approve'), findsWidgets);
    expect(find.text('Disapprove'), findsWidgets);
    expect(find.text('Cancel Request'), findsWidgets);

    // Trigger Disapprove on first card and verify backend receives decision='reject' + reason.
    await tester.tap(find.text('Disapprove').first);
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Peak store weekend');
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Disapprove'));
    await settle(tester);

    verify(() => presenceRepo.decideLeave('req-1', 'reject', comment: 'Peak store weekend')).called(1);
  });
}
