import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../domain/repositories/auth_repository.dart';

enum SignInStatus { idle, submitting, success, failure }

final class SignInState extends Equatable {
  const SignInState({this.status = SignInStatus.idle, this.errorMessage});

  final SignInStatus status;
  final String? errorMessage;

  bool get isSubmitting => status == SignInStatus.submitting;

  @override
  List<Object?> get props => [status, errorMessage];
}

/// Runs the sign-in form. On success the [AuthRepository] publishes the new session and
/// the router moves on; this cubit only reports progress and errors.
class SignInCubit extends Cubit<SignInState> {
  SignInCubit(this._repository) : super(const SignInState());

  final AuthRepository _repository;

  Future<void> submit({required String userName, required String password}) async {
    if (state.isSubmitting) return;

    if (userName.trim().isEmpty || password.isEmpty) {
      emit(const SignInState(
        status: SignInStatus.failure,
        errorMessage: 'Enter your username and password.',
      ));
      return;
    }

    emit(const SignInState(status: SignInStatus.submitting));
    try {
      await _repository.signIn(userName: userName, password: password);
      emit(const SignInState(status: SignInStatus.success));
    } on AppException catch (e) {
      emit(SignInState(status: SignInStatus.failure, errorMessage: e.message));
    } on Object {
      emit(const SignInState(
        status: SignInStatus.failure,
        errorMessage: 'Could not sign in right now. Try again shortly.',
      ));
    }
  }
}
