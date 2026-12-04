/// Errors the data layer raises. Presentation code shows [message] as-is.
///
/// Each subtype is a state a screen draws differently: offline, signed out, no access,
/// coming soon, or a plain error with a retry.
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The server could not be reached (offline, DNS, timeout, 503/504).
class NetworkException extends AppException {
  const NetworkException([super.message = 'No connection to the Kapsons server.']);
}

/// Bad credentials, or a session that can no longer be refreshed.
class UnauthorizedException extends AppException {
  const UnauthorizedException([super.message = 'Your session has expired. Sign in again.']);
}

/// 403: signed in, but this account may not use this feature.
class AccessDeniedException extends AppException {
  const AccessDeniedException([
    super.message = 'You do not have access to this.',
    this.permission,
  ]);

  final String? permission;
}

/// 404, or a record the caller may not see. Screens render it as empty.
class NotFoundException extends AppException {
  const NotFoundException([super.message = 'That was not found.']);
}

/// 409 / 412: the record changed since it was read.
class ConflictException extends AppException {
  const ConflictException([super.message = 'This changed while you were working on it. Reload and try again.']);
}

/// 501 FEATURE_NOT_READY: the route exists, the module behind it does not yet.
class FeatureNotReadyException extends AppException {
  const FeatureNotReadyException(this.module, {this.requiredComponents = const []})
      : super('$module is coming soon.');

  final String module;
  final List<String> requiredComponents;
}

/// Input rejected before it reached the server.
class ValidationException extends AppException {
  const ValidationException(super.message);
}

/// Any other non-success response from the API (including 400 validation failures).
class ApiException extends AppException {
  const ApiException(
    super.message, {
    this.statusCode,
    this.code,
    this.errors = const [],
  });

  final int? statusCode;

  /// The ProblemDetails `code` extension, e.g. `ACCOUNT_LOCKED`.
  final String? code;

  /// Individual validation messages from the ProblemDetails `errors` extension.
  final List<String> errors;
}
