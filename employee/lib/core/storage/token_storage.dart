import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_tokens.dart';

/// Holds the current token pair. Reads are served from memory after the first one.
abstract class TokenStorage {
  Future<AuthTokens?> read();
  Future<void> write(AuthTokens tokens);
  Future<void> clear();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage(this._storage);

  static const _key = 'kapson.auth.tokens';

  final FlutterSecureStorage _storage;
  AuthTokens? _cache;
  bool _loaded = false;

  @override
  Future<AuthTokens?> read() async {
    if (_loaded) return _cache;

    final raw = await _storage.read(key: _key);
    _loaded = true;
    if (raw == null) return _cache = null;

    try {
      return _cache = AuthTokens.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      // Unreadable data from an older build: start signed out rather than crash.
      await _storage.delete(key: _key);
      return _cache = null;
    }
  }

  @override
  Future<void> write(AuthTokens tokens) async {
    _cache = tokens;
    _loaded = true;
    await _storage.write(key: _key, value: jsonEncode(tokens.toJson()));
  }

  @override
  Future<void> clear() async {
    _cache = null;
    _loaded = true;
    await _storage.delete(key: _key);
  }
}
