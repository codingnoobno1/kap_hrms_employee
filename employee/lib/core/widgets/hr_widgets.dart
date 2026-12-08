import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';

/// Recruitment status colours matching references `35`–`41`.
abstract final class HrStatusColors {
  static const active = Color(0xFFEE5D63);
  static const shortlisted = Color(0xFF4CAF50);
  static const draft = Color(0xFFF2AA4C);
  static const inactive = Color(0xFF3E6AE1);
  static const expired = Color(0xFFB71C1C);
  static const rejected = Color(0xFF757575);
  static const cyanAction = Color(0xFF17A2B8);
  static const amberAction = Color(0xFFF2AA4C);
  static const danger = Color(0xFFE53935);
  static const rating = Color(0xFFF5A623);

  static Color? of(String label) {
    switch (label.trim().toLowerCase()) {
      case 'active':
      case 'published':
      case 'open':
        return active;
      case 'shortlisted':
      case 'selected':
      case 'hired':
      case 'approved':
        return shortlisted;
      case 'draft':
      case 'pending':
      case 'screening':
      case 'interview':
      case 'offered':
        return draft;
      case 'inactive':
      case 'paused':
      case 'on-hold':
      case 'applied':
        return inactive;
      case 'expired':
      case 'closed':
        return expired;
      case 'rejected':
      case 'withdrawn':
        return rejected;
      default:
        return null;
    }
  }
}

/// Colored status pill matching `36-manage-jobs.png` and `39-manage-applicants.png`.
class HrStatusPill extends StatelessWidget {
  const HrStatusPill(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? HrStatusColors.of(label) ?? context.palette.accent;
    return Container(
      constraints: const BoxConstraints(maxWidth: 136),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Three-way segmented tab strip matching `36-manage-jobs.png` (`Jobs | Applicants | Shortlisted`).
class HrSegmentedTabs extends StatelessWidget {
  const HrSegmentedTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelect,
  });

  final List<(IconData, String)> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          for (final (i, (icon, label)) in tabs.indexed)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: i == selected ? palette.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.sm - 2),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.sm - 2),
                    onTap: () => onSelect(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(icon, size: 15, color: i == selected ? Colors.white : palette.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: i == selected ? Colors.white : palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Square colored icon button on Job and Document rows (`36-manage-jobs.png`, `39-manage-applicants.png`).
class SquareActionButton extends StatelessWidget {
  const SquareActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
    this.size = 38,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onTap,
            child: SizedBox.square(
              dimension: size,
              child: Icon(icon, color: Colors.white, size: size * 0.52),
            ),
          ),
        ),
      );
}

/// Label : Value rows inside a bordered card (`40-applicant-detail.png`).
class KeyValueCard extends StatelessWidget {
  const KeyValueCard({super.key, required this.rows});

  final List<(String, String?)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(AppRadius.md),
        color: theme.colorScheme.surface,
      ),
      child: Column(
        children: [
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary)),
                  ),
                  Expanded(
                    flex: 7,
                    child: Text(
                      ': ${(value == null || value.trim().isEmpty) ? '—' : value}',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Section header with leading icon inside detail sheets.
class SheetSection extends StatelessWidget {
  const SheetSection({super.key, required this.icon, required this.title, required this.child});

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: context.palette.textSecondary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            child,
          ],
        ),
      );
}
