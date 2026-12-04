import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';

/// A coloured KPI card: icon, label, big value. Height grows with text scale.
class KpiTile extends StatelessWidget {
  const KpiTile({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    this.unit,
    this.onTap,
    this.outlined = false,
    this.unavailableReason,
  });

  final String label;
  final String value;
  final String? unit;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;

  /// White card with a coloured value (Attendance tiles) instead of a tinted gradient (Home).
  final bool outlined;

  /// EW-035: when set, the tile is greyed out with an em dash and this explanation.
  final String? unavailableReason;

  bool get _unavailable => unavailableReason != null && unavailableReason!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppRadius.lg);
    final unavailable = _unavailable;
    final color = unavailable ? palette.textSecondary : this.color;
    final value = unavailable ? '—' : this.value;
    final unit = unavailable ? null : this.unit;

    final decoration = outlined
        ? BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: radius,
            border: Border.all(color: palette.border),
          )
        : BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(alpha: dark ? 0.28 : 0.16),
                color.withValues(alpha: dark ? 0.16 : 0.30),
              ],
            ),
          );

    return Semantics(
      button: onTap != null && !unavailable,
      label: unavailable ? '$label: not available. $unavailableReason' : '$label: $value${unit == null ? '' : ' $unit'}',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: unavailable ? null : onTap,
          child: Ink(
            decoration: decoration,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: outlined ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (outlined)
                  Icon(icon, color: color, size: 26)
                else
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                SizedBox(height: outlined ? AppSpacing.xs : AppSpacing.md),
                if (!outlined)
                  Text(label, style: theme.textTheme.labelMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: value),
                    if (unit != null && unit.isNotEmpty)
                      TextSpan(text: ' $unit', style: theme.textTheme.labelMedium),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: outlined ? color : palette.textPrimary,
                  ),
                ),
                if (outlined)
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(color: palette.textSecondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (unavailable)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Text(
                      unavailableReason!.trim(),
                      textAlign: outlined ? TextAlign.center : TextAlign.start,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary, fontStyle: FontStyle.italic),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lays tiles out two per row; each row is as tall as its tallest tile.
class KpiGrid extends StatelessWidget {
  const KpiGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: AppSpacing.md));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: children[i]),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
          ],
        ),
      ));
    }
    return Column(children: rows);
  }
}

/// Picks an icon for a server KPI key.
IconData iconForKpi(String key) {
  final k = key.toLowerCase();
  if (k.contains('present')) return Icons.event_available_rounded;
  if (k.contains('absent')) return Icons.cancel_outlined;
  if (k.contains('half')) return Icons.hourglass_bottom_rounded;
  if (k.contains('holiday')) return Icons.beach_access_outlined;
  if (k.contains('leave') || k.contains('balance')) return Icons.bar_chart_rounded;
  if (k.contains('pending') || k.contains('request')) return Icons.pending_actions_rounded;
  if (k.contains('pass') || k.contains('gate')) return Icons.badge_outlined;
  if (k.contains('late')) return Icons.schedule_rounded;
  if (k.contains('interview')) return Icons.event_note_rounded;
  if (k.contains('job') || k.contains('opening')) return Icons.work_outline_rounded;
  if (k.contains('applic') || k.contains('candidate')) return Icons.people_outline_rounded;
  if (k.contains('perform') || k.contains('rating')) return Icons.star_rounded;
  return Icons.insights_rounded;
}
