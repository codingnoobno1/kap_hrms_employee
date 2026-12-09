import 'package:equatable/equatable.dart';

import '../../../core/models/common_models.dart';

class JobItem extends Equatable {
  const JobItem({
    required this.id,
    required this.title,
    this.slug = '',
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
  final String slug;
  final String title;
  final String department;
  final String location;
  final String employmentType;
  final String workMode;
  final String experience;
  final String summary;
  final String status;
  final bool isPublished;
  final DateTime? expiresOn;
  final String? salaryRange;
  final DateTime? lastStatusUpdatedOn;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [
        id,
        slug,
        title,
        department,
        location,
        employmentType,
        workMode,
        experience,
        summary,
        status,
        isPublished,
        expiresOn,
        salaryRange,
        lastStatusUpdatedOn,
        updatedAt,
      ];
}

class JobDetail extends Equatable {
  const JobDetail({
    required this.job,
    this.responsibilities = const [],
    this.requirements = const [],
    this.publishedAt,
  });

  final JobItem job;
  final List<String> responsibilities;
  final List<String> requirements;
  final DateTime? publishedAt;

  @override
  List<Object?> get props => [job, responsibilities, requirements, publishedAt];
}

class CreateJobInput extends Equatable {
  const CreateJobInput({
    required this.title,
    required this.department,
    required this.location,
    required this.employmentType,
    this.workMode = 'On-site',
    this.experience = '',
    this.salaryRange = '',
    this.summary = '',
    this.responsibilities = const [],
    this.requirements = const [],
    this.skills = const [],
    this.closesOn,
    this.status = 'Active',
  });

  final String title;
  final String department;
  final String location;
  final String employmentType;
  final String workMode;
  final String experience;
  final String salaryRange;
  final String summary;
  final List<String> responsibilities;
  final List<String> requirements;
  final List<String> skills;
  final DateTime? closesOn;
  final String status;

  @override
  List<Object?> get props => [
        title,
        department,
        location,
        employmentType,
        workMode,
        experience,
        salaryRange,
        summary,
        responsibilities,
        requirements,
        skills,
        closesOn,
        status,
      ];
}

class CreateJobResult extends Equatable {
  const CreateJobResult({
    required this.id,
    required this.status,
    this.slug = '',
    this.isPublished = false,
    this.message,
  });

  final String id;
  final String status;
  final String slug;
  final bool isPublished;
  final String? message;

  @override
  List<Object?> get props => [id, status, slug, isPublished, message];
}

class ApplicationItem extends Equatable {
  const ApplicationItem({
    required this.id,
    required this.candidate,
    required this.jobTitle,
    required this.stage,
    this.jobId = 0,
    this.department = '',
    this.email = '',
    this.phone = '',
    this.rating,
    this.appliedAt,
  });

  final String id;
  final PersonRef candidate;
  final int jobId;
  final String jobTitle;
  final String department;
  final String email;
  final String phone;
  final StatusInfo stage;
  final double? rating;
  final DateTime? appliedAt;

  /// Shortlist / reject only make sense before a terminal decision.
  bool get isUndecided {
    final code = stage.code.toLowerCase();
    return !(code.contains('shortlist') ||
        code.contains('reject') ||
        code.contains('hired') ||
        code.contains('withdrawn') ||
        code.contains('onboard'));
  }

  bool get isShortlisted {
    final code = stage.code.toLowerCase();
    return code.contains('shortlist') || code.contains('interview') || code.contains('offer') || code.contains('onboard');
  }

  bool get isRejected => stage.code.toLowerCase().contains('reject');

  @override
  List<Object?> get props => [id, candidate, jobId, jobTitle, department, email, phone, stage, rating, appliedAt];
}

class ApplicationDocumentItem extends Equatable {
  const ApplicationDocumentItem({
    required this.id,
    required this.categoryCode,
    required this.fileName,
    this.contentType = '',
    this.sizeBytes = 0,
    this.scanState = '',
    this.isDownloadable = true,
  });

  final String id;
  final String categoryCode;
  final String fileName;
  final String contentType;
  final int sizeBytes;
  final String scanState;
  final bool isDownloadable;

  @override
  List<Object?> get props => [id, categoryCode, fileName, contentType, sizeBytes, scanState, isDownloadable];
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
    this.currentLocation,
    this.totalExperienceYears,
    this.noticePeriodDays,
    this.expectedCtc,
    this.documents = const [],
    this.activity = const [],
    this.rowVersion,
  });

  final ApplicationItem summary;
  final String? currentLocation;
  final double? totalExperienceYears;
  final int? noticePeriodDays;
  final double? expectedCtc;
  final List<ApplicationDocumentItem> documents;
  final List<ActivityEntry> activity;
  final String? rowVersion;

  @override
  List<Object?> get props => [
        summary,
        currentLocation,
        totalExperienceYears,
        noticePeriodDays,
        expectedCtc,
        documents,
        activity,
        rowVersion,
      ];
}

/// Temporary onboarding credentials issued when HR shortlists/approves an applicant.
class OnboardingCredentials extends Equatable {
  const OnboardingCredentials({
    required this.candidateName,
    required this.loginId,
    required this.email,
    required this.temporaryPassword,
    required this.downloadUrl,
    this.onboardingId,
    this.emailSent = false,
    this.emailFailure,
    this.phone,
    this.smsSent = false,
    this.smsFailure,
  });

  final String candidateName;
  final String loginId;
  final String email;
  final String temporaryPassword;
  final String downloadUrl;
  final String? onboardingId;
  final bool emailSent;
  final String? emailFailure;
  final String? phone;
  final bool smsSent;
  final String? smsFailure;

  @override
  List<Object?> get props => [
        candidateName,
        loginId,
        email,
        temporaryPassword,
        downloadUrl,
        onboardingId,
        emailSent,
        emailFailure,
        phone,
        smsSent,
        smsFailure,
      ];
}

class DecisionResult extends Equatable {
  const DecisionResult({
    required this.status,
    this.message,
    this.credentials,
  });

  final String status;
  final String? message;
  final OnboardingCredentials? credentials;

  @override
  List<Object?> get props => [status, message, credentials];
}

class CountRow extends Equatable {
  const CountRow(this.label, this.count);

  final String label;
  final int count;

  @override
  List<Object?> get props => [label, count];
}

class RecruitmentDashboard extends Equatable {
  const RecruitmentDashboard({
    this.kpis = const [],
    this.pipelineCounts = const {},
    this.upcomingInterviews = const [],
    this.byJobTitle = const [],
    this.byStage = const [],
  });

  final List<Kpi> kpis;
  final Map<String, int> pipelineCounts;
  final List<InterviewItem> upcomingInterviews;
  final List<CountRow> byJobTitle;
  final List<CountRow> byStage;

  @override
  List<Object?> get props => [kpis, pipelineCounts, upcomingInterviews, byJobTitle, byStage];
}

class JobsOverview extends Equatable {
  const JobsOverview({this.dashboard, this.jobs = const []});

  final RecruitmentDashboard? dashboard;
  final List<JobItem> jobs;

  @override
  List<Object?> get props => [dashboard, jobs];
}

class EmployeeMasterOption extends Equatable {
  const EmployeeMasterOption({
    required this.id,
    required this.employeeNumber,
    required this.displayName,
    this.jobTitle = '',
    this.department = '',
    this.email = '',
    this.phone = '',
  });

  final String id;
  final String employeeNumber;
  final String displayName;
  final String jobTitle;
  final String department;
  final String email;
  final String phone;

  String get subtitle {
    final parts = [
      if (employeeNumber.isNotEmpty) employeeNumber,
      if (jobTitle.isNotEmpty) jobTitle,
      if (department.isNotEmpty) department,
    ];
    return parts.join(' · ');
  }

  @override
  List<Object?> get props => [id, employeeNumber, displayName, jobTitle, department, email, phone];
}

class InterviewInvite extends Equatable {
  const InterviewInvite({
    required this.applicationId,
    required this.roundCode,
    required this.startsAt,
    required this.durationMinutes,
    required this.mode,
    this.locationOrLink,
    this.notifyCandidate = true,
    this.ccInterviewers = true,
    this.panelMemberIds = const [],
    this.instructions,
  });

  final String applicationId;
  final String roundCode;
  final DateTime startsAt;
  final int durationMinutes;
  final String mode;
  final String? locationOrLink;
  final bool notifyCandidate;
  final bool ccInterviewers;
  final List<String> panelMemberIds;
  final String? instructions;

  @override
  List<Object?> get props => [
        applicationId,
        roundCode,
        startsAt,
        durationMinutes,
        mode,
        locationOrLink,
        notifyCandidate,
        ccInterviewers,
        panelMemberIds,
        instructions,
      ];
}

enum ApplicationDecision {
  shortlist('shortlist', 'Shortlist'),
  accept('approve', 'Accept & Send App'),
  reject('reject', 'Reject');

  const ApplicationDecision(this.key, this.label);

  final String key;
  final String label;
}
