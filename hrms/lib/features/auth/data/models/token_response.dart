import '../../../../core/storage/auth_tokens.dart';
import '../../domain/entities/auth_session.dart';

/// Mirrors the API's `TokenResponse` (camelCase JSON).
class TokenResponse {
  const TokenResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    required this.mustChangePassword,
    required this.displayName,
    required this.portal,
    this.tokenType = 'Bearer',
    this.tenantKey,
    this.permissions = const [],
  });

  factory TokenResponse.fromJson(Map<String, dynamic> json) => TokenResponse(
        accessToken: json['accessToken'] as String? ?? '',
        refreshToken: json['refreshToken'] as String? ?? '',
        tokenType: json['tokenType'] as String? ?? 'Bearer',
        expiresIn: (json['expiresIn'] as num?)?.toInt() ?? 1800,
        mustChangePassword: json['mustChangePassword'] as bool? ?? false,
        displayName: json['displayName'] as String? ?? '',
        tenantKey: json['tenantKey'] as String?,
        portal: json['portal'] as String? ?? '',
        permissions: (json['permissions'] as List<dynamic>? ?? const []).whereType<String>().toList(),
      );

  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresIn;
  final bool mustChangePassword;
  final String displayName;
  final String? tenantKey;
  final String portal;
  final List<String> permissions;

  /// [previousRefreshToken] is kept when the server does not rotate the refresh token.
  AuthTokens toTokens({required DateTime now, String? previousRefreshToken}) => AuthTokens(
        accessToken: accessToken,
        refreshToken: refreshToken.isEmpty ? (previousRefreshToken ?? '') : refreshToken,
        expiresAt: now.add(Duration(seconds: expiresIn)),
      );

  AuthSession toSession({required String userName}) => AuthSession(
        userName: userName,
        displayName: displayName,
        portal: portal,
        tenantKey: tenantKey,
        permissions: permissions,
        mustChangePassword: mustChangePassword,
      );
}
