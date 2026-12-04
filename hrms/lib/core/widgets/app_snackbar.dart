import 'package:flutter/material.dart';

import '../error/app_exception.dart';
import '../theme/app_tokens.dart';

/// Consistent snackbars. Each call replaces the one showing.
abstract final class AppSnackbar {
  static void success(BuildContext context, String message) =>
      _show(context, message, Icons.check_circle_rounded, AppColors.success);

  static void error(BuildContext context, String message) =>
      _show(context, message, Icons.error_rounded, AppColors.danger);

  static void info(BuildContext context, String message) =>
      _show(context, message, Icons.info_rounded, AppColors.info);

  /// Shows an [AppException] with the wording its type deserves.
  static void exception(BuildContext context, AppException error) => switch (error) {
        NetworkException() => _show(context, error.message, Icons.wifi_off_rounded, AppColors.warning),
        FeatureNotReadyException(:final module) =>
          _show(context, '$module is coming soon.', Icons.hourglass_top_rounded, AppColors.info),
        _ => AppSnackbar.error(context, error.message),
      };

  static void _show(BuildContext context, String message, IconData icon, Color color) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(message)),
          ],
        ),
      ));
  }
}
