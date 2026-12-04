import 'package:equatable/equatable.dart';

/// What the server's discovery metadata says about this copy of the app (EMP-005).
sealed class AppStatus extends Equatable {
  const AppStatus();

  @override
  List<Object?> get props => const [];
}

/// Usable, or the server could not be asked (offline screens handle that case).
final class AppStatusOk extends AppStatus {
  const AppStatusOk();
}

/// This version is older than the server accepts.
final class AppStatusUpdateRequired extends AppStatus {
  const AppStatusUpdateRequired({required this.currentVersion, required this.minimumVersion, required this.updateUrl});

  final String currentVersion;
  final String minimumVersion;
  final String updateUrl;

  @override
  List<Object?> get props => [currentVersion, minimumVersion, updateUrl];
}

/// HR has taken the server down for maintenance.
final class AppStatusMaintenance extends AppStatus {
  const AppStatusMaintenance(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Compares dotted versions numerically ("0.10.0" > "0.9.3"). Build suffixes (`+12`,
/// `-beta`) are ignored; missing parts count as 0. Returns <0, 0 or >0.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .trim()
      .split(RegExp(r'[+\-\s]'))
      .first
      .split('.')
      .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
      .toList();
  final x = parts(a);
  final y = parts(b);
  for (var i = 0; i < (x.length > y.length ? x.length : y.length); i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}
