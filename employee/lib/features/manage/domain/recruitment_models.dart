import 'package:equatable/equatable.dart';

import '../../../core/models/common_models.dart';

class JobItem extends Equatable {
  const JobItem({
    required this.id,
    required this.title,
    this.department = '',
    this.location = '',
    this.employmentType = '',
    this.workMode = '',
    this.status = 'Draft',
    this.isPublished = false,
    this.expiresOn,
    this.salaryRange,
    this.updatedAt,
  });

  final int id;
  final String title;
  final String department;
  final String location;
  final String employmentType;
  final String workMode;
  final String status;
  final bool isPublished;
  final DateTime? expiresOn;
  final String? salaryRange;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [id, title, department, location, employmentType, workMode, status, isPublished, expiresOn, salaryRange, updatedAt];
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
    final code = stage.code.toLowerCase();
    return !(code.contains('shortlist') || code.contains('reject') || code.contains('hired') || code.contains('withdrawn'));
  }

  @override
  List<Object?> get props => [id, candidate, jobId, jobTitle, stage, rating, appliedAt];
}

class RecruitmentDashboard extends Equatable {
  const RecruitmentDashboard({this.kpis = const [], this.pipelineCounts = const {}});

  final List<Kpi> kpis;
  final Map<String, int> pipelineCounts;

  @override
  List<Object?> get props => [kpis, pipelineCounts];
}

class JobsOverview extends Equatable {
  const JobsOverview({this.dashboard, this.jobs = const []});

  final RecruitmentDashboard? dashboard;
  final List<JobItem> jobs;

  @override
  List<Object?> get props => [dashboard, jobs];
}

enum ApplicationDecision {
  shortlist('shortlist', 'Shortlist'),
  reject('reject', 'Reject');

  const ApplicationDecision(this.key, this.label);

  final String key;
  final String label;
}
