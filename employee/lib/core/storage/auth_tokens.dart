import 'package:equatable/equatable.dart';

/// The bearer token pair the mobile API issues.
class AuthTokens extends Equatable {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  factory AuthTokens.fromJson(Map<String, dynamic> json) => AuthTokens(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
        expiresAt: DateTime.parse(json['expiresAt'] as String),
      );

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  /// Treats the token as expired 30 seconds early so a request is not sent with a token
  /// that dies in flight.
  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt.subtract(const Duration(seconds: 30)));

  bool get isExpired => isExpiredAt(DateTime.now().toUtc());

  Map<String, dynamic> toJson() => {
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };

  @override
  List<Object?> get props => [accessToken, refreshToken, expiresAt];
}
