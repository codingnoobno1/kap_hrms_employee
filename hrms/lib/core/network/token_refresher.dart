/// Implemented by whoever owns the session (the auth repository), so the network layer can
/// refresh tokens without depending on a feature.
abstract class TokenRefresher {
  /// Refreshes the token pair. Returns the new access token, or `null` when the session
  /// could not be refreshed (the implementation decides whether that signs the user out).
  Future<String?> refreshAccessToken();
}
