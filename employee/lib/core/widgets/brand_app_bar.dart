import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';

/// The KAPSONS wordmark app bar used on tab roots, with an optional bell.
class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandAppBar({super.key, this.title, this.actions = const []});

  /// Shown under the wordmark when given (the tab name).
  final String? title;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      toolbarHeight: 64,
      titleSpacing: AppSpacing.page,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'KAPSONS',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.5),
          ),
          Text(
            title ?? 'DOOR TO GLOBAL FASHION',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: context.palette.textSecondary,
              letterSpacing: title == null ? 1.2 : 0.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: [...actions, const SizedBox(width: AppSpacing.sm)],
    );
  }
}

/// A circular icon button with an optional count badge (the bell).
class BadgeIconButton extends StatelessWidget {
  const BadgeIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.count = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: IconButton.filledTonal(
          tooltip: count > 0 ? '$tooltip ($count unread)' : tooltip,
          style: IconButton.styleFrom(backgroundColor: context.palette.surfaceMuted),
          onPressed: onPressed,
          icon: Badge(
            isLabelVisible: count > 0,
            backgroundColor: context.palette.accent,
            label: Text(count > 99 ? '99+' : '$count'),
            child: Icon(icon, color: context.palette.textPrimary),
          ),
        ),
      );
}
