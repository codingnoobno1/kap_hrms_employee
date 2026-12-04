import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small key-value settings (theme choice). Backed by secure storage so the app needs no
/// second storage plugin.
abstract class PreferencesStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SecurePreferencesStore implements PreferencesStore {
  SecurePreferencesStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: 'kapson.pref.$key');
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: 'kapson.pref.$key', value: value);
    } on Object {
      // A preference that fails to save is not worth interrupting anyone over.
    }
  }
}
