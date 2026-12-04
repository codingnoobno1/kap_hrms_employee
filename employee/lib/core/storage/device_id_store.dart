import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A random identifier for this install, sent with token requests so the server can
/// tie refresh tokens to a device.
abstract class DeviceIdStore {
  Future<String> get deviceId;
}

class SecureDeviceIdStore implements DeviceIdStore {
  SecureDeviceIdStore(this._storage);

  static const _key = 'kapson.device_id';

  final FlutterSecureStorage _storage;
  String? _cached;

  @override
  Future<String> get deviceId async {
    if (_cached != null) return _cached!;

    var id = await _storage.read(key: _key);
    if (id == null || id.isEmpty) {
      final random = Random.secure();
      id = List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      await _storage.write(key: _key, value: id);
    }
    return _cached = id;
  }
}
