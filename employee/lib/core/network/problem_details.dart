/// RFC 7807 problem response as the Kapsons API returns it, with its extensions.
class ProblemDetails {
  const ProblemDetails({
    this.title,
    this.detail,
    this.status,
    this.code,
    this.module,
    this.permission,
    this.errors = const [],
    this.requiredComponents = const [],
  });

  /// Parses a response body; returns an empty instance for anything that is not a JSON object.
  factory ProblemDetails.fromResponseData(Object? data) {
    if (data is! Map) return const ProblemDetails();

    return ProblemDetails(
      title: _string(data['title']),
      detail: _string(data['detail']),
      status: data['status'] is int ? data['status'] as int : null,
      code: _string(data['code']),
      module: _string(data['module']),
      permission: _string(data['permission']),
      errors: _errors(data['errors']),
      requiredComponents: data['requiredComponents'] is List
          ? (data['requiredComponents'] as List).whereType<String>().toList()
          : const [],
    );
  }

  final String? title;
  final String? detail;
  final int? status;
  final String? code;
  final String? module;
  final String? permission;
  final List<String> errors;
  final List<String> requiredComponents;

  /// The most specific human-readable message, if any.
  String? get message => detail ?? title;

  static String? _string(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  /// `errors` is a list of strings on change-password, and the usual
  /// `{field: [messages]}` map on ASP.NET model validation failures.
  static List<String> _errors(Object? value) {
    if (value is List) {
      return value.whereType<String>().toList();
    }
    if (value is Map) {
      return value.values
          .expand((v) => v is List ? v.whereType<String>() : <String>[if (v is String) v])
          .toList();
    }
    return const [];
  }
}
