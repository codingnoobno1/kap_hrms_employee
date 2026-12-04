import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/error_reporter.dart';
import '../../domain/presence_models.dart';
import '../../domain/presence_repository.dart';

/// Runs a write and reloads the list. Returns the failure for the screen to show, or `null`.
mixin _Mutations<T> on LoadCubit<T> {
  Future<AppException?> run(Future<void> Function() call) async {
    try {
      await call();
      refresh();
      return null;
    } on AppException catch (error) {
      return error;
    } on Object catch (error, stack) {
      ErrorReporter.report(error, stack, context: runtimeType.toString());
      return const ApiException('Something went wrong. Try again shortly.');
    }
  }
}

/// My gate passes, newest first.
class MyPassesCubit extends LoadCubit<List<GatePass>> with _Mutations<List<GatePass>> {
  MyPassesCubit(this._repository);

  final PresenceRepository _repository;

  @override
  Future<List<GatePass>> fetch() async {
    final passes = await _repository.getMyPasses();
    passes.sort((a, b) => (b.fromDate ?? DateTime(0)).compareTo(a.fromDate ?? DateTime(0)));
    return passes;
  }

  Future<AppException?> withdraw(GatePass pass) => run(() => _repository.withdrawPass(pass.id));
}

/// Going out: the open record (if any) and recent history.
class MovementCubit extends LoadCubit<List<Movement>> with _Mutations<List<Movement>> {
  MovementCubit(this._repository);

  final PresenceRepository _repository;

  @override
  Future<List<Movement>> fetch() async {
    final rows = await _repository.getMyMovements();
    rows.sort((a, b) => (b.goingOut ?? DateTime(0)).compareTo(a.goingOut ?? DateTime(0)));
    return rows;
  }

  Future<AppException?> recordReturn(Movement movement) => run(() => _repository.recordReturn(movement.id));
}

class MyCorrectionsCubit extends LoadCubit<List<AttendanceCorrection>> with _Mutations<List<AttendanceCorrection>> {
  MyCorrectionsCubit(this._repository);

  final PresenceRepository _repository;

  @override
  Future<List<AttendanceCorrection>> fetch() async {
    final rows = await _repository.getMyCorrections();
    rows.sort((a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)));
    return rows;
  }

  Future<AppException?> withdraw(AttendanceCorrection correction) =>
      run(() => _repository.withdrawCorrection(correction.id));
}

class MyOnDutyCubit extends LoadCubit<List<OnDutyRequest>> with _Mutations<List<OnDutyRequest>> {
  MyOnDutyCubit(this._repository);

  final PresenceRepository _repository;

  @override
  Future<List<OnDutyRequest>> fetch() async {
    final rows = await _repository.getMyOnDuty();
    rows.sort((a, b) => (b.fromDate ?? DateTime(0)).compareTo(a.fromDate ?? DateTime(0)));
    return rows;
  }

  Future<AppException?> withdraw(OnDutyRequest request) => run(() => _repository.withdrawOnDuty(request.id));
}

/// Everything waiting for the caller's decision, limited to what [rights] allow.
class ApprovalsCubit extends LoadCubit<ApprovalQueues> with _Mutations<ApprovalQueues> {
  ApprovalsCubit(this._repository, this.rights);

  final PresenceRepository _repository;
  final ApprovalRights rights;

  @override
  Future<ApprovalQueues> fetch() => _repository.getApprovalQueues(rights);

  Future<AppException?> decideLeave(LeaveApproval row, String decision, {String? comment}) =>
      run(() => _repository.decideLeave(row.requestId, decision, comment: comment));

  Future<AppException?> decidePass(GatePass pass, String decision, {String? comment}) =>
      run(() => _repository.decidePass(pass.id, decision, comment: comment));

  Future<AppException?> decideCorrection(AttendanceCorrection correction, String decision, {String? comment}) =>
      run(() => _repository.decideCorrection(correction, decision, comment: comment));

  Future<AppException?> decideOnDuty(OnDutyRequest request, String decision, {String? comment}) =>
      run(() => _repository.decideOnDuty(request.id, decision, comment: comment));
}
