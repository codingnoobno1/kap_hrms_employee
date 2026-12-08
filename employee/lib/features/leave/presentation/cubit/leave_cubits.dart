import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/models/common_models.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/leave_models.dart';
import '../../domain/leave_repository.dart';

/// The Leave tab: balances and the caller's requests.
class LeaveCubit extends LoadCubit<LeaveOverview> {
  LeaveCubit(this._repository);

  final LeaveRepository _repository;
  bool _loadingMore = false;

  @override
  Future<LeaveOverview> fetch() async {
    final results = await Future.wait<Object>([
      _repository.getBalances(),
      _repository.getMyRequests(),
    ]);
    final page = results[1] as CursorPage<LeaveRequestItem>;
    return LeaveOverview(
      balances: results[0] as List<LeaveBalance>,
      requests: _newestFirst(page.items),
      nextCursor: page.nextCursor,
      hasMore: page.hasMore,
    );
  }

  Future<AppException?> loadMore() async {
    final data = state.data;
    if (data == null || !data.hasMore || _loadingMore) return null;
    _loadingMore = true;
    try {
      final page = await _repository.getMyRequests(cursor: data.nextCursor);
      final known = data.requests.map((r) => r.id).toSet();
      if (!isClosed) {
        replaceData(data.copyWith(
          requests: [...data.requests, ...page.items.where((r) => !known.contains(r.id))],
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        ));
      }
      return null;
    } on AppException catch (error) {
      return error;
    } finally {
      _loadingMore = false;
    }
  }

  /// Withdraws a pending request; on success the row shows as withdrawn and the
  /// balances are refreshed in the background.
  Future<AppException?> withdraw(LeaveRequestItem request) async {
    try {
      await _repository.withdraw(request.id);
      final data = state.data;
      if (data != null && !isClosed) {
        replaceData(data.copyWith(requests: [
          for (final r in data.requests)
            r.id == request.id ? r.withStatus(const StatusInfo(code: 'Withdrawn', name: 'Withdrawn')) : r,
        ]));
      }
      refresh();
      return null;
    } on AppException catch (error) {
      return error;
    }
  }

  static List<LeaveRequestItem> _newestFirst(List<LeaveRequestItem> items) {
    final sorted = [...items];
    sorted.sort((a, b) => (b.submittedAt ?? DateTime(0)).compareTo(a.submittedAt ?? DateTime(0)));
    return sorted;
  }
}

enum ApplyLeaveStatus { loadingTypes, ready, calculating, submitting, submitted, failure }

final class ApplyLeaveState extends Equatable {
  const ApplyLeaveState({
    this.status = ApplyLeaveStatus.loadingTypes,
    this.types = const [],
    this.calculation,
    this.calculatedFor,
    this.errorMessage,
    this.errors = const [],
    this.typesError,
  });

  final ApplyLeaveStatus status;
  final List<LeaveBalance> types;

  /// The server's price for [calculatedFor]; cleared whenever the form changes.
  final LeaveCalculation? calculation;
  final LeaveQuery? calculatedFor;
  final String? errorMessage;
  final List<String> errors;

  /// Set when the leave types could not be loaded at all.
  final AppException? typesError;

  bool get isBusy => status == ApplyLeaveStatus.calculating || status == ApplyLeaveStatus.submitting;

  ApplyLeaveState copyWith({
    ApplyLeaveStatus? status,
    List<LeaveBalance>? types,
    LeaveCalculation? calculation,
    LeaveQuery? calculatedFor,
    bool clearCalculation = false,
    String? errorMessage,
    List<String>? errors,
    AppException? typesError,
  }) =>
      ApplyLeaveState(
        status: status ?? this.status,
        types: types ?? this.types,
        calculation: clearCalculation ? null : (calculation ?? this.calculation),
        calculatedFor: clearCalculation ? null : (calculatedFor ?? this.calculatedFor),
        errorMessage: errorMessage,
        errors: errors ?? const [],
        typesError: typesError,
      );

  @override
  List<Object?> get props => [status, types, calculation, calculatedFor, errorMessage, errors, typesError?.message];
}

/// Apply Leave: pick a type and dates, have the server price it, then submit with its token.
class ApplyLeaveCubit extends Cubit<ApplyLeaveState> {
  ApplyLeaveCubit(this._repository) : super(const ApplyLeaveState());

  final LeaveRepository _repository;

  /// One key per priced form, reused on retry so a dropped connection cannot book twice.
  String? _idempotencyKey;

  /// Guards against stale auto-calculations completing after the user changed dates/type.
  int _calcTicket = 0;

  Future<void> loadTypes() async {
    emit(const ApplyLeaveState());
    try {
      final types = await _repository.getBalances();
      if (!isClosed) emit(ApplyLeaveState(status: ApplyLeaveStatus.ready, types: types));
    } on AppException catch (error) {
      if (!isClosed) emit(ApplyLeaveState(status: ApplyLeaveStatus.failure, typesError: error, errorMessage: error.message));
    }
  }

  /// The form changed: the old price no longer applies.
  void formChanged() {
    _calcTicket++;
    if (state.calculation == null && state.errorMessage == null && state.status != ApplyLeaveStatus.calculating) return;
    _idempotencyKey = null;
    emit(state.copyWith(status: ApplyLeaveStatus.ready, clearCalculation: true));
  }

  Future<void> calculate(LeaveQuery query) async {
    if (state.status == ApplyLeaveStatus.submitting) return;
    if (query.typeCode.isEmpty) {
      emit(state.copyWith(status: ApplyLeaveStatus.failure, errorMessage: 'Choose a leave type.'));
      return;
    }
    if (query.to.isBefore(query.from)) {
      emit(state.copyWith(status: ApplyLeaveStatus.failure, errorMessage: 'The end date is before the start date.'));
      return;
    }

    final ticket = ++_calcTicket;
    emit(state.copyWith(status: ApplyLeaveStatus.calculating, clearCalculation: true));
    try {
      final calculation = await _repository.calculate(query);
      if (isClosed || ticket != _calcTicket) return;
      _idempotencyKey = ApiClient.newIdempotencyKey();
      emit(state.copyWith(status: ApplyLeaveStatus.ready, calculation: calculation, calculatedFor: query));
    } on AppException catch (error) {
      if (!isClosed && ticket == _calcTicket) emit(_failure(error));
    }
  }

  Future<void> submit(String reason) async {
    final calculation = state.calculation;
    final query = state.calculatedFor;
    if (state.isBusy) return;
    if (calculation == null || query == null) {
      emit(state.copyWith(status: ApplyLeaveStatus.failure, errorMessage: 'Check the days before submitting.'));
      return;
    }
    if (reason.trim().isEmpty) {
      emit(state.copyWith(status: ApplyLeaveStatus.failure, errorMessage: 'Add a reason for your leave.'));
      return;
    }

    emit(state.copyWith(status: ApplyLeaveStatus.submitting));
    try {
      await _repository.submit(
        query: query,
        reason: reason.trim(),
        calculationToken: calculation.token,
        idempotencyKey: _idempotencyKey ??= ApiClient.newIdempotencyKey(),
      );
      if (!isClosed) emit(state.copyWith(status: ApplyLeaveStatus.submitted));
    } on AppException catch (error) {
      if (!isClosed) emit(_failure(error));
    }
  }

  /// One-tap submit matching the Kapsons Apply Leave sheet: validates every field,
  /// automatically runs the server calculation if not yet priced for the current selection,
  /// and submits with the signed calculation token and reusable idempotency key.
  Future<void> submitApplication({
    required String? typeCode,
    required DateTime? from,
    required DateTime? to,
    required String reason,
    bool firstDayHalf = false,
    bool lastDayHalf = false,
  }) async {
    if (state.status == ApplyLeaveStatus.submitting) return;
    if (typeCode == null || typeCode.isEmpty) {
      emit(state.copyWith(status: ApplyLeaveStatus.failure, errorMessage: 'Please select a leave type.'));
      return;
    }
    if (from == null) {
      emit(state.copyWith(status: ApplyLeaveStatus.failure, errorMessage: 'Please select a From Date.'));
      return;
    }
    if (to == null) {
      emit(state.copyWith(status: ApplyLeaveStatus.failure, errorMessage: 'Please select a To Date.'));
      return;
    }
    if (to.isBefore(from)) {
      emit(state.copyWith(status: ApplyLeaveStatus.failure, errorMessage: 'To Date cannot be before From Date.'));
      return;
    }
    if (reason.trim().isEmpty) {
      emit(state.copyWith(status: ApplyLeaveStatus.failure, errorMessage: 'Please provide a reason for leave.'));
      return;
    }

    final query = LeaveQuery(
      typeCode: typeCode,
      from: from,
      to: to,
      firstDayHalf: firstDayHalf,
      lastDayHalf: lastDayHalf && to != from,
    );

    _calcTicket++;
    var calculation = state.calculatedFor == query ? state.calculation : null;
    emit(state.copyWith(status: ApplyLeaveStatus.submitting));
    try {
      if (calculation == null) {
        calculation = await _repository.calculate(query);
        _idempotencyKey = ApiClient.newIdempotencyKey();
        if (isClosed) return;
        emit(state.copyWith(
          status: ApplyLeaveStatus.submitting,
          calculation: calculation,
          calculatedFor: query,
        ));
      }
      await _repository.submit(
        query: query,
        reason: reason.trim(),
        calculationToken: calculation.token,
        idempotencyKey: _idempotencyKey ??= ApiClient.newIdempotencyKey(),
      );
      if (!isClosed) emit(state.copyWith(status: ApplyLeaveStatus.submitted));
    } on AppException catch (error) {
      if (!isClosed) emit(_failure(error));
    }
  }

  ApplyLeaveState _failure(AppException error) => state.copyWith(
        status: ApplyLeaveStatus.failure,
        errorMessage: error.message,
        errors: error is ApiException ? error.errors : const [],
      );
}
