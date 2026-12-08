import 'package:equatable/equatable.dart';

/// Who is signed in. Tokens are kept separately in `TokenStorage`.
class AuthSession extends Equatable {
  const AuthSession({
    required this.userName,
    required this.displayName,
    required this.portal,
    this.tenantKey,
    this.permissions = const [],
    this.mustChangePassword = false,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
        userName: json['userName'] as String? ?? '',
        displayName: json['displayName'] as String? ?? '',
        portal: json['portal'] as String? ?? '',
        tenantKey: json['tenantKey'] as String?,
        permissions: (json['permissions'] as List<dynamic>? ?? const []).cast<String>(),
        mustChangePassword: json['mustChangePassword'] as bool? ?? false,
      );

  /// The username typed at sign-in (whitespace removed). Used to sign in again after a
  /// password change if the server does not return new tokens.
  final String userName;
  final String displayName;
  final String portal;
  final String? tenantKey;
  final List<String> permissions;
  final bool mustChangePassword;

  bool hasPermission(String permission) =>
      permissions.any((p) => p.toUpperCase() == permission.toUpperCase());

  /// HR / Admin users get the recruitment Home dashboard, Manage (Jobs / Applicants / Shortlisted),
  /// Interview Status and Admin Drawer.
  bool get isHr =>
      hasPermission('RECRUITMENT.VIEW') || portal.toLowerCase() == 'hr';

  /// Shortlisted candidates logging in with their temporary onboarding ID / email start directly
  /// on the 9-step Employee Onboarding wizard.
  bool get isCandidate => portal.toLowerCase() == 'candidate';

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'displayName': displayName,
        'portal': portal,
        'tenantKey': tenantKey,
        'permissions': permissions,
        'mustChangePassword': mustChangePassword,
      };

  @override
  List<Object?> get props =>
      [userName, displayName, portal, tenantKey, permissions, mustChangePassword];
}
