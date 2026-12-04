import 'recruitment_models.dart';

abstract class RecruitmentRepository {
  /// `GET recruitment/dashboard`
  Future<RecruitmentDashboard> getDashboard();

  /// `GET recruitment/jobs?pageSize=50`
  Future<List<JobItem>> getJobs();

  /// `GET recruitment/applications?pageSize=50&stage=`
  Future<List<ApplicationItem>> getApplications({String? stage});

  /// `GET recruitment/applications/{id}` for its row version, then
  /// `POST recruitment/applications/{id}/decision`.
  Future<void> decide(String applicationId, ApplicationDecision decision, String reason);
}
