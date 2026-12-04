import '../../../core/error/app_exception.dart';
import '../../../core/network/api_client.dart';
import '../domain/presence_models.dart';
import '../domain/presence_repository.dart';

class PresenceRepositoryImpl implements PresenceRepository {
  PresenceRepositoryImpl(this._api);

  static const _base = 'api/mobile/v1';

  final ApiClient _api;

  // ---- Gate passes ------------------------------------------------------------------------

  @override
  Future<List<GatePass>> getMyPasses() async =>
      (await _api.getList('$_base/gate-passes/me')).map(GatePass.fromJson).toList();

  @override
  Future<GatePassCredential> getCredential(String passId) async =>
      GatePassCredential.fromJson(await _api.getObject('$_base/gate-passes/${Uri.encodeComponent(passId)}/credential'));

  @override
  Future<void> requestPass({
    required bool multiDay,
    required DateTime fromDate,
    required DateTime toDate,
    Duration? fromTime,
    Duration? toTime,
    required String purpose,
    String? destination,
    required String idempotencyKey,
  }) async {
    await _api.post(
      '$_base/gate-passes',
      body: {
        'passType': multiDay ? 'MultiDayPass' : 'DayPass',
        'fromDate': isoDate(fromDate),
        'toDate': isoDate(multiDay ? toDate : fromDate),
        'fromTime': multiDay || fromTime == null ? null : isoTime(fromTime),
        'toTime': multiDay || toTime == null ? null : isoTime(toTime),
        'purpose': purpose,
        if (destination != null && destination.isNotEmpty) 'destinationLabel': destination,
      },
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<void> withdrawPass(String passId) async {
    await _api.post('$_base/gate-passes/${Uri.encodeComponent(passId)}/withdraw');
  }

  // ---- Going out --------------------------------------------------------------------------

  @override
  Future<List<Movement>> getMyMovements() async =>
      (await _api.getList('$_base/movement/me')).map(Movement.fromJson).toList();

  @override
  Future<void> declareOut({
    required bool official,
    required DateTime expectedReturn,
    required String detail,
    String? destination,
    required String idempotencyKey,
  }) async {
    await _api.post(
      '$_base/movement/out',
      body: {
        'kind': official ? 'Official' : 'Personal',
        'expectedReturnUtc': expectedReturn.toUtc().toIso8601String(),
        'detail': detail,
        if (destination != null && destination.isNotEmpty) 'destinationLabel': destination,
      },
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<void> recordReturn(String movementId) async {
    await _api.post('$_base/movement/${Uri.encodeComponent(movementId)}/return', body: const <String, Object?>{});
  }

  // ---- Attendance corrections -------------------------------------------------------------

  @override
  Future<List<AttendanceCorrection>> getMyCorrections() async {
    final page = await _api.getPage('$_base/attendance/corrections', AttendanceCorrection.fromJson);
    return page.items;
  }

  @override
  Future<void> requestCorrection({
    required DateTime date,
    required String reasonCode,
    String? comment,
    required Duration checkIn,
    Duration? checkOut,
    required String idempotencyKey,
  }) async {
    final day = DateTime(date.year, date.month, date.day);
    await _api.post(
      '$_base/attendance/corrections',
      body: {
        'date': isoDate(day),
        'reasonCode': reasonCode,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
        'requestedPunches': [
          {'type': 'in', 'occurredUtc': day.add(checkIn).toUtc().toIso8601String()},
          if (checkOut != null) {'type': 'out', 'occurredUtc': day.add(checkOut).toUtc().toIso8601String()},
        ],
        'evidenceUploadIds': const <String>[],
      },
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<void> withdrawCorrection(String correctionId) async {
    await _api.post('$_base/attendance/corrections/${Uri.encodeComponent(correctionId)}/withdraw');
  }

  // ---- On duty ----------------------------------------------------------------------------

  @override
  Future<List<OnDutyRequest>> getMyOnDuty() async =>
      (await _api.getList('$_base/on-duty/me')).map(OnDutyRequest.fromJson).toList();

  @override
  Future<void> requestOnDuty({
    required String purpose,
    required DateTime fromDate,
    required DateTime toDate,
    required String location,
    required String reason,
    required String idempotencyKey,
  }) async {
    await _api.post(
      '$_base/on-duty',
      body: {
        'purpose': purpose,
        'fromDate': isoDate(fromDate),
        'toDate': isoDate(toDate),
        'location': location,
        'reason': reason,
      },
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<void> withdrawOnDuty(String requestId) async {
    await _api.post('$_base/on-duty/${Uri.encodeComponent(requestId)}/withdraw');
  }

  // ---- Approvals --------------------------------------------------------------------------

  /// Loads every queue the caller may decide, in parallel. One queue failing does not blank
  /// the others; only when all of them fail is the error shown.
  @override
  Future<ApprovalQueues> getApprovalQueues(ApprovalRights rights) async {
    AppException? firstError;
    var failures = 0;
    var attempts = 0;

    Future<List<T>> load<T>(bool allowed, Future<List<T>> Function() call) async {
      if (!allowed) return const [];
      attempts++;
      try {
        return await call();
      } on AppException catch (error) {
        failures++;
        firstError ??= error;
        return const [];
      }
    }

    final results = await Future.wait<List<Object>>([
      load(rights.leave, () async {
        final queue = await _api.getObject('$_base/leave/approvals');
        return queue.objects('rows').map(LeaveApproval.fromJson).toList();
      }),
      load(rights.passes, () async {
        final board = await _api.getObject('$_base/gate-passes/pending', query: {'pageSize': 50});
        return board.object('rows').objects('items').map(GatePass.fromJson).toList();
      }),
      load(rights.corrections, () async {
        final page = await _api.getPage(
          '$_base/attendance/corrections',
          AttendanceCorrection.fromJson,
          query: {'awaitingMyDecisionOnly': true, 'pageSize': 50},
        );
        return page.items;
      }),
      load(rights.onDuty, () async => (await _api.getList('$_base/on-duty/pending')).map(OnDutyRequest.fromJson).toList()),
    ]);

    if (attempts > 0 && failures == attempts) throw firstError!;
    return ApprovalQueues(
      leave: results[0].cast<LeaveApproval>(),
      passes: results[1].cast<GatePass>(),
      corrections: results[2].cast<AttendanceCorrection>(),
      onDuty: results[3].cast<OnDutyRequest>(),
    );
  }

  @override
  Future<void> decideLeave(String requestId, String decision, {String? comment}) async {
    await _api.post(
      '$_base/leave/requests/${Uri.encodeComponent(requestId)}/decision',
      body: {'decision': decision, if (comment != null && comment.isNotEmpty) 'comment': comment},
    );
  }

  @override
  Future<void> decidePass(String passId, String decision, {String? comment}) async {
    await _api.post(
      '$_base/gate-passes/${Uri.encodeComponent(passId)}/decision',
      body: {'decision': decision, if (comment != null && comment.isNotEmpty) 'comment': comment},
    );
  }

  @override
  Future<void> decideCorrection(AttendanceCorrection correction, String decision, {String? comment}) async {
    await _api.post(
      '$_base/attendance/corrections/${Uri.encodeComponent(correction.id)}/decision',
      body: {
        'decision': decision,
        if (decision == 'reject') 'reasonCode': 'REJECTED',
        if (comment != null && comment.isNotEmpty) 'comment': comment,
        if (correction.rowVersion != null && correction.rowVersion!.isNotEmpty) 'rowVersion': correction.rowVersion,
      },
    );
  }

  @override
  Future<void> decideOnDuty(String requestId, String decision, {String? comment}) async {
    await _api.post(
      '$_base/on-duty/${Uri.encodeComponent(requestId)}/decision',
      body: {'decision': decision, if (comment != null && comment.isNotEmpty) 'comment': comment},
    );
  }

  /// `yyyy-MM-dd` for a .NET `DateOnly`.
  static String isoDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  /// `HH:mm:ss` for a .NET `TimeOnly`.
  static String isoTime(Duration value) {
    final h = value.inHours.remainder(24).toString().padLeft(2, '0');
    final m = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:00';
  }
}
