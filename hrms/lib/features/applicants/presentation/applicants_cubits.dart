import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/load_cubit.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/network/api_client.dart';
import '../../recruitment/domain/recruitment_models.dart';
import '../../recruitment/domain/recruitment_repository.dart';

/// The applicant list. [stage] narrows it on the server (Manage → Shortlisted).
class ApplicantsCubit extends LoadCubit<List<ApplicationItem>> {
  ApplicantsCubit(this._repository, {this.stage});

  final RecruitmentRepository _repository;
  final String? stage;

  @override
  Future<List<ApplicationItem>> fetch() => _repository.getApplications(stage: stage);
}

final class ApplicantQuery extends Equatable {
  const ApplicantQuery({this.filter = ApplicantFilter.all, this.text = ''});

  final ApplicantFilter filter;
  final String text;

  /// Applies the chip and the search box (name, job title or stage).
  List<ApplicationItem> apply(List<ApplicationItem> items) {
    final q = text.trim().toLowerCase();
    return items.where((a) {
      if (!filter.matches(a)) return false;
      if (q.isEmpty) return true;
      return '${a.candidate.displayName} ${a.jobTitle} ${a.stage.name}'.toLowerCase().contains(q);
    }).toList();
  }

  @override
  List<Object?> get props => [filter, text];
}

/// Search text and filter chip on the applicant list.
class ApplicantQueryCubit extends Cubit<ApplicantQuery> {
  ApplicantQueryCubit([ApplicantFilter initial = ApplicantFilter.all]) : super(ApplicantQuery(filter: initial));

  void setFilter(ApplicantFilter filter) => emit(ApplicantQuery(filter: filter, text: state.text));

  void setText(String text) => emit(ApplicantQuery(filter: state.filter, text: text));
}

class ApplicantDetailData extends Equatable {
  const ApplicantDetailData({required this.detail, this.candidate});

  final ApplicationDetail detail;

  /// `null` when the candidate profile could not be read (no access, offline).
  final CandidateProfile? candidate;

  @override
  List<Object?> get props => [detail, candidate];
}

/// "Full Application Details" (reference 07), with shortlist / reject.
class ApplicantDetailCubit extends LoadCubit<ApplicantDetailData> {
  ApplicantDetailCubit(this._repository, this.applicationId);

  final RecruitmentRepository _repository;
  final String applicationId;

  @override
  Future<ApplicantDetailData> fetch() async {
    final detail = await _repository.getApplication(applicationId);
    final candidateId = detail.summary.candidate.id;
    final candidate = candidateId.isEmpty ? null : await optional(() => _repository.getCandidate(candidateId));
    return ApplicantDetailData(detail: detail, candidate: candidate);
  }

  Future<AppException?> decide(ApplicationDecision decision, String reason) async {
    if (reason.trim().isEmpty) return const ValidationException('Add a reason.');
    final rowVersion = state.data?.detail.rowVersion;
    if (rowVersion == null || rowVersion.isEmpty) {
      return const ConflictException('This application cannot be updated right now. Reload and try again.');
    }
    try {
      await _repository.decide(applicationId, decision, reason.trim(), rowVersion: rowVersion);
      await refresh();
      return null;
    } on AppException catch (error) {
      return error;
    }
  }
}

enum InviteStatus { idle, submitting, sent, failure }

final class InviteState extends Equatable {
  const InviteState({this.status = InviteStatus.idle, this.message, this.errors = const []});

  final InviteStatus status;
  final String? message;
  final List<String> errors;

  @override
  List<Object?> get props => [status, message, errors];
}

/// "Invite Interview": schedules an interview for one application.
class InviteInterviewCubit extends Cubit<InviteState> {
  InviteInterviewCubit(this._repository) : super(const InviteState());

  final RecruitmentRepository _repository;

  /// One key per filled-in form, reused on retry so a dropped connection cannot book twice.
  String? _key;
  InterviewInvite? _keyFor;

  Future<void> send(InterviewInvite invite) async {
    if (state.status == InviteStatus.submitting) return;
    if (invite.roundCode.trim().isEmpty) {
      emit(const InviteState(status: InviteStatus.failure, message: 'Name the round, for example "Round 1 - Screening".'));
      return;
    }
    if (invite.mode == 'InPerson' && (invite.locationOrLink ?? '').trim().isEmpty) {
      emit(const InviteState(status: InviteStatus.failure, message: 'Add where the interview takes place.'));
      return;
    }
    if (_keyFor != invite) {
      _keyFor = invite;
      _key = ApiClient.newIdempotencyKey();
    }

    emit(const InviteState(status: InviteStatus.submitting));
    try {
      await _repository.scheduleInterview(invite, idempotencyKey: _key!);
      emit(const InviteState(status: InviteStatus.sent, message: 'Interview scheduled.'));
    } on AppException catch (error) {
      emit(InviteState(
        status: InviteStatus.failure,
        message: error.message,
        errors: error is ApiException ? error.errors : const [],
      ));
    }
  }
}
