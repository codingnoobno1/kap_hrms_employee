import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/storage/preferences_store.dart';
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

/// Runs the unified sign-in form (Admin / HR, Employee, and Candidate temporary onboarding login).
class SignInCubit extends Cubit<SignInState> {
  SignInCubit(this._repository, [this._prefs]) : super(const SignInState());

  final AuthRepository _repository;
  final PreferencesStore? _prefs;

  static const rememberedUserKey = 'auth.remembered_username';
  static const rememberedProfileKey = 'auth.remembered_profile';

  Future<void> submit({
    required String userName,
    required String password,
    String? tenant,
    String? profile,
    bool rememberMe = false,
  }) async {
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
      if (tenant == null) {
        await _repository.signIn(userName: userName, password: password);
      } else {
        await _repository.signIn(userName: userName, password: password, tenant: tenant);
      }
      if (_prefs != null) {
        await _prefs.write(rememberedUserKey, rememberMe ? userName.trim() : '');
        if (profile != null) {
          await _prefs.write(rememberedProfileKey, profile);
        }
      }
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
