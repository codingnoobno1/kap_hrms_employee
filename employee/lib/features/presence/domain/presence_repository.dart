import 'presence_models.dart';

/// Gate passes, going out, attendance corrections, on duty and approvals — the same
/// endpoints the MAUI employee app's presence sheets use.
abstract class PresenceRepository {
  // Gate passes
  Future<List<GatePass>> getMyPasses();
  Future<GatePassCredential> getCredential(String passId);
  Future<void> requestPass({
    required bool multiDay,
    required DateTime fromDate,
    required DateTime toDate,
    Duration? fromTime,
    Duration? toTime,
    required String purpose,
    String? destination,
    required String idempotencyKey,
  });
  Future<void> withdrawPass(String passId);

  // Going out
  Future<List<Movement>> getMyMovements();
  Future<void> declareOut({
    required bool official,
    required DateTime expectedReturn,
    required String detail,
    String? destination,
    required String idempotencyKey,
  });
  Future<void> recordReturn(String movementId);

  // Attendance corrections
  Future<List<AttendanceCorrection>> getMyCorrections();
  Future<void> requestCorrection({
    required DateTime date,
    required String reasonCode,
    String? comment,
    required Duration checkIn,
    Duration? checkOut,
    required String idempotencyKey,
  });
  Future<void> withdrawCorrection(String correctionId);

  // On duty
  Future<List<OnDutyRequest>> getMyOnDuty();
  Future<void> requestOnDuty({
    required String purpose,
    required DateTime fromDate,
    required DateTime toDate,
    required String location,
    required String reason,
    required String idempotencyKey,
  });
  Future<void> withdrawOnDuty(String requestId);

  // Approvals
  Future<ApprovalQueues> getApprovalQueues(ApprovalRights rights);
  Future<void> decideLeave(String requestId, String decision, {String? comment});
  Future<void> decidePass(String passId, String decision, {String? comment});
  Future<void> decideCorrection(AttendanceCorrection correction, String decision, {String? comment});
  Future<void> decideOnDuty(String requestId, String decision, {String? comment});
}
