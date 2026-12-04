import '../../../core/bloc/load_cubit.dart';
import '../../../core/error/app_exception.dart';
import '../../recruitment/domain/recruitment_models.dart';
import '../../recruitment/domain/recruitment_repository.dart';

/// Manage → Jobs.
class JobsCubit extends LoadCubit<List<JobItem>> {
  JobsCubit(this._repository);

  final RecruitmentRepository _repository;

  @override
  Future<List<JobItem>> fetch() => _repository.getJobs();

  /// Activates or deactivates a job, then reloads the list. Returns the error to show.
  Future<AppException?> changeStatus(JobItem job, String status) async {
    try {
      await _repository.changeJobStatus(job.id, status);
      await refresh();
      return null;
    } on AppException catch (error) {
      return error;
    }
  }
}

/// The job details sheet (reference 03).
class JobDetailCubit extends LoadCubit<JobDetail> {
  JobDetailCubit(this._repository, this.jobId);

  final RecruitmentRepository _repository;
  final int jobId;

  @override
  Future<JobDetail> fetch() => _repository.getJob(jobId);
}
