import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../domain/password_policy.dart';
import '../../../domain/repositories/auth_repository.dart';

enum ChangePasswordStatus { idle, submitting, success, failure }

final class ChangePasswordState extends Equatable {
  const ChangePasswordState({
    this.status = ChangePasswordStatus.idle,
    this.errorMessage,
    this.errors = const [],
  });

  final ChangePasswordStatus status;
  final String? errorMessage;

  /// Individual rule failures, from the device check or the server.
  final List<String> errors;

  bool get isSubmitting => status == ChangePasswordStatus.submitting;

  @override
  List<Object?> get props => [status, errorMessage, errors];
}

class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  ChangePasswordCubit(this._repository) : super(const ChangePasswordState());

  final AuthRepository _repository;

  Future<void> submit({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (state.isSubmitting) return;

    final problem = _validate(currentPassword, newPassword, confirmPassword);
    if (problem != null) {
      emit(problem);
      return;
    }

    emit(const ChangePasswordState(status: ChangePasswordStatus.submitting));
    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      emit(const ChangePasswordState(status: ChangePasswordStatus.success));
    } on ApiException catch (e) {
      emit(ChangePasswordState(
        status: ChangePasswordStatus.failure,
        errorMessage: e.errors.isEmpty ? e.message : 'The password could not be changed.',
        errors: e.errors,
      ));
    } on AppException catch (e) {
      emit(ChangePasswordState(status: ChangePasswordStatus.failure, errorMessage: e.message));
    } on Object {
      emit(const ChangePasswordState(
        status: ChangePasswordStatus.failure,
        errorMessage: 'The password could not be changed.',
      ));
    }
  }

  ChangePasswordState? _validate(String current, String next, String confirm) {
    String? message;
    var errors = const <String>[];

    if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
      message = 'Fill in all three fields.';
    } else if (next != confirm) {
      message = 'The new passwords do not match.';
    } else if (next == current) {
      message = 'The new password must be different from the current one.';
    } else {
      final unmet = PasswordPolicy.unmetRules(next);
      if (unmet.isNotEmpty) {
        message = 'The new password does not meet the rules.';
        errors = unmet.map((rule) => rule.label).toList();
      }
    }

    return message == null
        ? null
        : ChangePasswordState(
            status: ChangePasswordStatus.failure,
            errorMessage: message,
            errors: errors,
          );
  }
}
