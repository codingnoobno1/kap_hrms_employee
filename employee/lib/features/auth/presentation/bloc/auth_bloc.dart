import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// App-wide session state. The router redirects on it.
///
/// Sign-in and change-password run in their own cubits; their results reach this bloc
/// through [AuthRepository.sessionChanges], as does a sign-out forced by a failed refresh.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthRepository repository})
      : _repository = repository,
        super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthSignOutRequested>(_onSignOutRequested);
  }

  final AuthRepository _repository;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    AuthSession? restored;
    try {
      restored = await _repository.restoreSession();
    } on Object {
      restored = null;
    }
    emit(AuthState.fromSession(restored));

    await emit.forEach<AuthSession?>(
      _repository.sessionChanges,
      onData: AuthState.fromSession,
    );
  }

  Future<void> _onSignOutRequested(AuthSignOutRequested event, Emitter<AuthState> emit) async {
    await _repository.signOut();
    // The repository also emits null on sessionChanges; emitting here keeps sign-out
    // immediate even if nothing is listening yet.
    emit(const AuthState.unauthenticated());
  }
}
