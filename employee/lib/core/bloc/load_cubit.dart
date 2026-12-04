import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../error/app_exception.dart';
import '../error/error_reporter.dart';

enum LoadStatus { initial, loading, success, failure }

/// Runs a call whose failure must not fail the screen (a side card, a badge). Returns
/// `null` on any error, whether thrown synchronously or by the future.
Future<T?> optional<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on Object {
    return null;
  }
}

/// The state of one screen's data: what is shown, and whether a load is in flight or failed.
///
/// Data survives a failed refresh, so a screen that goes offline keeps showing what it had
/// and adds a banner rather than blanking out.
final class LoadState<T> extends Equatable {
  const LoadState({
    this.status = LoadStatus.initial,
    this.data,
    this.error,
    this.updatedAt,
  });

  final LoadStatus status;
  final T? data;
  final AppException? error;

  /// When [data] last came from the server; shown in the offline banner. Not part of
  /// equality, so two loads of the same data do not count as a change.
  final DateTime? updatedAt;

  bool get isLoading => status == LoadStatus.loading;
  bool get hasData => data != null;

  LoadState<T> copyWith({LoadStatus? status, T? data, AppException? error, bool clearError = false}) =>
      LoadState<T>(
        status: status ?? this.status,
        data: data ?? this.data,
        error: clearError ? null : (error ?? this.error),
        updatedAt: updatedAt,
      );

  @override
  List<Object?> get props => [status, data, error?.runtimeType, error?.message];
}

/// Base cubit for a screen that loads one piece of data. Subclasses implement [fetch].
abstract class LoadCubit<T> extends Cubit<LoadState<T>> {
  LoadCubit() : super(LoadState<T>());

  /// Loads the data. Throw an [AppException] for failures the screen should show.
  Future<T> fetch();

  Future<void> load() async {
    if (state.isLoading) return;
    emit(state.copyWith(status: LoadStatus.loading, clearError: true));

    try {
      final data = await fetch();
      if (!isClosed) emit(LoadState<T>(status: LoadStatus.success, data: data, updatedAt: DateTime.now()));
    } on AppException catch (error) {
      if (!isClosed) emit(state.copyWith(status: LoadStatus.failure, error: error));
    } on Object catch (error, stack) {
      ErrorReporter.report(error, stack, context: runtimeType.toString());
      if (!isClosed) {
        emit(state.copyWith(
          status: LoadStatus.failure,
          error: const ApiException('Something went wrong. Try again shortly.'),
        ));
      }
    }
  }

  /// Pull-to-refresh. Same as [load]; kept separate so screens read clearly.
  Future<void> refresh() => load();

  /// Clears the data and loads again, for when the query itself changed (another month,
  /// another period) and the old data must not stay on screen.
  Future<void> reload() {
    emit(LoadState<T>());
    return load();
  }

  /// Replaces the shown data without a network call (after a local change).
  void replaceData(T data) => emit(LoadState<T>(status: LoadStatus.success, data: data, updatedAt: DateTime.now()));
}
