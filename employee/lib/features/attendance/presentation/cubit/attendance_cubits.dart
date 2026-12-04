import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/models/common_models.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/attendance_models.dart';
import '../../domain/attendance_repository.dart';

/// The Attendance tab: this month's tiles, the last 30 days, and the punch card.
class AttendanceCubit extends LoadCubit<AttendanceOverview> {
  AttendanceCubit(this._repository, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final AttendanceRepository _repository;
  final DateTime Function() _now;

  @override
  Future<AttendanceOverview> fetch() async {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);

    // Optional parts never fail the screen.
    final featuresFuture = optional(_repository.getAppFeatures);
    // Waited together so a failure in one never leaves the other's error unhandled.
    final results = await Future.wait<Object>([
      _repository.getMonth(now.year, now.month),
      _repository.getDays(today.subtract(const Duration(days: 30)), today),
    ]);
    final month = results[0] as AttendanceMonth;
    final recent = results[1] as List<AttendanceDay>;
    final features = await featuresFuture ?? const AppFeatures();
    final punch = features.allowAppPunch ? await optional(_repository.getPunchState) : null;

    return AttendanceOverview(month: month, recent: recent, features: features, punch: punch);
  }
}

enum PunchStatus { idle, submitting, success, failure }

final class PunchCubitState extends Equatable {
  const PunchCubitState({this.status = PunchStatus.idle, this.message});

  final PunchStatus status;
  final String? message;

  @override
  List<Object?> get props => [status, message];
}

/// One check-in / check-out tap.
class PunchCubit extends Cubit<PunchCubitState> {
  PunchCubit(this._repository) : super(const PunchCubitState());

  final AttendanceRepository _repository;

  /// Kept across retries of the same tap, so a retry is not a second punch.
  String? _pendingEventId;
  String? _pendingAction;

  Future<void> punch(String action) async {
    if (state.status == PunchStatus.submitting) return;
    if (_pendingAction != action) {
      _pendingAction = action;
      _pendingEventId = ApiClient.newIdempotencyKey();
    }

    emit(const PunchCubitState(status: PunchStatus.submitting));
    try {
      final result = await _repository.punch(action: action, clientEventId: _pendingEventId!);
      _pendingAction = null;
      _pendingEventId = null;
      final done = action == 'in' ? 'Checked in.' : 'Checked out.';
      emit(PunchCubitState(
        status: PunchStatus.success,
        message: result.warning == null || result.warning!.isEmpty ? done : '$done ${result.warning}',
      ));
    } on AppException catch (error) {
      emit(PunchCubitState(status: PunchStatus.failure, message: error.message));
    }
  }
}

/// Full Month Attendance, with a month stepper that stops at the current month.
class FullMonthCubit extends LoadCubit<AttendanceMonth> {
  FullMonthCubit(this._repository, {DateTime Function()? clock}) : _now = clock ?? DateTime.now {
    final now = _now();
    _month = DateTime(now.year, now.month);
  }

  final AttendanceRepository _repository;
  final DateTime Function() _now;
  late DateTime _month;

  DateTime get month => _month;

  bool get canGoForward {
    final now = _now();
    return _month.isBefore(DateTime(now.year, now.month));
  }

  @override
  Future<AttendanceMonth> fetch() => _repository.getMonth(_month.year, _month.month);

  Future<void> previousMonth() {
    _month = DateTime(_month.year, _month.month - 1);
    return reload();
  }

  Future<void> nextMonth() async {
    if (!canGoForward) return;
    _month = DateTime(_month.year, _month.month + 1);
    await reload();
  }
}

enum ReportAction { idle, downloading, emailing }

/// Download and email for the full-month screen. The widget shares the file; this cubit only talks to the API.
final class AttendanceReportState extends Equatable {
  const AttendanceReportState({
    this.action = ReportAction.idle,
    this.file,
    this.email,
    this.error,
  });

  final ReportAction action;
  final AttendanceReportFile? file;
  final AttendanceReportEmail? email;
  final AppException? error;

  bool get isBusy => action != ReportAction.idle;

  @override
  List<Object?> get props => [action, file, email, error];
}

class AttendanceReportCubit extends Cubit<AttendanceReportState> {
  AttendanceReportCubit(this._repository) : super(const AttendanceReportState());

  final AttendanceRepository _repository;

  Future<void> download(int year, int month) async {
    if (state.isBusy) return;
    emit(const AttendanceReportState(action: ReportAction.downloading));
    try {
      final file = await _repository.downloadReport(year, month);
      if (!isClosed) emit(AttendanceReportState(file: file));
    } on AppException catch (error) {
      if (!isClosed) emit(AttendanceReportState(error: error));
    } on Object {
      if (!isClosed) {
        emit(const AttendanceReportState(error: ApiException('The report could not be opened on this phone.')));
      }
    }
  }

  Future<void> email(int year, int month) async {
    if (state.isBusy) return;
    emit(const AttendanceReportState(action: ReportAction.emailing));
    try {
      final result = await _repository.emailReport(year, month);
      if (!isClosed) emit(AttendanceReportState(email: result));
    } on AppException catch (error) {
      if (!isClosed) emit(AttendanceReportState(error: error));
    }
  }
}

/// Attendance Analytics for one period.
class AnalyticsCubit extends LoadCubit<AttendanceAnalytics> {
  AnalyticsCubit(this._repository);

  final AttendanceRepository _repository;
  AnalyticsPeriod _period = AnalyticsPeriod.thisMonth;

  AnalyticsPeriod get period => _period;

  @override
  Future<AttendanceAnalytics> fetch() => _repository.getAnalytics(_period);

  Future<void> selectPeriod(AnalyticsPeriod period) async {
    if (period == _period && state.hasData) return;
    _period = period;
    await reload();
  }
}
