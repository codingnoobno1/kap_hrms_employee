import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/recruitment_models.dart';
import '../../domain/recruitment_repository.dart';

/// Admin Home Dashboard: 3 KPI tiles, Interview Schedule, and Applicants Analytics.
class HrDashboardCubit extends LoadCubit<RecruitmentDashboard> {
  HrDashboardCubit(this._repository);

  final RecruitmentRepository _repository;

  @override
  Future<RecruitmentDashboard> fetch() => _repository.getDashboard();
}

/// Manage -> Jobs.
class JobsCubit extends LoadCubit<JobsOverview> {
  JobsCubit(this._repository);

  final RecruitmentRepository _repository;

  @override
  Future<JobsOverview> fetch() async {
    final dashboard = optional(_repository.getDashboard);
    final jobs = await _repository.getJobs();
    return JobsOverview(dashboard: await dashboard, jobs: jobs);
  }

  Future<AppException?> changeStatus(JobItem job, String targetStatus) async {
    try {
      await _repository.changeJobStatus(job.id, targetStatus);
      await refresh();
      return null;
    } on AppException catch (error) {
      return error;
    }
  }
}

/// View Job Details sheet.
class JobDetailCubit extends LoadCubit<JobDetail> {
  JobDetailCubit(this._repository, this.jobId);

  final RecruitmentRepository _repository;
  final int jobId;

  @override
  Future<JobDetail> fetch() => _repository.getJob(jobId);
}

/// Manage -> Applicants (all stages) or Shortlisted.
class ApplicationsCubit extends LoadCubit<List<ApplicationItem>> {
  ApplicationsCubit(this._repository, {this.stage});

  final RecruitmentRepository _repository;
  final String? stage;

  @override
  Future<List<ApplicationItem>> fetch() => _repository.getApplications(stage: stage);

  Future<({DecisionResult? result, AppException? error})> decide(
    ApplicationItem application,
    ApplicationDecision decision,
    String reason,
  ) async {
    if (decision == ApplicationDecision.reject && reason.trim().isEmpty) {
      return (result: null, error: const ValidationException('Add a reason when rejecting an applicant.'));
    }
    try {
      final result = await _repository.decide(application.id, decision, reason.trim());
      await refresh();
      return (result: result, error: null);
    } on AppException catch (error) {
      return (result: null, error: error);
    }
  }
}

/// Full Application Details sheet.
class ApplicantDetailCubit extends LoadCubit<ApplicationDetail> {
  ApplicantDetailCubit(this._repository, this.applicationId);

  final RecruitmentRepository _repository;
  final String applicationId;

  @override
  Future<ApplicationDetail> fetch() => _repository.getApplication(applicationId);

  Future<({DecisionResult? result, AppException? error})> decide(
    ApplicationDecision decision,
    String reason,
  ) async {
    if (decision == ApplicationDecision.reject && reason.trim().isEmpty) {
      return (result: null, error: const ValidationException('Add a reason when rejecting an applicant.'));
    }
    try {
      final result = await _repository.decide(applicationId, decision, reason.trim());
      await refresh();
      return (result: result, error: null);
    } on AppException catch (error) {
      return (result: null, error: error);
    }
  }
}

enum InviteStatus { idle, submitting, sent, failure }

class InviteState extends Equatable {
  const InviteState({this.status = InviteStatus.idle, this.message, this.errors = const []});

  final InviteStatus status;
  final String? message;
  final List<String> errors;

  @override
  List<Object?> get props => [status, message, errors];
}

class InviteInterviewCubit extends Cubit<InviteState> {
  InviteInterviewCubit(this._repository) : super(const InviteState());

  final RecruitmentRepository _repository;
  String? _idempotencyKey;

  Future<void> send(InterviewInvite invite) async {
    if (state.status == InviteStatus.submitting) return;
    if (invite.roundCode.trim().isEmpty) {
      emit(const InviteState(status: InviteStatus.failure, message: 'Enter an interview round name.'));
      return;
    }
    _idempotencyKey ??= ApiClient.newIdempotencyKey();
    emit(const InviteState(status: InviteStatus.submitting));
    try {
      await _repository.scheduleInterview(invite, idempotencyKey: _idempotencyKey);
      _idempotencyKey = null;
      emit(const InviteState(status: InviteStatus.sent, message: 'Interview scheduled.'));
    } on ApiException catch (e) {
      emit(InviteState(status: InviteStatus.failure, message: e.message, errors: e.errors));
    } on AppException catch (e) {
      emit(InviteState(status: InviteStatus.failure, message: e.message));
    } on Object {
      emit(const InviteState(status: InviteStatus.failure, message: 'Could not schedule the interview right now.'));
    }
  }
}
