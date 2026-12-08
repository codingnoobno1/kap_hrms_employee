import 'dart:async';

import '../../../../core/config/app_config.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/token_refresher.dart';
import '../../../../core/storage/device_id_store.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/token_response.dart';

class AuthRepositoryImpl implements AuthRepository, TokenRefresher {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required AuthLocalDataSource local,
    required TokenStorage tokenStorage,
    required DeviceIdStore deviceIdStore,
    required AppConfig config,
    DateTime Function()? clock,
  })  : _remote = remote,
        _local = local,
        _tokens = tokenStorage,
        _deviceIds = deviceIdStore,
        _config = config,
        _now = clock ?? (() => DateTime.now().toUtc());

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;
  final TokenStorage _tokens;
  final DeviceIdStore _deviceIds;
  final AppConfig _config;
  final DateTime Function() _now;

  final _controller = StreamController<AuthSession?>.broadcast();
  AuthSession? _session;

  @override
  Stream<AuthSession?> get sessionChanges => _controller.stream;

  @override
  AuthSession? get currentSession => _session;

  @override
  Future<AuthSession?> restoreSession() async {
    final tokens = await _tokens.read();
    final session = await _local.readSession();

    if (tokens == null || session == null) {
      await _clearLocal(notify: false);
      return null;
    }

    _session = session;
    if (!tokens.isExpiredAt(_now())) return session;

    try {
      final issued = await _remote.refresh(
        refreshToken: tokens.refreshToken,
        deviceId: await _deviceIds.deviceId,
      );
      return await _accept(issued, userName: session.userName, notify: false);
    } on NetworkException {
      // Offline at launch: keep the session. The next request refreshes when it can.
      return session;
    } on AppException {
      await _clearLocal(notify: false);
      return null;
    }
  }

  @override
  Future<AuthSession> signIn({
    required String userName,
    required String password,
    String? tenant,
  }) async {
    // Usernames never contain spaces, but phone keyboards add one after a full stop.
    final cleanUserName = userName.replaceAll(RegExp(r'\s'), '');
    if (cleanUserName.isEmpty || password.isEmpty) {
      throw const ValidationException('Enter your username and password.');
    }

    final issued = tenant == null
        ? await _remote.issueToken(
            userName: cleanUserName,
            password: password,
            deviceId: await _deviceIds.deviceId,
          )
        : await _remote.issueToken(
            userName: cleanUserName,
            password: password,
            deviceId: await _deviceIds.deviceId,
            tenant: tenant,
          );
    return _accept(issued, userName: cleanUserName);
  }

  @override
  Future<AuthSession> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final userName = _session?.userName ?? '';
    final TokenResponse? issued;
    try {
      issued = await _remote.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        deviceId: await _deviceIds.deviceId,
      );
    } on UnauthorizedException {
      // Still 401 after the interceptor's refresh: the session is over, back to sign-in.
      await _clearLocal(notify: true);
      rethrow;
    }

    if (issued != null) return _accept(issued, userName: userName);

    // The server accepted the change without issuing tokens. Its older refresh tokens may
    // now be revoked, so sign in again with the new password.
    if (userName.isNotEmpty) return signIn(userName: userName, password: newPassword);

    final fresh = await refreshAccessToken();
    if (fresh == null || _session == null) throw const UnauthorizedException();
    return _session!;
  }

  @override
  Future<void> signOut() async {
    final tokens = await _tokens.read();
    if (tokens != null) {
      try {
        await _remote.revoke(accessToken: tokens.accessToken, refreshToken: tokens.refreshToken);
      } on AppException {
        // Best effort: being offline must not leave the tokens on the device.
      }
    }
    await _clearLocal(notify: true);
  }

  @override
  Future<String?> refreshAccessToken() async {
    final tokens = await _tokens.read();
    if (tokens == null) return null;

    try {
      final issued = await _remote.refresh(
        refreshToken: tokens.refreshToken,
        deviceId: await _deviceIds.deviceId,
      );
      await _accept(issued, userName: _session?.userName ?? '');
      return issued.accessToken;
    } on NetworkException {
      return null;
    } on AppException {
      // The refresh token is dead: the session is over.
      await _clearLocal(notify: true);
      return null;
    }
  }

  Future<AuthSession> _accept(
    TokenResponse issued, {
    required String userName,
    bool notify = true,
  }) async {
    // This app only opens for the portals it was built for.
    final portal = issued.portal;
    if (portal.isNotEmpty &&
        !_config.allowedPortals.any((p) => p.toLowerCase() == portal.toLowerCase())) {
      throw ApiException('This is a $portal account. It does not sign in to this app.');
    }

    final previous = await _tokens.read();
    await _tokens.write(
      issued.toTokens(now: _now(), previousRefreshToken: previous?.refreshToken),
    );

    final session = issued.toSession(userName: userName);
    await _local.writeSession(session);
    _session = session;
    if (notify) _controller.add(session);
    return session;
  }

  /// Ends the session locally after the server refused a request even with fresh tokens.
  Future<void> expireSession() async {
    if (_session == null && await _tokens.read() == null) return;
    await _clearLocal(notify: true);
  }

  Future<void> _clearLocal({required bool notify}) async {
    await _tokens.clear();
    await _local.clear();
    _session = null;
    if (notify) _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
