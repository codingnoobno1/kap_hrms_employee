import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/error/app_exception.dart';
import '../../domain/recruitment_models.dart';
import '../../domain/recruitment_repository.dart';

/// Manage → Jobs, with the dashboard tiles when they load.
class JobsCubit extends LoadCubit<JobsOverview> {
  JobsCubit(this._repository);

  final RecruitmentRepository _repository;

  @override
  Future<JobsOverview> fetch() async {
    final dashboard = optional(_repository.getDashboard);
    final jobs = await _repository.getJobs();
    return JobsOverview(dashboard: await dashboard, jobs: jobs);
  }
}

/// Manage → Applicants (all stages) or Shortlisted.
class ApplicationsCubit extends LoadCubit<List<ApplicationItem>> {
  ApplicationsCubit(this._repository, {this.stage});

  final RecruitmentRepository _repository;
  final String? stage;

  @override
  Future<List<ApplicationItem>> fetch() => _repository.getApplications(stage: stage);

  Future<AppException?> decide(ApplicationItem application, ApplicationDecision decision, String reason) async {
    if (reason.trim().isEmpty) return const ValidationException('Add a reason.');
    try {
      await _repository.decide(application.id, decision, reason.trim());
      await refresh();
      return null;
    } on AppException catch (error) {
      return error;
    }
  }
}
