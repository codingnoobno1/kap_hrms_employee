import 'package:intl/intl.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/models/common_models.dart';
import '../../../core/network/api_client.dart';
import '../domain/recruitment_models.dart';
import '../domain/recruitment_repository.dart';

class RecruitmentRepositoryImpl implements RecruitmentRepository {
  RecruitmentRepositoryImpl(this._api);

  static const _base = 'api/mobile/v1/recruitment';
  static final _isoDate = DateFormat('yyyy-MM-dd');

  final ApiClient _api;

  @override
  Future<RecruitmentDashboard> getDashboard() async {
    // Call real implemented endpoints in parallel so Admin Home never hits a 501 stub.
    final hrHomeFuture = _tryGetObject('api/mobile/v1/home/hr');
    final jobsFuture = _tryGetJobs();
    final appsFuture = _tryGetApplications();
    final interviewsFuture = _tryGetInterviews();

    final hrHome = await hrHomeFuture;
    final jobs = await jobsFuture;
    final apps = await appsFuture;
    final interviews = await interviewsFuture;

    final kpis = hrHome != null && hrHome.objects('kpis').isNotEmpty
        ? hrHome.objects('kpis').map(Kpi.fromJson).toList()
        : [
            Kpi(key: 'total-jobs', title: 'Total Jobs', value: '${jobs.length}'),
            Kpi(
              key: 'active-jobs',
              title: 'Active Jobs',
              value: '${jobs.where((j) => j.isPublished || j.status.toLowerCase() == 'active').length}',
            ),
            Kpi(key: 'total-applicants', title: 'Total Applicants', value: '${apps.length}'),
          ];

    final byJobMap = <String, int>{};
    final byStageMap = <String, int>{};
    for (final a in apps) {
      final jobLabel = a.jobTitle.trim().isEmpty ? 'Untitled Position' : a.jobTitle.trim();
      byJobMap[jobLabel] = (byJobMap[jobLabel] ?? 0) + 1;
      final stageLabel = a.stage.name.trim().isEmpty ? 'Applied' : a.stage.name.trim();
      byStageMap[stageLabel] = (byStageMap[stageLabel] ?? 0) + 1;
    }

    final byJobTitle = [for (final e in byJobMap.entries) CountRow(e.key, e.value)]
      ..sort((a, b) => b.count.compareTo(a.count));
    final byStage = [for (final e in byStageMap.entries) CountRow(e.key, e.value)]
      ..sort((a, b) => b.count.compareTo(a.count));

    return RecruitmentDashboard(
      kpis: kpis,
      pipelineCounts: byStageMap,
      upcomingInterviews: interviews,
      byJobTitle: byJobTitle,
      byStage: byStage,
    );
  }

  Future<JsonReader?> _tryGetObject(String path) async {
    try {
      return await _api.getObject(path);
    } on Object {
      return null;
    }
  }

  Future<List<JobItem>> _tryGetJobs() async {
    try {
      return await getJobs();
    } on Object {
      return const [];
    }
  }

  Future<List<ApplicationItem>> _tryGetApplications() async {
    try {
      return await getApplications();
    } on Object {
      return const [];
    }
  }

  Future<List<InterviewItem>> _tryGetInterviews() async {
    try {
      final page = await _api.getPage('$_base/interviews', InterviewItem.fromJson, query: {'pageSize': 20});
      return page.items;
    } on Object {
      return const [];
    }
  }

  @override
  Future<List<JobItem>> getJobs() async {
    final page = await _api.getPage('$_base/jobs', parseJob, query: {'pageSize': 50});
    return page.items;
  }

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
  Future<CreateJobResult> createJob(CreateJobInput input) async {
    final isActive = input.status.toLowerCase() == 'active' || input.status.toLowerCase() == 'published';
    final json = await _api.post('$_base/jobs/draft', body: {
      'title': input.title.trim(),
      'department': input.department.trim(),
      'location': input.location.trim(),
      'employmentType': input.employmentType.trim().isEmpty ? 'Full-time' : input.employmentType.trim(),
      'workMode': input.workMode.trim().isEmpty ? 'On-site' : input.workMode.trim(),
      'experience': input.experience.trim(),
      'summary': input.summary.trim(),
      'responsibilities': input.responsibilities,
      'requirements': input.requirements,
      'skills': input.skills,
      if (input.closesOn != null) 'closesOn': _isoDate.format(input.closesOn!),
      if (input.salaryRange.trim().isNotEmpty) 'salaryRange': input.salaryRange.trim(),
      'status': input.status.trim(),
      'publishImmediately': isActive,
    });

    final details = json.objectOrNull('details');
    return CreateJobResult(
      id: json.string('id'),
      status: json.string('state', input.status),
      slug: details?.string('slug') ?? '',
      isPublished: details?.string('isPublished').toLowerCase() == 'true' || isActive,
      message: json.stringOrNull('message'),
    );
  }

  @override
  Future<void> changeJobStatus(int id, String status, {String? comment}) async {
    await _api.post('$_base/jobs/$id/status', body: {
      'status': status,
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
    });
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
  Future<ApplicationDetail> getApplication(String id) async {
    final json = await _api.getObject('$_base/applications/${Uri.encodeComponent(id)}');
    final summary = parseApplication(json.object('summary'));
    final docs = json.objects('documents').map((d) {
      return ApplicationDocumentItem(
        id: d.string('id'),
        categoryCode: d.string('categoryCode'),
        fileName: d.string('fileName', d.string('originalFileName', 'Document')),
        contentType: d.string('contentType'),
        sizeBytes: d.integer('sizeBytes'),
        scanState: d.string('scanState'),
        isDownloadable: d.boolean('isDownloadable', true),
      );
    }).toList();

    final timelineRaw = json.objects('timeline');
    final activityRaw = timelineRaw.isNotEmpty ? timelineRaw : json.objects('activity');
    final activity = activityRaw.map((e) {
      final toStage = e.string('toStage');
      final reason = e.string('reason');
      final summaryText = e.string('summary', reason.isNotEmpty ? '$toStage — $reason' : toStage);
      final actor = e.objectOrNull('actor')?.stringOrNull('displayName') ?? e.stringOrNull('actorKind');
      return ActivityEntry(
        summary: summaryText,
        actor: actor,
        at: e.dateTime('occurredUtc'),
      );
    }).toList();

    return ApplicationDetail(
      summary: summary,
      currentLocation: json.stringOrNull('currentLocation'),
      totalExperienceYears: json.numberOrNull('totalExperienceYears'),
      noticePeriodDays: json.integerOrNull('noticePeriodDays'),
      expectedCtc: json.numberOrNull('expectedCtc'),
      documents: docs,
      activity: activity,
      rowVersion: json.stringOrNull('rowVersion'),
    );
  }

  @override
  Future<DecisionResult> decide(
    String applicationId,
    ApplicationDecision decision,
    String reason, {
    Map<String, dynamic>? structuredFields,
  }) async {
    final id = Uri.encodeComponent(applicationId);
    String? rowVersion;
    try {
      final detail = await _api.getObject('$_base/applications/$id');
      rowVersion = detail.stringOrNull('rowVersion');
    } on Object {
      // Optional; backend accepts null rowVersion when optimistic lock is absent.
    }

    final json = await _api.post('$_base/applications/$id/decision', body: {
      'decision': decision.key,
      'reason': reason,
      'notifyCandidate': true,
      if (rowVersion != null && rowVersion.isNotEmpty) 'rowVersion': rowVersion,
      if (structuredFields != null) ...structuredFields,
    });

    final details = json.objectOrNull('details');
    OnboardingCredentials? creds;
    if (details != null && details.string('loginId').isNotEmpty) {
      creds = OnboardingCredentials(
        candidateName: details.string('candidateName'),
        loginId: details.string('loginId'),
        email: details.string('email'),
        temporaryPassword: details.string('temporaryPassword'),
        downloadUrl: details.string('downloadUrl', 'https://app-kapson-dev-um4u7q.azurewebsites.net/downloads/kapson-employee.apk'),
        onboardingId: details.stringOrNull('onboardingId'),
        emailSent: details.string('emailSent').toLowerCase() == 'true',
        emailFailure: details.stringOrNull('emailFailure'),
        phone: details.stringOrNull('phone'),
        smsSent: details.string('smsSent').toLowerCase() == 'true',
        smsFailure: details.stringOrNull('smsFailure'),
      );
    }

    return DecisionResult(
      status: json.string('state', decision == ApplicationDecision.shortlist ? 'Shortlisted' : 'Rejected'),
      message: json.stringOrNull('message'),
      credentials: creds,
    );
  }

  @override
  Future<void> scheduleInterview(InterviewInvite invite, {String? idempotencyKey}) async {
    await _api.post(
      '$_base/interviews',
      idempotencyKey: idempotencyKey,
      body: {
        'applicationId': invite.applicationId,
        'roundCode': invite.roundCode,
        'startUtc': invite.startsAt.toUtc().toIso8601String(),
        'durationMinutes': invite.durationMinutes,
        'timeZoneId': 'Asia/Kolkata',
        'mode': invite.mode,
        if (invite.locationOrLink != null) 'locationOrLink': invite.locationOrLink,
        'notifyCandidate': invite.notifyCandidate,
        'ccInterviewers': invite.ccInterviewers,
        if (invite.instructions != null) 'instructions': invite.instructions,
        'panelMemberIds': invite.panelMemberIds,
      },
    );
  }

  @override
  Future<List<EmployeeMasterOption>> getEmployeeMaster() async {
    final page = await _api.getPage(
      'api/mobile/v1/employees',
      (json) => EmployeeMasterOption(
        id: json.string('id'),
        employeeNumber: json.string('employeeNumber'),
        displayName: json.string('displayName', 'Employee'),
        jobTitle: json.string('jobTitle'),
        department: json.string('department'),
        email: json.string('email'),
        phone: json.string('phone'),
      ),
      query: {'pageSize': 100},
    );
    return page.items;
  }

  static JobItem parseJob(JsonReader json) => JobItem(
        id: json.integer('id'),
        slug: json.string('slug'),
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

  /// Tolerates both flat `ApplicationListItemDto` returned by `ApplicationsController`
  /// (`candidateName`, `email`, `phone`, `stage`, `stageTone`, `jobOpeningId`) and nested mobile DTOs.
  static ApplicationItem parseApplication(JsonReader json) {
    final nestedCandidate = json.objectOrNull('candidate');
    final candidate = nestedCandidate != null && nestedCandidate.string('displayName').isNotEmpty
        ? PersonRef.fromJson(nestedCandidate)
        : PersonRef(
            id: json.string('candidateId'),
            displayName: json.string('candidateName', 'Candidate'),
          );

    final nestedStage = json.objectOrNull('stage');
    final StatusInfo stage;
    if (nestedStage != null && (nestedStage.string('name').isNotEmpty || nestedStage.string('code').isNotEmpty)) {
      stage = StatusInfo.fromJson(nestedStage);
    } else {
      final stageStr = json.string('stage', 'Applied');
      stage = StatusInfo(
        code: stageStr,
        name: stageStr,
        tone: json.string('stageTone', 'neutral'),
      );
    }

    final jobId = json.integer('jobId') != 0 ? json.integer('jobId') : json.integer('jobOpeningId');

    return ApplicationItem(
      id: json.string('id'),
      candidate: candidate,
      jobId: jobId,
      jobTitle: json.string('jobTitle'),
      department: json.string('department'),
      email: json.string('email'),
      phone: json.string('phone'),
      stage: stage,
      rating: json.numberOrNull('rating'),
      appliedAt: json.dateTime('appliedUtc'),
    );
  }
}
