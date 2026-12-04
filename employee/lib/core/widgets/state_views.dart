import 'package:flutter/material.dart';

import '../error/app_exception.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import '../utils/formatters.dart';

/// Centred icon, title, message and optional action. Base for every empty/error state.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.color,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? context.palette.textSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: c.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, size: 34, color: c),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(title, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              message!,
              style: theme.textTheme.bodyMedium?.copyWith(color: context.palette.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    this.icon = Icons.inbox_outlined,
    this.title = 'Nothing here yet',
    this.message,
  });

  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) => StateMessage(icon: icon, title: title, message: message);
}

/// Picks the right full-screen state for an [AppException]: offline, coming soon, no access,
/// or a generic error with retry.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({super.key, required this.error, this.onRetry});

  final AppException error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return switch (error) {
      NetworkException() => StateMessage(
          icon: Icons.wifi_off_rounded,
          title: "You're offline",
          message: '${error.message} Check your connection and try again.',
          actionLabel: 'Try again',
          onAction: onRetry,
          color: palette.warning,
        ),
      FeatureNotReadyException(:final module) => StateMessage(
          icon: Icons.hourglass_top_rounded,
          title: 'Coming soon',
          message: '$module is not available yet. It will appear here once HR switches it on.',
          color: palette.info,
        ),
      AccessDeniedException() => StateMessage(
          icon: Icons.lock_outline_rounded,
          title: 'No access',
          message: error.message,
          color: palette.textSecondary,
        ),
      NotFoundException() => StateMessage(
          icon: Icons.search_off_rounded,
          title: 'Not found',
          message: error.message,
        ),
      _ => StateMessage(
          icon: Icons.error_outline_rounded,
          title: 'Something went wrong',
          message: error.message,
          actionLabel: 'Try again',
          onAction: onRetry,
          color: palette.danger,
        ),
    };
  }
}

/// A slim banner shown above content that is stale because the last refresh failed.
/// "Last updated 10:42" today, "Last updated 3 Nov, 10:42" on another day.
String lastUpdatedText(DateTime? updatedAt, {DateTime? now}) {
  if (updatedAt == null) return 'Showing what was loaded last.';
  final n = now ?? DateTime.now();
  final sameDay = n.year == updatedAt.year && n.month == updatedAt.month && n.day == updatedAt.day;
  return 'Last updated ${sameDay ? Fmt.time(updatedAt) : '${Fmt.shortDate(updatedAt)}, ${Fmt.time(updatedAt)}'}.';
}

class InlineBanner extends StatelessWidget {
  const InlineBanner({super.key, required this.message, this.icon, this.color, this.onRetry});

  final String message;
  final IconData? icon;
  final Color? color;
  final VoidCallback? onRetry;

  /// [updatedAt] is when the shown data last came from the server.
  factory InlineBanner.forError(AppException error, {VoidCallback? onRetry, DateTime? updatedAt}) => InlineBanner(
        message: error is NetworkException
            ? "You're offline. ${lastUpdatedText(updatedAt)}"
            : updatedAt == null
                ? error.message
                : '${error.message} ${lastUpdatedText(updatedAt)}',
        icon: error is NetworkException ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
        onRetry: onRetry,
      );

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.palette.warning;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(icon ?? Icons.info_outline, size: 18, color: c),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(message, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c))),
          if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
