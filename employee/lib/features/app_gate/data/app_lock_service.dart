import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../../../core/storage/preferences_store.dart';

/// EMP-004: fingerprint / face (or the phone's PIN) to open the app. The setting lives on
/// this phone only; the server session is unchanged.
class AppLockService {
  AppLockService(this._preferences, [LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  static const _key = 'app_lock';

  /// Time in the background after which reopening asks again.
  static const relockAfter = Duration(seconds: 30);

  final PreferencesStore _preferences;
  final LocalAuthentication _auth;

  /// The phone has a fingerprint, face or screen lock the app can use.
  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } on Object {
      return false;
    }
  }

  Future<bool> isEnabled() async => await _preferences.read(_key) == 'on';

  Future<void> setEnabled(bool on) => _preferences.write(_key, on ? 'on' : 'off');

  /// Shows the system prompt. `true` when the person proved it is them.
  Future<bool> authenticate({String reason = 'Unlock Kapsons HRMS'}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(stickyAuth: true),
      );
    } on PlatformException {
      return false;
    } on Object {
      return false;
    }
  }
}
