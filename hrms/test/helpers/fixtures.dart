import 'package:kapson_hr/core/models/common_models.dart';
import 'package:kapson_hr/features/notifications/domain/notification_models.dart';
import 'package:kapson_hr/features/notifications/domain/notifications_repository.dart';
import 'package:kapson_hr/features/recruitment/domain/recruitment_models.dart';
import 'package:kapson_hr/features/recruitment/domain/recruitment_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockRecruitmentRepository extends Mock implements RecruitmentRepository {}

class MockNotificationsRepository extends Mock implements NotificationsRepository {}

final now = DateTime(2026, 11, 4, 12);

InterviewItem interviewAt(String id, DateTime? at, {String name = 'Rajesh Kumar', String status = 'Scheduled'}) => InterviewItem(
      id: id,
      candidate: PersonRef(id: 'c-$id', displayName: name),
      jobTitle: 'Store Manager',
      round: 'Round 1 - Screening',
      startsAt: at,
      durationMinutes: 45,
      mode: 'Online',
      status: StatusInfo(code: status, name: status, tone: 'info'),
    );

final interviews = [
  interviewAt('1', DateTime(2026, 11, 3, 10, 30)),
  interviewAt('2', DateTime(2026, 11, 6, 14), name: 'Amit Patel'),
];

const dashboard = RecruitmentDashboard(
  kpis: [
    Kpi(key: 'total-jobs', title: 'Total Jobs', value: '3'),
    Kpi(key: 'active-jobs', title: 'Active Jobs', value: '7'),
    Kpi(key: 'total-applicants', title: 'Total Applicants', value: '10'),
  ],
  pipelineCounts: {'Applied': 6, 'Shortlisted': 3, 'Rejected': 1},
);

final jobs = [
  JobItem(
    id: 1,
    title: 'Storage Manager',
    department: 'Retail',
    location: 'Chandigarh, Mohali',
    employmentType: 'Full-time',
    experience: '5-8 years',
    status: 'Draft',
    expiresOn: DateTime(2026, 2, 15),
    salaryRange: '₹8,00,000 - ₹11,00,000 p.a.',
    lastStatusUpdatedOn: DateTime(2026, 2, 5),
  ),
  JobItem(id: 2, title: 'Financial Analyst', department: 'Finance & Operations', location: 'Mohali', status: 'Active'),
  JobItem(id: 3, title: 'Human Resources Executive', department: 'HR & Administration', status: 'Inactive'),
  JobItem(id: 4, title: 'E-Commerce Manager', department: 'E-Commerce', status: 'Expired'),
];

ApplicationItem application(String id, String name, String job, String stage, {double? rating}) => ApplicationItem(
      id: id,
      candidate: PersonRef(id: 'cand-$id', displayName: name),
      jobTitle: job,
      stage: StatusInfo(code: stage, name: stage),
      rating: rating,
      appliedAt: DateTime(2026, 10, 19),
    );

final applications = [
  application('1', 'Rajesh Kumar', 'Store Manager', 'Shortlisted', rating: 4.5),
  application('2', 'Priya Gupta', 'Store Engineer', 'Pending Review', rating: 4),
  application('3', 'Neha Singh', 'HR Coordinator', 'Rejected', rating: 2.2),
  application('4', 'Amit Patel', 'Store Manager', 'Applied'),
];

final notifications = [
  NotificationItem(id: 'n1', title: 'New application', category: 'Recruitment', preview: 'Priya applied for Store Engineer.', occurredAt: DateTime(2026, 11, 1)),
  NotificationItem(id: 'n2', title: 'Interview tomorrow', category: 'Interview', isRead: true, occurredAt: DateTime(2026, 10, 30)),
];
