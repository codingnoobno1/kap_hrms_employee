import 'package:dio/dio.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/network/problem_details.dart';
import '../models/token_response.dart';

/// Calls `api/mobile/v1/auth/*`.
abstract class AuthRemoteDataSource {
  Future<TokenResponse> issueToken({
    required String userName,
    required String password,
    required String deviceId,
    String? tenant,
  });

  Future<TokenResponse> refresh({required String refreshToken, required String deviceId});

  Future<void> revoke({
    required String accessToken,
    required String refreshToken,
    bool allDevices = false,
  });

  /// Returns new tokens when the server issues them (200), or `null` on 204.
  Future<TokenResponse?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String deviceId,
  });
}

class DioAuthRemoteDataSource implements AuthRemoteDataSource {
  /// [authClient] has no auth interceptor (token endpoints are anonymous, and a refresh must
  /// never trigger another refresh). [apiClient] adds and refreshes the bearer token.
  DioAuthRemoteDataSource({required Dio authClient, required Dio apiClient})
      : _auth = authClient,
        _api = apiClient;

  static const _base = 'api/mobile/v1/auth';

  final Dio _auth;
  final Dio _api;

  @override
  Future<TokenResponse> issueToken({
    required String userName,
    required String password,
    required String deviceId,
    String? tenant,
  }) async {
    final isEmail = userName.contains('@');
    final effectiveTenant = (tenant == null || tenant.isEmpty) ? 'kapson' : tenant;
    final payload = <String, dynamic>{
      'password': password,
      'deviceId': deviceId,
      if (isEmail) ...{
        'tenant': effectiveTenant,
        'email': userName,
        'userName': userName,
      } else
        'userName': userName,
    };
    try {
      final response = await _auth.post<Map<String, dynamic>>(
        '$_base/token',
        data: payload,
      );
      return _parseTokens(response.data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;

      // Unknown user and wrong password look the same on purpose.
      if (status == 400 || status == 401) {
        throw const UnauthorizedException('That username and password do not match.');
      }

      // 403 (no mobile access / disabled) and 423 (locked out): the credentials were right,
      // so say exactly what is wrong.
      if (status == 403 || status == 423) {
        final problem = ProblemDetails.fromResponseData(e.response?.data);
        throw ApiException(
          problem.message ?? 'This account cannot sign in to the app.',
          statusCode: status,
          code: problem.code,
        );
      }

      throw mapDioException(e, fallbackMessage: 'Could not sign in right now. Try again shortly.');
    }
  }

  @override
  Future<TokenResponse> refresh({required String refreshToken, required String deviceId}) async {
    try {
      final response = await _auth.post<Map<String, dynamic>>(
        '$_base/refresh',
        data: {'refreshToken': refreshToken, 'deviceId': deviceId},
      );
      return _parseTokens(response.data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        throw const UnauthorizedException();
      }
      throw mapDioException(e);
    }
  }

  @override
  Future<void> revoke({
    required String accessToken,
    required String refreshToken,
    bool allDevices = false,
  }) async {
    try {
      await _auth.post<void>(
        '$_base/revoke',
        data: {'refreshToken': refreshToken, 'allDevices': allDevices},
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<TokenResponse?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String deviceId,
  }) async {
    try {
      final response = await _api.post<dynamic>(
        '$_base/change-password',
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
          'deviceId': deviceId,
        },
      );
      final data = response.data;
      if (response.statusCode == 204 || data is! Map<String, dynamic>) return null;
      final tokens = TokenResponse.fromJson(data);
      return tokens.accessToken.isEmpty ? null : tokens;
    } on DioException catch (e) {
      throw mapDioException(e, fallbackMessage: 'The password could not be changed.');
    }
  }

  TokenResponse _parseTokens(Map<String, dynamic>? data) {
    final tokens = data == null ? null : TokenResponse.fromJson(data);
    if (tokens == null || tokens.accessToken.isEmpty) {
      throw const ApiException('The server did not return a usable sign-in.');
    }
    return tokens;
  }
}
