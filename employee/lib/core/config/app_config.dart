/// Build-time settings for the app.
///
/// Override the server with `--dart-define=API_BASE_URL=https://example.com`.
class AppConfig {
  const AppConfig({
    required this.baseUrl,
    this.updateUrl = defaultUpdateUrl,
    this.allowedPortals = const ['Employee', 'Candidate', 'Hr'],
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
        updateUrl: const String.fromEnvironment('UPDATE_URL', defaultValue: defaultUpdateUrl),
      );

  /// The app's download page on the live Kapson server, used when the server asks for a newer
  /// version and names no address of its own.
  static const defaultUpdateUrl = 'https://app-kapson-dev-um4u7q.azurewebsites.net/download';

  final String updateUrl;

  /// Always ends with `/`, so relative paths such as `api/mobile/v1/...` resolve under it.
  final String baseUrl;

  /// Portals this app accepts. Matches the MAUI employee app.
  final List<String> allowedPortals;

  final Duration connectTimeout;
  final Duration receiveTimeout;

  static String _withTrailingSlash(String url) => url.endsWith('/') ? url : '$url/';
}
