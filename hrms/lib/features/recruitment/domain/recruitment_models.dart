import 'package:equatable/equatable.dart';

import '../../../core/models/common_models.dart';

/// HR dashboard (`RecruitmentDashboardDto`): server-computed tiles, pipeline counts and the
/// next interviews.
class RecruitmentDashboard extends Equatable {
  const RecruitmentDashboard({this.kpis = const [], this.pipelineCounts = const {}, this.upcomingInterviews = const []});

  final List<Kpi> kpis;
  final Map<String, int> pipelineCounts;
  final List<InterviewItem> upcomingInterviews;

  @override
  List<Object?> get props => [kpis, pipelineCounts, upcomingInterviews];
}

/// One row of an analytics bar list ("Store Manager — 3").
class CountRow extends Equatable {
  const CountRow(this.label, this.count);

  final String label;
  final int count;

  @override
  List<Object?> get props => [label, count];
}

/// Everything the Home tab shows.
class DashboardData extends Equatable {
  const DashboardData({required this.dashboard, this.byJobTitle});

  final RecruitmentDashboard dashboard;

  /// Applicants per job title; `null` when the applications list could not be read.
  final List<CountRow>? byJobTitle;

  /// Pipeline stages, largest first.
  List<CountRow> get byStage =>
      [for (final e in dashboard.pipelineCounts.entries) CountRow(e.key, e.value)]..sort((a, b) => b.count.compareTo(a.count));

  @override
  List<Object?> get props => [dashboard, byJobTitle];
}

class JobItem extends Equatable {
  const JobItem({
    required this.id,
    required this.title,
    this.department = '',
    this.location = '',
    this.employmentType = '',
    this.workMode = '',
    this.experience = '',
    this.summary = '',
    this.status = 'Draft',
    this.isPublished = false,
    this.expiresOn,
    this.salaryRange,
    this.lastStatusUpdatedOn,
    this.updatedAt,
  });

  final int id;
  final String title;
  final String department;
  final String location;
  final String employmentType;
  final String workMode;
  final String experience;
  final String summary;

  /// Draft · Active · Inactive · Expired.
  final String status;
  final bool isPublished;
  final DateTime? expiresOn;
  final String? salaryRange;
  final DateTime? lastStatusUpdatedOn;
  final DateTime? updatedAt;

  bool get isActive => status.toLowerCase() == 'active';

  @override
  List<Object?> get props => [id, title, department, location, employmentType, workMode, experience, summary, status, isPublished, expiresOn, salaryRange, lastStatusUpdatedOn, updatedAt];
}

class JobDetail extends Equatable {
  const JobDetail({required this.job, this.responsibilities = const [], this.requirements = const [], this.publishedAt});

  final JobItem job;
  final List<String> responsibilities;
  final List<String> requirements;
  final DateTime? publishedAt;

  @override
  List<Object?> get props => [job, responsibilities, requirements, publishedAt];
}

class ApplicationItem extends Equatable {
  const ApplicationItem({
    required this.id,
    required this.candidate,
    required this.jobTitle,
    required this.stage,
    this.jobId = 0,
    this.rating,
    this.appliedAt,
  });

  final String id;
  final PersonRef candidate;
  final int jobId;
  final String jobTitle;
  final StatusInfo stage;
  final double? rating;
  final DateTime? appliedAt;

  /// Shortlist / reject only make sense before a decision.
  bool get isUndecided {
    final code = '${stage.code} ${stage.name}'.toLowerCase();
    return !(code.contains('shortlist') || code.contains('reject') || code.contains('hired') || code.contains('withdrawn'));
  }

  @override
  List<Object?> get props => [id, candidate, jobId, jobTitle, stage, rating, appliedAt];
}

class ActivityEntry extends Equatable {
  const ActivityEntry({required this.summary, this.actor, this.at});

  final String summary;
  final String? actor;
  final DateTime? at;

  @override
  List<Object?> get props => [summary, actor, at];
}

class ApplicationDetail extends Equatable {
  const ApplicationDetail({
    required this.summary,
    this.source = '',
    this.documentCount = 0,
    this.activity = const [],
    this.rowVersion,
  });

  final ApplicationItem summary;
  final String source;
  final int documentCount;
  final List<ActivityEntry> activity;

  /// Required by the decision endpoint so a stale decision conflicts instead of overwriting.
  final String? rowVersion;

  @override
  List<Object?> get props => [summary, source, documentCount, activity, rowVersion];
}

/// The candidate behind an application (`CandidateProfileDto`). Fields the caller may not
/// see come back empty from the server.
class CandidateProfile extends Equatable {
  const CandidateProfile({this.email, this.phone, this.skills = const [], this.experienceYears});

  final String? email;
  final String? phone;
  final List<String> skills;
  final double? experienceYears;

  @override
  List<Object?> get props => [email, phone, skills, experienceYears];
}

class InterviewDetail extends Equatable {
  const InterviewDetail({required this.summary, this.panel = const [], this.location, this.joinUrl});

  final InterviewItem summary;
  final List<String> panel;
  final String? location;
  final String? joinUrl;

  @override
  List<Object?> get props => [summary, panel, location, joinUrl];
}

enum ApplicationDecision {
  shortlist('shortlist', 'Shortlist'),
  reject('reject', 'Reject');

  const ApplicationDecision(this.key, this.label);

  final String key;
  final String label;
}

/// "Invite Interview" (`ScheduleInterviewRequest`).
class InterviewInvite extends Equatable {
  const InterviewInvite({
    required this.applicationId,
    required this.roundCode,
    required this.startsAt,
    this.durationMinutes = 60,
    this.mode = 'Online',
    this.locationOrLink,
    this.notifyCandidate = true,
    this.instructions,
  });

  final String applicationId;
  final String roundCode;
  final DateTime startsAt;
  final int durationMinutes;

  /// `Online` or `InPerson`.
  final String mode;
  final String? locationOrLink;
  final bool notifyCandidate;
  final String? instructions;

  @override
  List<Object?> get props => [applicationId, roundCode, startsAt, durationMinutes, mode, locationOrLink, notifyCandidate, instructions];
}

/// Applicant list filters (reference 06: All · Shortlisted · Rejected · Pending).
enum ApplicantFilter {
  all('All'),
  shortlisted('Shortlisted'),
  rejected('Rejected'),
  pending('Pending');

  const ApplicantFilter(this.label);

  final String label;

  bool matches(ApplicationItem a) {
    final s = '${a.stage.code} ${a.stage.name}'.toLowerCase();
    return switch (this) {
      ApplicantFilter.all => true,
      ApplicantFilter.shortlisted => s.contains('shortlist'),
      ApplicantFilter.rejected => s.contains('reject'),
      ApplicantFilter.pending => !s.contains('shortlist') && !s.contains('reject') && !s.contains('hired') && !s.contains('withdrawn'),
    };
  }
}
