import '../entities/auth_session.dart';

/// Session operations. Methods throw `AppException` subclasses on failure.
abstract class AuthRepository {
  /// Emits the session whenever it changes: after sign-in, a password change, a refresh,
  /// and `null` on sign-out or when the session can no longer be refreshed.
  Stream<AuthSession?> get sessionChanges;

  AuthSession? get currentSession;

  /// Loads a stored session at launch, refreshing tokens if they have expired.
  /// Returns `null` when there is no usable session.
  Future<AuthSession?> restoreSession();

  Future<AuthSession> signIn({
    required String userName,
    required String password,
    String? tenant,
  });

  /// Changes the password and returns the session that results (with
  /// `mustChangePassword` cleared).
  Future<AuthSession> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Revokes the refresh token on the server (best effort) and clears local state.
  Future<void> signOut();
}
