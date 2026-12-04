import '../../../core/models/common_models.dart';
import 'recruitment_models.dart';

/// `api/mobile/v1/recruitment/*`. Methods throw `AppException` subclasses on failure.
abstract class RecruitmentRepository {
  /// `GET recruitment/dashboard`
  Future<RecruitmentDashboard> getDashboard();

  /// `GET recruitment/jobs?pageSize=50`
  Future<List<JobItem>> getJobs();

  /// `GET recruitment/jobs/{id}`
  Future<JobDetail> getJob(int id);

  /// `POST recruitment/jobs/{id}/status` — `Active` or `Inactive`.
  Future<void> changeJobStatus(int id, String status, {String? comment});

  /// `GET recruitment/applications?pageSize=50&stage=`
  Future<List<ApplicationItem>> getApplications({String? stage});

  /// `GET recruitment/applications/{id}`
  Future<ApplicationDetail> getApplication(String id);

  /// `GET recruitment/candidates/{candidateId}`
  Future<CandidateProfile> getCandidate(String candidateId);

  /// `POST recruitment/applications/{id}/decision`, with the detail's row version.
  Future<void> decide(String applicationId, ApplicationDecision decision, String reason, {required String rowVersion});

  /// `GET recruitment/interviews?pageSize=50&assignedToMeOnly=&status=`
  Future<List<InterviewItem>> getInterviews({bool mineOnly = false, String? status});

  /// `GET recruitment/interviews/{id}`
  Future<InterviewDetail> getInterview(String id);

  /// `POST recruitment/interviews`
  Future<void> scheduleInterview(InterviewInvite invite, {required String idempotencyKey});
}
