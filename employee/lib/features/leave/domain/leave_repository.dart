import '../../../core/network/api_client.dart';
import 'leave_models.dart';

abstract class LeaveRepository {
  /// `GET leave/balances`
  Future<List<LeaveBalance>> getBalances();

  /// `GET leave/requests?cursor=`
  Future<CursorPage<LeaveRequestItem>> getMyRequests({String? cursor});

  /// `POST leave/requests/calculate` — the server decides the chargeable days.
  Future<LeaveCalculation> calculate(LeaveQuery query);

  /// `POST leave/requests`. Reuse [idempotencyKey] for retries of the same form.
  Future<void> submit({
    required LeaveQuery query,
    required String reason,
    required String calculationToken,
    required String idempotencyKey,
  });

  /// `POST leave/requests/{id}/withdraw`
  Future<void> withdraw(String requestId, {String? comment});
}
