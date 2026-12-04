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
      upcomingInterviews: json.objects('upcomingInterviews').map(InterviewItem.fromJson).toList(),
    );
  }

  @override
  Future<List<JobItem>> getJobs() async => (await _api.getPage('$_base/jobs', parseJob, query: {'pageSize': 50})).items;

  @override
  Future<JobDetail> getJob(int id) async {
    final json = await _api.getObject('$_base/jobs/$id');
    return JobDetail(
      job: parseJob(json),
      responsibilities: json.strings('responsibilities'),
      requirements: json.strings('requirements'),
      publishedAt: json.dateTime('publishedUtc'),
    );
  }

  @override
  Future<void> changeJobStatus(int id, String status, {String? comment}) =>
      _api.post('$_base/jobs/$id/status', body: {'status': status, 'comment': ?comment});

  @override
  Future<List<ApplicationItem>> getApplications({String? stage}) async =>
      (await _api.getPage('$_base/applications', parseApplication, query: {'pageSize': 50, 'stage': ?stage})).items;

  @override
  Future<ApplicationDetail> getApplication(String id) async {
    final json = await _api.getObject('$_base/applications/${Uri.encodeComponent(id)}');
    return ApplicationDetail(
      summary: parseApplication(json.object('summary')),
      source: json.string('source'),
      documentCount: json.list('documents').length,
      activity: json
          .objects('activity')
          .map((a) => ActivityEntry(
                summary: a.string('summary', a.string('action')),
                actor: a.objectOrNull('actor')?.stringOrNull('displayName'),
                at: a.dateTime('occurredUtc'),
              ))
          .toList(),
      rowVersion: json.stringOrNull('rowVersion'),
    );
  }

  @override
  Future<CandidateProfile> getCandidate(String candidateId) async {
    final json = await _api.getObject('$_base/candidates/${Uri.encodeComponent(candidateId)}');
    return CandidateProfile(
      email: json.stringOrNull('email'),
      phone: json.stringOrNull('phone'),
      skills: json.strings('skills'),
      experienceYears: json.numberOrNull('totalExperienceYears'),
    );
  }

  @override
  Future<void> decide(String applicationId, ApplicationDecision decision, String reason, {required String rowVersion}) =>
      _api.post('$_base/applications/${Uri.encodeComponent(applicationId)}/decision', body: {
        'decision': decision.key,
        'reason': reason,
        'notifyCandidate': false,
        'rowVersion': rowVersion,
      });

  @override
  Future<List<InterviewItem>> getInterviews({bool mineOnly = false, String? status}) async => (await _api.getPage(
        '$_base/interviews',
        InterviewItem.fromJson,
        query: {'pageSize': 50, if (mineOnly) 'assignedToMeOnly': true, 'status': ?status},
      ))
          .items;

  @override
  Future<InterviewDetail> getInterview(String id) async {
    final json = await _api.getObject('$_base/interviews/${Uri.encodeComponent(id)}');
    return InterviewDetail(
      summary: InterviewItem.fromJson(json.object('summary')),
      panel: json.objects('panel').map((p) => p.string('displayName')).where((n) => n.isNotEmpty).toList(),
      location: json.stringOrNull('location'),
      joinUrl: json.stringOrNull('joinUrl'),
    );
  }

  @override
  Future<void> scheduleInterview(InterviewInvite invite, {required String idempotencyKey}) => _api.post(
        '$_base/interviews',
        idempotencyKey: idempotencyKey,
        body: {
          'applicationId': invite.applicationId,
          'roundCode': invite.roundCode,
          'startUtc': invite.startsAt.toUtc().toIso8601String(),
          'durationMinutes': invite.durationMinutes,
          // The start is sent in UTC; the server shows it in the tenant's zone.
          'timeZoneId': 'UTC',
          'mode': invite.mode,
          'locationOrLink': ?invite.locationOrLink,
          'notifyCandidate': invite.notifyCandidate,
          'instructions': ?invite.instructions,
          'panelMemberIds': const <String>[],
        },
      );

  static JobItem parseJob(JsonReader json) => JobItem(
        id: json.integer('id'),
        title: json.string('title', 'Untitled job'),
        department: json.string('department'),
        location: json.string('location'),
        employmentType: json.string('employmentType'),
        workMode: json.string('workMode'),
        experience: json.string('experience'),
        summary: json.string('summary'),
        status: json.string('status', json.boolean('isPublished') ? 'Active' : 'Draft'),
        isPublished: json.boolean('isPublished'),
        expiresOn: json.date('expiresOn'),
        salaryRange: json.stringOrNull('salaryRange'),
        lastStatusUpdatedOn: json.date('lastStatusUpdatedOn'),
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
