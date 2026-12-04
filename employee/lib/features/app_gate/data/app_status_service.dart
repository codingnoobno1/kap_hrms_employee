import 'package:dio/dio.dart';

import '../../../core/json/json_reader.dart';
import '../domain/app_status.dart';

/// Reads `GET discovery/metadata` (no sign-in needed) and decides whether the app may run.
class AppStatusService {
  AppStatusService(this._dio, {required this.currentVersion, required this.defaultUpdateUrl});

  final Dio _dio;

  /// This build's version, e.g. `0.1.0`.
  final Future<String> Function() currentVersion;

  /// Where to get a newer build when the server names none.
  final String defaultUpdateUrl;

  static const maintenanceDefault = 'The Kapsons server is down for maintenance. Try again in a little while.';

  Future<AppStatus> check() async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('api/mobile/v1/discovery/metadata');
    } on DioException catch (e) {
      // 503 is how a server in maintenance answers; anything else (offline, timeout) is
      // left to the screens' own offline handling rather than blocking the app.
      return e.response?.statusCode == 503 ? const AppStatusMaintenance(maintenanceDefault) : const AppStatusOk();
    } on Object {
      return const AppStatusOk();
    }
    return fromMetadata(response.data, await currentVersion(), defaultUpdateUrl);
  }

  /// Pure decision, for tests: `{data: {minimumAppVersion, maintenanceMessage?, updateUrl?}}`.
  static AppStatus fromMetadata(Object? body, String current, String defaultUpdateUrl) {
    final root = JsonReader(body);
    final json = root.objectOrNull('data') ?? root;
    final maintenance = json.stringOrNull('maintenanceMessage')?.trim() ?? '';
    if (maintenance.isNotEmpty) return AppStatusMaintenance(maintenance);

    final minimum = json.stringOrNull('minimumAppVersion')?.trim() ?? '';
    if (minimum.isNotEmpty && current.isNotEmpty && compareVersions(current, minimum) < 0) {
      final url = json.stringOrNull('updateUrl')?.trim() ?? '';
      return AppStatusUpdateRequired(
        currentVersion: current,
        minimumVersion: minimum,
        updateUrl: url.startsWith('http') ? url : defaultUpdateUrl,
      );
    }
    return const AppStatusOk();
  }
}
