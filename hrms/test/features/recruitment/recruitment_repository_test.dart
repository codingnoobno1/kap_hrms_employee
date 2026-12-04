import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hr/core/error/app_exception.dart';
import 'package:kapson_hr/core/network/api_client.dart';
import 'package:kapson_hr/features/recruitment/data/recruitment_repository_impl.dart';
import 'package:kapson_hr/features/recruitment/domain/recruitment_models.dart';

/// Answers by path and records every request.
class _Server implements HttpClientAdapter {
  _Server(this.routes);

  final Map<String, (int, Object?)> routes;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final (status, body) = routes[options.uri.path] ?? (404, {'title': 'Not found'});
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _envelope(Object? data) => {'data': data, 'meta': {'correlationId': 'x'}};

const _base = '/api/mobile/v1/recruitment';

void main() {
  late _Server server;

  RecruitmentRepositoryImpl repoWith(Map<String, (int, Object?)> routes) {
    server = _Server(routes);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/'))..httpClientAdapter = server;
    return RecruitmentRepositoryImpl(ApiClient(dio, onSessionExpired: () async {}));
  }

  test('reads the dashboard, tolerating missing and extra fields', () async {
    final repo = repoWith({
      '$_base/dashboard': (200, _envelope({
        'kpis': [
          {'key': 'total-jobs', 'title': 'Total Jobs', 'value': '3', 'somethingNew': true},
          {'key': 'active-jobs'},
        ],
        'pipelineCounts': {'Applied': 6, 'Shortlisted': 'not a number'},
        // upcomingInterviews missing entirely
      })),
    });

    final d = await repo.getDashboard();
    expect(d.kpis.map((k) => k.title), ['Total Jobs', '']);
    expect(d.kpis[1].value, '—');
    expect(d.pipelineCounts, {'Applied': 6});
    expect(d.upcomingInterviews, isEmpty);
  });

  test('reads jobs and a job with responsibilities', () async {
    final repo = repoWith({
      '$_base/jobs': (200, _envelope({
        'items': [
          {'id': 1, 'title': 'Storage Manager', 'status': 'Draft', 'expiresOn': '2026-02-15', 'salaryRange': '₹8L'},
          {'id': '2', 'title': null, 'isPublished': true},
        ],
        'hasMore': false,
      })),
      '$_base/jobs/1': (200, _envelope({
        'id': 1,
        'title': 'Storage Manager',
        'responsibilities': ['Database design', 42, 'API integration'],
        'requirements': ['3+ years'],
        'publishedUtc': '2024-12-12T00:00:00Z',
      })),
    });

    final jobs = await repo.getJobs();
    expect(jobs.map((j) => j.title), ['Storage Manager', 'Untitled job']);
    expect(jobs[0].expiresOn, DateTime(2026, 2, 15));
    expect(jobs[1].id, 2);
    expect(jobs[1].status, 'Active', reason: 'published with no status reads as Active');

    final detail = await repo.getJob(1);
    expect(detail.responsibilities, ['Database design', 'API integration']);
    expect(detail.publishedAt, isNotNull);
  });

  test('changing a job status posts the status', () async {
    final repo = repoWith({'$_base/jobs/2/status': (200, _envelope({'resourceId': '2', 'state': 'ok'}))});
    await repo.changeJobStatus(2, 'Inactive');
    expect(server.requests.single.data, {'status': 'Inactive'});
    expect(server.requests.single.headers['Idempotency-Key'], isNotNull);
  });

  test('reads an application with its row version, and decides with it', () async {
    final repo = repoWith({
      '$_base/applications/7': (200, _envelope({
        'summary': {
          'id': '7',
          'candidate': {'id': 'c9', 'displayName': 'Rajesh Kumar'},
          'jobTitle': 'Store Manager',
          'stage': {'code': 'Applied', 'name': 'Applied'},
          'rating': 4.5,
        },
        'source': 'Careers page',
        'documents': [{}, {}],
        'activity': [
          {'summary': 'Applied', 'actor': {'displayName': 'System'}, 'occurredUtc': '2026-10-19T10:00:00Z'},
        ],
        'rowVersion': 'AAAB',
      })),
      '$_base/applications/7/decision': (200, _envelope({'state': 'ok'})),
    });

    final d = await repo.getApplication('7');
    expect(d.summary.candidate.displayName, 'Rajesh Kumar');
    expect(d.documentCount, 2);
    expect(d.activity.single.actor, 'System');
    expect(d.rowVersion, 'AAAB');

    await repo.decide('7', ApplicationDecision.shortlist, 'Strong fit', rowVersion: 'AAAB');
    expect(server.requests.last.data, {'decision': 'shortlist', 'reason': 'Strong fit', 'notifyCandidate': false, 'rowVersion': 'AAAB'});
  });

  test('schedules an interview in UTC with the given idempotency key', () async {
    final repo = repoWith({'$_base/interviews': (200, _envelope({'resourceId': 'i1', 'state': 'ok'}))});
    await repo.scheduleInterview(
      InterviewInvite(applicationId: '7', roundCode: 'Round 1', startsAt: DateTime.utc(2026, 11, 5, 4, 30), mode: 'Online'),
      idempotencyKey: 'k-1',
    );
    final req = server.requests.single;
    expect(req.method, 'POST');
    expect(req.headers['Idempotency-Key'], 'k-1');
    final body = req.data as Map;
    expect(body['startUtc'], '2026-11-05T04:30:00.000Z');
    expect(body['timeZoneId'], 'UTC');
    expect(body['roundCode'], 'Round 1');
    expect(body.containsKey('locationOrLink'), isFalse);
  });

  test('a 501 becomes "coming soon" and a 403 "no access"', () async {
    final repo = repoWith({
      '$_base/interviews': (501, {'title': 'Not ready', 'module': 'Interviews'}),
      '$_base/jobs': (403, {'detail': 'You cannot see jobs.'}),
    });
    await expectLater(repo.getInterviews(), throwsA(isA<FeatureNotReadyException>()));
    await expectLater(repo.getJobs(), throwsA(isA<AccessDeniedException>()));
  });
}
