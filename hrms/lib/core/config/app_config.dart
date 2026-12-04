/// Build-time settings for the app.
///
/// Override the server with `--dart-define=API_BASE_URL=https://example.com`.
class AppConfig {
  const AppConfig({
    required this.baseUrl,
    this.allowedPortals = const ['Hr'],
    this.connectTimeout = const Duration(seconds: 20),
    this.receiveTimeout = const Duration(seconds: 30),
  });

  factory AppConfig.fromEnvironment() => AppConfig(
        baseUrl: _withTrailingSlash(
          const String.fromEnvironment(
            'API_BASE_URL',
            defaultValue: 'https://app-kapson-hrms-dev-um4u7q.azurewebsites.net',
          ),
        ),
      );

  /// Always ends with `/`, so relative paths such as `api/mobile/v1/...` resolve under it.
  final String baseUrl;

  /// Portals this app accepts. HR accounts only, as in the MAUI HR app
  /// (`Vispl.HRManagement.Mobile`, `AllowedPortals = ["Hr"]`). Employees use the employee app.
  final List<String> allowedPortals;

  final Duration connectTimeout;
  final Duration receiveTimeout;

  static String _withTrailingSlash(String url) => url.endsWith('/') ? url : '$url/';
}
