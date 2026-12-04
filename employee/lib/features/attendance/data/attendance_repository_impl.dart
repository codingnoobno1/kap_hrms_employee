import 'package:intl/intl.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/models/common_models.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/device_id_store.dart';
import '../domain/attendance_models.dart';
import '../domain/attendance_repository.dart';
import 'attendance_reports.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl(this._api, this._deviceIds) : _reports = AttendanceReports(_api);

  final ApiClient _api;
  final DeviceIdStore _deviceIds;
  final AttendanceReports _reports;
  static final _iso = DateFormat('yyyy-MM-dd');

  @override
  Future<AttendanceMonth> getMonth(int year, int month) async {
    final from = DateTime(year, month);
    final to = DateTime(year, month + 1, 0);
    final monthKey = '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

    final results = await Future.wait([
      _api.getObject('api/mobile/v1/me/kpis/attendance', query: {'month': monthKey}),
      getDays(from, to),
    ]);
    final kpis = results[0] as JsonReader;
    final days = results[1] as List<AttendanceDay>;

    return AttendanceMonth(
      year: kpis.integer('year', year),
      month: kpis.integer('month', month),
      monthName: kpis.string('monthName', DateFormat('MMMM').format(from)),
      kpis: kpis.objects('kpis').map(Kpi.fromJson).toList(),
      workingDays: kpis.integer('workingDays'),
      days: days,
    );
  }

  @override
  Future<List<AttendanceDay>> getDays(DateTime from, DateTime to) async {
    final rows = await _api.getList(
      'api/mobile/v1/attendance/me',
      query: {'from': _iso.format(from), 'to': _iso.format(to)},
    );
    final days = rows.map(parseDay).whereType<AttendanceDay>().toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return days;
  }

  @override
  Future<PunchState> getPunchState() async {
    final json = await _api.getObject('api/mobile/v1/attendance/punch');
    final last = json.objectOrNull('lastPunch');
    return PunchState(
      state: json.string('state'),
      lastPunch: last == null ? null : _parsePunch(last),
      nextAction: json.stringOrNull('nextAction'),
      policySummary: json.stringOrNull('policySummary'),
    );
  }

  @override
  Future<PunchResult> punch({required String action, required String clientEventId}) async {
    final json = await _api.post(
      'api/mobile/v1/attendance/punch',
      idempotencyKey: clientEventId,
      body: {
        'action': action,
        'deviceId': await _deviceIds.deviceId,
        'clientEventId': clientEventId,
        'clientOccurredUtc': DateTime.now().toUtc().toIso8601String(),
      },
    );
    return PunchResult(
      state: json.string('state'),
      warning: json.stringOrNull('warning'),
      nextAction: json.stringOrNull('nextAction'),
      acceptedAt: json.dateTime('acceptedUtc'),
    );
  }

  @override
  Future<AppFeatures> getAppFeatures() async =>
      AppFeatures.fromJson(await _api.getObject('api/mobile/v1/me/app-settings'));

  @override
  Future<AttendanceAnalytics> getAnalytics(AnalyticsPeriod period) async {
    final json = await _api.getObject('api/mobile/v1/me/attendance/analytics', query: {'period': period.key});
    final p = json.object('period');
    final stats = json.object('statistics');

    return AttendanceAnalytics(
      periodLabel: p.string('label', period.label),
      from: p.date('from'),
      to: p.date('to'),
      comparisonLabel: p.string('comparisonLabel'),
      kpis: json.objects('kpis').map((k) {
        final delta = k.object('delta');
        return AnalyticsKpi(
          key: k.string('key'),
          label: k.string('label'),
          value: k.string('value', '—'),
          deltaText: delta.string('text'),
          direction: delta.string('direction', 'same'),
          tone: delta.string('tone', 'neutral'),
        );
      }).toList(),
      months: json
          .objects('months')
          .map((m) => AnalyticsBar(
                label: m.string('label'),
                percent: m.number('attendancePercent'),
                present: m.integer('present'),
                absent: m.integer('absent'),
                halfDays: m.integer('halfDays'),
              ))
          .toList(),
      weeks: json
          .objects('weeks')
          .map((w) => AnalyticsBar(label: w.string('label'), percent: w.number('attendancePercent')))
          .toList(),
      insights: json
          .objects('insights')
          .map((i) => AnalyticsInsight(
                kind: i.string('kind'),
                emoji: i.string('emoji'),
                title: i.string('title'),
                text: i.string('text'),
              ))
          .toList(),
      workingDays: stats.integer('workingDays'),
      present: stats.integer('present'),
      absent: stats.integer('absent'),
      halfDays: stats.integer('halfDays'),
      attendanceRate: stats.number('attendanceRate'),
      targetPercent: json.integer('targetPercent', 85),
    );
  }

  /// `null` for a row without a usable date.
  static AttendanceDay? parseDay(JsonReader json) {
    final date = json.date('date');
    if (date == null) return null;
    final badge = json.objectOrNull('badge');
    return AttendanceDay(
      date: date,
      status: StatusInfo.fromJson(json.object('status')),
      badge: badge == null ? null : StatusInfo.fromJson(badge),
      shiftCode: json.stringOrNull('shiftCode'),
      punches: json.objects('punches').map(_parsePunch).toList(),
      worked: json.duration('worked'),
      expected: json.duration('expected'),
      checkIn: json.timeOfDay('checkIn'),
      checkOut: json.timeOfDay('checkOut'),
      exceptions: json.strings('exceptions'),
    );
  }

  @override
  Future<AttendanceReportFile> downloadReport(int year, int month) => _reports.download(year, month);

  @override
  Future<AttendanceReportEmail> emailReport(int year, int month) => _reports.email(year, month);

  static AttendancePunch _parsePunch(JsonReader json) => AttendancePunch(
        type: json.string('type'),
        occurredAt: json.dateTime('occurredUtc'),
        source: json.string('source'),
        location: json.stringOrNull('locationLabel'),
      );
}
