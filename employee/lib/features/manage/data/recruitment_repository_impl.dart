import '../../../core/error/app_exception.dart';
import '../../../core/json/json_reader.dart';
import '../../../core/models/common_models.dart';
import '../../../core/network/api_client.dart';
import '../domain/recruitment_models.dart';
import '../domain/recruitment_repository.dart';

class RecruitmentRepositoryImpl implements RecruitmentRepository {
  RecruitmentRepositoryImpl(this._api);

  static const _base = 'api/mobile/v1/recruitment';

  final ApiClient _api;

  @override
  Future<RecruitmentDashboard> getDashboard() async {
    final json = await _api.getObject('$_base/dashboard');
    return RecruitmentDashboard(
      kpis: json.objects('kpis').map(Kpi.fromJson).toList(),
      pipelineCounts: json.intMap('pipelineCounts'),
    );
  }

  @override
  Future<List<JobItem>> getJobs() async {
    final page = await _api.getPage('$_base/jobs', parseJob, query: {'pageSize': 50});
    return page.items;
  }

  @override
  Future<List<ApplicationItem>> getApplications({String? stage}) async {
    final page = await _api.getPage(
      '$_base/applications',
      parseApplication,
      query: {'pageSize': 50, 'stage': ?stage},
    );
    return page.items;
  }

  @override
  Future<void> decide(String applicationId, ApplicationDecision decision, String reason) async {
    final id = Uri.encodeComponent(applicationId);
    final detail = await _api.getObject('$_base/applications/$id');
    final rowVersion = detail.stringOrNull('rowVersion');
    if (rowVersion == null || rowVersion.isEmpty) {
      throw const ConflictException('This application cannot be updated right now. Reload and try again.');
    }
    await _api.post('$_base/applications/$id/decision', body: {
      'decision': decision.key,
      'reason': reason,
      'notifyCandidate': false,
      'rowVersion': rowVersion,
    });
  }

  static JobItem parseJob(JsonReader json) => JobItem(
        id: json.integer('id'),
        title: json.string('title', 'Untitled job'),
        department: json.string('department'),
        location: json.string('location'),
        employmentType: json.string('employmentType'),
        workMode: json.string('workMode'),
        status: json.string('status', json.boolean('isPublished') ? 'Published' : 'Draft'),
        isPublished: json.boolean('isPublished'),
        expiresOn: json.date('expiresOn'),
        salaryRange: json.stringOrNull('salaryRange'),
        updatedAt: json.dateTime('updatedUtc'),
      );

  static ApplicationItem parseApplication(JsonReader json) => ApplicationItem(
        id: json.string('id'),
        candidate: PersonRef.fromJson(json.object('candidate')),
        jobId: json.integer('jobId'),
        jobTitle: json.string('jobTitle'),
        stage: StatusInfo.fromJson(json.object('stage')),
        rating: json.numberOrNull('rating'),
        appliedAt: json.dateTime('appliedUtc'),
      );
}
