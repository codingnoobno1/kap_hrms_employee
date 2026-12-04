import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import 'hr_logo.dart';

/// The header on every reference screen: logo, then round search and bell buttons.
class HrAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HrAppBar({super.key, this.onSearch, this.onNotifications, this.unread = 0, this.showActions = true});

  final VoidCallback? onSearch;
  final VoidCallback? onNotifications;
  final int unread;
  final bool showActions;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AppBar(
      toolbarHeight: 68,
      titleSpacing: AppSpacing.page,
      automaticallyImplyLeading: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      elevation: 0,
      scrolledUnderElevation: 2,
      shadowColor: Colors.black26,
      title: const HrLogo(markSize: 40),
      actions: [
        if (showActions) ...[
          _RoundButton(icon: Icons.search_rounded, tooltip: 'Search', onTap: onSearch),
          const SizedBox(width: AppSpacing.sm),
          Stack(
            clipBehavior: Clip.none,
            children: [
              _RoundButton(
                icon: Icons.notifications_none_rounded,
                tooltip: unread > 0 ? 'Notifications ($unread unread)' : 'Notifications',
                onTap: onNotifications,
              ),
              if (unread > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(color: palette.accent, borderRadius: BorderRadius.circular(AppRadius.pill)),
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.page),
        ],
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.tooltip, this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: context.palette.surfaceMuted,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(dimension: 44, child: Icon(icon, color: context.palette.textPrimary)),
          ),
        ),
      );
}

/// A status pill in the HR status colours (Shortlisted, Active, Draft, Expired…).
class HrStatusPill extends StatelessWidget {
  const HrStatusPill(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? HrStatusColors.of(label) ?? context.palette.textSecondary;
    return Container(
      // Long statuses ellipsize instead of pushing the card's title off screen.
      constraints: const BoxConstraints(maxWidth: 130),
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

/// Page title under the header ("Interview Schedule", "Stalled Applicants").
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Text(text, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      );
}

/// The two- or three-way segmented control from references 02, 08 and 09: a grey track,
/// the selected segment filled blue.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.tabs, required this.selected, required this.onSelect});

  final List<(IconData, String)> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: palette.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.sm)),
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
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon, size: 17, color: i == selected ? Colors.white : palette.textSecondary),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: i == selected ? Colors.white : palette.textSecondary,
                              ),
                            ),
                          ),
                        ],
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

/// Square coloured icon button used on job cards (view / edit) and applicant cards.
class SquareActionButton extends StatelessWidget {
  const SquareActionButton({super.key, required this.icon, required this.tooltip, required this.color, required this.onTap});

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onTap,
            child: SizedBox.square(dimension: 40, child: Icon(icon, color: Colors.white, size: 20)),
          ),
        ),
      );
}

/// "Label : value" rows inside a bordered card (job summary, applicant details).
class KeyValueCard extends StatelessWidget {
  const KeyValueCard({super.key, required this.rows});

  final List<(String, String?)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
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
                  Expanded(flex: 5, child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary))),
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

/// A section label with a small icon ("Job Summary", "Personal Information").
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
                Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            child,
          ],
        ),
      );
}
