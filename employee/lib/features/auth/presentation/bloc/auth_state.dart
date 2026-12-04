part of 'auth_bloc.dart';

enum AuthStatus {
  /// Still restoring the stored session at launch.
  unknown,
  unauthenticated,

  /// Signed in, but the account must set a new password before using the app.
  passwordChangeRequired,
  authenticated,
}

final class AuthState extends Equatable {
  const AuthState._(this.status, [this.session]);

  const AuthState.unknown() : this._(AuthStatus.unknown);

  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated);

  factory AuthState.fromSession(AuthSession? session) {
    if (session == null) return const AuthState.unauthenticated();
    return AuthState._(
      session.mustChangePassword ? AuthStatus.passwordChangeRequired : AuthStatus.authenticated,
      session,
    );
  }

  final AuthStatus status;
  final AuthSession? session;

  @override
  List<Object?> get props => [status, session];
}
