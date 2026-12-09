import 'recruitment_models.dart';

abstract class RecruitmentRepository {
  /// Builds the live Admin Home Dashboard (KPI tiles, upcoming interviews, job-title & stage analytics).
  Future<RecruitmentDashboard> getDashboard();

  /// `GET recruitment/jobs?pageSize=50`
  Future<List<JobItem>> getJobs();

  /// `GET recruitment/jobs/{id}`
  Future<JobDetail> getJob(int id);

  /// `POST recruitment/jobs/draft` — creates and (when Active) publishes a job opening to Careers.
  Future<CreateJobResult> createJob(CreateJobInput input);

  /// `POST recruitment/jobs/{id}/status` — toggles Active / Inactive status.
  Future<void> changeJobStatus(int id, String status, {String? comment});

  /// `GET recruitment/applications?pageSize=50&stage=`
  Future<List<ApplicationItem>> getApplications({String? stage});

  /// `GET recruitment/applications/{id}`
  Future<ApplicationDetail> getApplication(String id);

  /// `POST recruitment/applications/{id}/decision`
  /// Persists structured feedback into `recruitment.ApplicationFeedbackRecords` and, on accept/approve,
  /// creates a formal `recruitment.OnboardingOffers` row + onboarding credentials.
  Future<DecisionResult> decide(
    String applicationId,
    ApplicationDecision decision,
    String reason, {
    Map<String, dynamic>? structuredFields,
  });

  /// `POST recruitment/interviews`
  Future<void> scheduleInterview(InterviewInvite invite, {String? idempotencyKey});

  /// `GET employees?pageSize=100` — Employee Master list for HR Manager & Interviewing Panel pickers.
  Future<List<EmployeeMasterOption>> getEmployeeMaster();
}
