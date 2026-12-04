import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/config/app_config.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/core/storage/auth_tokens.dart';
import 'package:kapson_hrms/core/storage/device_id_store.dart';
import 'package:kapson_hrms/core/storage/token_storage.dart';
import 'package:kapson_hrms/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:kapson_hrms/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:kapson_hrms/features/auth/data/models/token_response.dart';
import 'package:kapson_hrms/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:kapson_hrms/features/auth/domain/entities/auth_session.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements AuthRemoteDataSource {}

class _MemoryTokens implements TokenStorage {
  AuthTokens? value;
  @override
  Future<AuthTokens?> read() async => value;
  @override
  Future<void> write(AuthTokens tokens) async => value = tokens;
  @override
  Future<void> clear() async => value = null;
}

class _MemoryLocal implements AuthLocalDataSource {
  AuthSession? value;
  @override
  Future<AuthSession?> readSession() async => value;
  @override
  Future<void> writeSession(AuthSession session) async => value = session;
  @override
  Future<void> clear() async => value = null;
}

class _FixedDeviceId implements DeviceIdStore {
  @override
  Future<String> get deviceId async => 'device-1';
}

TokenResponse _issued({bool mustChange = false, String portal = 'Employee', String access = 'a1'}) =>
    TokenResponse(
      accessToken: access,
      refreshToken: 'r1',
      expiresIn: 1800,
      mustChangePassword: mustChange,
      displayName: 'Asha Rao',
      portal: portal,
    );

void main() {
  late _MockRemote remote;
  late _MemoryTokens tokens;
  late _MemoryLocal local;
  late AuthRepositoryImpl repository;
  final now = DateTime.utc(2026, 11, 3, 9);

  setUp(() {
    remote = _MockRemote();
    tokens = _MemoryTokens();
    local = _MemoryLocal();
    repository = AuthRepositoryImpl(
      remote: remote,
      local: local,
      tokenStorage: tokens,
      deviceIdStore: _FixedDeviceId(),
      config: const AppConfig(baseUrl: 'https://example.test/'),
      clock: () => now,
    );
  });

  test('signIn strips whitespace from the username and stores the session', () async {
    when(() => remote.issueToken(userName: 'emp.1003', password: 'pw', deviceId: 'device-1'))
        .thenAnswer((_) async => _issued(mustChange: true));

    final emitted = expectLater(repository.sessionChanges, emits(isA<AuthSession>()));
    final session = await repository.signIn(userName: ' emp. 1003 ', password: 'pw');

    expect(session.userName, 'emp.1003');
    expect(session.mustChangePassword, isTrue);
    expect(tokens.value?.accessToken, 'a1');
    expect(tokens.value?.expiresAt, now.add(const Duration(seconds: 1800)));
    expect(local.value, session);
    await emitted;
  });

  test('signIn refuses a portal this app does not serve', () async {
    when(() => remote.issueToken(userName: 'admin', password: 'pw', deviceId: 'device-1'))
        .thenAnswer((_) async => _issued(portal: 'Platform'));

    await expectLater(
      repository.signIn(userName: 'admin', password: 'pw'),
      throwsA(isA<ApiException>()),
    );
    expect(tokens.value, isNull);
  });

  test('changePassword uses the tokens the server returns', () async {
    when(() => remote.issueToken(userName: 'emp1003', password: 'old', deviceId: 'device-1'))
        .thenAnswer((_) async => _issued(mustChange: true));
    when(() => remote.changePassword(
          currentPassword: 'old',
          newPassword: 'N3w-Passw0rd!',
          deviceId: 'device-1',
        )).thenAnswer((_) async => _issued(access: 'a2'));

    await repository.signIn(userName: 'emp1003', password: 'old');
    final session =
        await repository.changePassword(currentPassword: 'old', newPassword: 'N3w-Passw0rd!');

    expect(session.mustChangePassword, isFalse);
    expect(tokens.value?.accessToken, 'a2');
  });

  test('changePassword signs in again when the server returns no tokens', () async {
    when(() => remote.issueToken(userName: 'emp1003', password: 'old', deviceId: 'device-1'))
        .thenAnswer((_) async => _issued(mustChange: true));
    when(() => remote.issueToken(
          userName: 'emp1003',
          password: 'N3w-Passw0rd!',
          deviceId: 'device-1',
        )).thenAnswer((_) async => _issued(access: 'a3'));
    when(() => remote.changePassword(
          currentPassword: 'old',
          newPassword: 'N3w-Passw0rd!',
          deviceId: 'device-1',
        )).thenAnswer((_) async => null);

    await repository.signIn(userName: 'emp1003', password: 'old');
    final session =
        await repository.changePassword(currentPassword: 'old', newPassword: 'N3w-Passw0rd!');

    expect(session.mustChangePassword, isFalse);
    expect(tokens.value?.accessToken, 'a3');
  });

  test('changePassword returning 401 ends the session', () async {
    when(() => remote.issueToken(userName: 'emp1003', password: 'old', deviceId: 'device-1'))
        .thenAnswer((_) async => _issued(mustChange: true));
    when(() => remote.changePassword(
          currentPassword: 'old',
          newPassword: 'N3w-Passw0rd!',
          deviceId: 'device-1',
        )).thenThrow(const UnauthorizedException());

    await repository.signIn(userName: 'emp1003', password: 'old');
    final emitted = expectLater(repository.sessionChanges, emits(isNull));

    await expectLater(
      repository.changePassword(currentPassword: 'old', newPassword: 'N3w-Passw0rd!'),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(tokens.value, isNull);
    await emitted;
  });

  test('a refresh rejected by the server ends the session', () async {
    tokens.value = AuthTokens(accessToken: 'old', refreshToken: 'r0', expiresAt: now);
    local.value = const AuthSession(userName: 'emp1003', displayName: 'Asha', portal: 'Employee');
    when(() => remote.refresh(refreshToken: 'r0', deviceId: 'device-1'))
        .thenThrow(const UnauthorizedException());

    final emitted = expectLater(repository.sessionChanges, emits(isNull));
    expect(await repository.refreshAccessToken(), isNull);
    expect(tokens.value, isNull);
    expect(local.value, isNull);
    await emitted;
  });

  test('restoreSession keeps the session when offline', () async {
    final stored =
        const AuthSession(userName: 'emp1003', displayName: 'Asha', portal: 'Employee');
    tokens.value = AuthTokens(accessToken: 'old', refreshToken: 'r0', expiresAt: now);
    local.value = stored;
    when(() => remote.refresh(refreshToken: 'r0', deviceId: 'device-1'))
        .thenThrow(const NetworkException());

    expect(await repository.restoreSession(), stored);
    expect(tokens.value, isNotNull);
  });
}
