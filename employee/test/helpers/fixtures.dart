import 'package:kapson_hrms/core/models/common_models.dart';
import 'package:kapson_hrms/features/attendance/domain/attendance_models.dart';
import 'package:kapson_hrms/features/attendance/domain/attendance_repository.dart';
import 'package:kapson_hrms/features/home/domain/home_models.dart';
import 'package:kapson_hrms/features/home/domain/home_repository.dart';
import 'package:kapson_hrms/features/interviews/domain/interviews_repository.dart';
import 'package:kapson_hrms/features/leave/domain/leave_models.dart';
import 'package:kapson_hrms/features/leave/domain/leave_repository.dart';
import 'package:kapson_hrms/features/manage/domain/recruitment_repository.dart';
import 'package:kapson_hrms/features/menu/domain/self_service_repository.dart';
import 'package:kapson_hrms/features/notifications/domain/notification_models.dart';
import 'package:kapson_hrms/features/notifications/domain/notifications_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockHomeRepository extends Mock implements HomeRepository {}

class MockAttendanceRepository extends Mock implements AttendanceRepository {}

class MockLeaveRepository extends Mock implements LeaveRepository {}

class MockNotificationsRepository extends Mock implements NotificationsRepository {}

class MockSelfServiceRepository extends Mock implements SelfServiceRepository {}

class MockRecruitmentRepository extends Mock implements RecruitmentRepository {}

class MockInterviewsRepository extends Mock implements InterviewsRepository {}

const identity = IdentityCard(
  employeeId: 'e1',
  employeeNumber: 'EMP-001',
  displayName: 'Asha Rao',
  jobTitle: 'Store Manager',
  department: 'Operations',
  phone: '+91 98765 43210',
);

const kpis = [
  Kpi(key: 'present-days', title: 'Present Days', value: '18'),
  Kpi(key: 'leave-balance', title: 'Leave Balance', value: '3'),
  Kpi(key: 'pending-requests', title: 'Pending Requests', value: '1'),
  Kpi(key: 'performance', title: 'Performance', value: '—', unavailableReason: 'Not built yet'),
];

final interview = InterviewItem(
  id: 'i1',
  candidate: const PersonRef(id: 'c1', displayName: 'Rajesh Kumar'),
  jobTitle: 'Store Manager',
  round: 'Round 1 - Screening',
  startsAt: DateTime(2026, 11, 3, 10, 30),
  durationMinutes: 45,
  mode: 'In person',
  status: const StatusInfo(code: 'Scheduled', name: 'Scheduled', tone: 'info'),
);

final attendanceDays = [
  AttendanceDay(
    date: DateTime(2026, 11, 2),
    status: const StatusInfo(code: 'present', name: 'Present', tone: 'success'),
    badge: const StatusInfo(code: 'on-time', name: 'On Time', tone: 'success'),
    checkIn: const Duration(hours: 9, minutes: 15),
    checkOut: const Duration(hours: 18, minutes: 30),
    worked: const Duration(hours: 9, minutes: 15),
  ),
  AttendanceDay(
    date: DateTime(2026, 11, 1),
    status: const StatusInfo(code: 'half-day', name: 'Half Day', tone: 'warning'),
  ),
];

AttendanceMonth monthFor(int year, int month) => AttendanceMonth(
      year: year,
      month: month,
      monthName: 'November',
      workingDays: 20,
      kpis: const [
        Kpi(key: 'present-days', title: 'Present Days', value: '18'),
        Kpi(key: 'absent-days', title: 'Absent Days', value: '2'),
        Kpi(key: 'half-days', title: 'Half Days', value: '4'),
        Kpi(key: 'holidays', title: 'Holidays', value: '3'),
      ],
      days: attendanceDays,
    );

const balances = [
  LeaveBalance(typeCode: 'CL', typeName: 'Casual Leave', entitled: 12, used: 4, pending: 1, available: 7),
  LeaveBalance(typeCode: 'SL', typeName: 'Sick Leave', entitled: 6, used: 0, available: 6, tone: 'pink'),
];

final leaveRequests = [
  LeaveRequestItem(
    id: 'r1',
    typeCode: 'CL',
    typeName: 'Casual Leave',
    from: DateTime(2026, 11, 10),
    to: DateTime(2026, 11, 11),
    days: 2,
    status: const StatusInfo(code: 'Pending', name: 'Pending', tone: 'warning'),
    submittedAt: DateTime(2026, 11, 1),
  ),
];

final notifications = [
  NotificationItem(id: 'n1', title: 'Leave approved', category: 'Leave', preview: 'Your leave was approved.', occurredAt: DateTime(2026, 11, 1)),
  NotificationItem(id: 'n2', title: 'Punch recorded', category: 'Attendance', isRead: true, occurredAt: DateTime(2026, 10, 30)),
];
