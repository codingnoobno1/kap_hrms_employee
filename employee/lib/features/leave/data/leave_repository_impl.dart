import 'package:intl/intl.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/models/common_models.dart';
import '../../../core/network/api_client.dart';
import '../domain/leave_models.dart';
import '../domain/leave_repository.dart';

class LeaveRepositoryImpl implements LeaveRepository {
  LeaveRepositoryImpl(this._api);

  static const _base = 'api/mobile/v1/leave';
  static final _iso = DateFormat('yyyy-MM-dd');

  final ApiClient _api;

  @override
  Future<List<LeaveBalance>> getBalances() async =>
      (await _api.getList('$_base/balances')).map(parseBalance).toList();

  @override
  Future<CursorPage<LeaveRequestItem>> getMyRequests({String? cursor}) =>
      _api.getPage('$_base/requests', parseRequest, query: cursor == null ? null : {'cursor': cursor});

  @override
  Future<LeaveCalculation> calculate(LeaveQuery query) async {
    final json = await _api.post('$_base/requests/calculate', body: _queryBody(query));
    return LeaveCalculation(
      token: json.string('calculationToken'),
      requestedDays: json.number('requestedDays'),
      chargeableDays: json.number('chargeableDays'),
      balanceBefore: json.number('balanceBefore'),
      balanceAfter: json.number('balanceAfter'),
      excludedDates: json.strings('excludedDates').map(DateTime.tryParse).whereType<DateTime>().toList(),
      warnings: json.strings('warnings'),
    );
  }

  @override
  Future<void> submit({
    required LeaveQuery query,
    required String reason,
    required String calculationToken,
    required String idempotencyKey,
  }) =>
      _api.post(
        '$_base/requests',
        idempotencyKey: idempotencyKey,
        body: {
          ..._queryBody(query),
          'reason': reason,
          'calculationToken': calculationToken,
          'attachmentIds': const <String>[],
        },
      );

  @override
  Future<void> withdraw(String requestId, {String? comment}) => _api.post(
        '$_base/requests/${Uri.encodeComponent(requestId)}/withdraw',
        body: {'comment': comment ?? ''},
      );

  static Map<String, Object?> _queryBody(LeaveQuery query) => {
        'leaveTypeCode': query.typeCode,
        'from': _iso.format(query.from),
        'to': _iso.format(query.to),
        'isFirstDayPartial': query.firstDayHalf,
        'isLastDayPartial': query.lastDayHalf,
      };

  static LeaveBalance parseBalance(JsonReader json) => LeaveBalance(
        policyId: json.string('policyId'),
        typeCode: json.string('leaveTypeCode'),
        typeName: json.string('leaveTypeName', json.string('leaveTypeCode', 'Leave')),
        year: json.integer('year'),
        entitled: json.number('entitled'),
        accrued: json.number('accrued'),
        used: json.number('used'),
        pending: json.number('pending'),
        available: json.number('available'),
        unit: json.string('unit', 'days'),
        tone: json.string('toneKey', 'blue'),
        emoji: json.string('emoji', '🗓️'),
      );

  static LeaveRequestItem parseRequest(JsonReader json) => LeaveRequestItem(
        id: json.string('id'),
        typeCode: json.string('leaveTypeCode'),
        typeName: json.stringOrNull('leaveTypeName'),
        from: json.date('from'),
        to: json.date('to'),
        days: json.number('days'),
        status: StatusInfo.fromJson(json.object('status')),
        submittedAt: json.dateTime('submittedUtc'),
        tone: json.string('toneKey', 'blue'),
        emoji: json.string('emoji', '🗓️'),
      );
}
