import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_sheet.dart';
import '../notifications/presentation/cubit/notifications_cubit.dart';
import 'hr_drawer.dart';

/// Shell branches, in route order.
abstract final class ShellBranch {
  static const home = 0;
  static const manage = 1;
  static const interviews = 2;
}

/// The bottom bar from the references: Home · Manage · (centre button) · Interview Status ·
/// Menu. Menu opens the drawer (reference 05).
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _scaffold = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    context.read<UnreadCountCubit>().refresh();
  }

  void _goBranch(int branch) =>
      widget.navigationShell.goBranch(branch, initialLocation: branch == widget.navigationShell.currentIndex);

  @override
  Widget build(BuildContext context) => Scaffold(
        key: _scaffold,
        body: widget.navigationShell,
        drawer: HrDrawer(onHome: () => _goBranch(ShellBranch.home)),
        bottomNavigationBar: HrTabBar(
          current: widget.navigationShell.currentIndex,
          onBranch: _goBranch,
          onMenu: () => _scaffold.currentState?.openDrawer(),
          onCentre: () => showHrQuickActions(context),
        ),
      );
}

/// The bar itself: white, rounded top, a hairline, and the blue round button raised over
/// the middle.
class HrTabBar extends StatelessWidget {
  const HrTabBar({super.key, required this.current, required this.onBranch, required this.onMenu, required this.onCentre});

  final int current;
  final ValueChanged<int> onBranch;
  final VoidCallback onMenu;
  final VoidCallback onCentre;

  static const _height = 64.0;
  static const _rise = 22.0;
  static const _fab = 58.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final surface = theme.colorScheme.surface;
    final inset = MediaQuery.paddingOf(context).bottom;
    const inactive = Color(0xFF3F3F3F);

    Widget slot(IconData icon, String label, bool active, VoidCallback onTap) {
      final color = active ? palette.accent : (theme.brightness == Brightness.dark ? palette.textSecondary : inactive);
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          label: label,
          excludeSemantics: true,
          child: InkResponse(
            onTap: onTap,
            radius: 30,
            child: SizedBox(
              height: _height,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: color, size: 26),
                  const SizedBox(height: 2),
                  // Shrinks rather than truncates, so "Interview Status" stays whole on a narrow phone.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label, maxLines: 1, style: TextStyle(fontSize: 11, color: color, fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: _rise + _height + inset,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _height + inset,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
                border: Border(top: BorderSide(color: palette.border)),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, -4))],
              ),
              child: Padding(
                padding: EdgeInsets.only(left: AppSpacing.xs, right: AppSpacing.xs, bottom: inset),
                child: Row(
                  children: [
                    slot(Icons.home_outlined, 'Home', current == ShellBranch.home, () => onBranch(ShellBranch.home)),
                    slot(Icons.description_outlined, 'Manage', current == ShellBranch.manage, () => onBranch(ShellBranch.manage)),
                    const SizedBox(width: _fab + 24),
                    slot(Icons.sync_rounded, 'Interview Status', current == ShellBranch.interviews, () => onBranch(ShellBranch.interviews)),
                    slot(Icons.menu_rounded, 'Menu', false, onMenu),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: Semantics(
                button: true,
                label: 'Quick actions',
                excludeSemantics: true,
                child: Container(
                  width: _fab + 10,
                  height: _fab + 10,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: surface,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: palette.accent.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 5))],
                  ),
                  child: Material(
                    color: palette.accent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onCentre,
                      child: const Tooltip(
                        message: 'Quick actions',
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(Icons.account_circle_outlined, color: Colors.white, size: 32),
                            Positioned(top: 12, right: 12, child: Icon(Icons.auto_awesome, color: Colors.white, size: 12)),
                          ],
                        ),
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

/// The centre button: the recruiter's most common jumps.
Future<void> showHrQuickActions(BuildContext context) => showAppSheet<void>(
      context,
      title: 'Quick actions',
      child: Builder(builder: (context) {
        final palette = context.palette;
        final actions = <(IconData, String, String, Color, void Function(GoRouter))>[
          (Icons.people_alt_outlined, 'Applicants', 'Search and review applicants', palette.kpiAt(0), (r) => r.push(Routes.applicantsSearch)),
          (Icons.work_outline_rounded, 'Jobs', 'Open jobs and their status', palette.kpiAt(1), (r) => r.go(Routes.manage)),
          (Icons.event_note_outlined, 'Interviews', 'Your interview schedule', palette.kpiAt(2), (r) => r.go(Routes.interviews)),
          (Icons.notifications_none_rounded, 'Notifications', 'What has happened lately', palette.kpiAt(3), (r) => r.push(Routes.notifications)),
        ];
        return GridView.count(
          shrinkWrap: true,
          crossAxisCount: 2,
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: 1.3,
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xs, AppSpacing.page, AppSpacing.xl),
          children: [
            for (final (icon, title, subtitle, color, go) in actions)
              Material(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  onTap: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context).pop();
                    go(router);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: color, size: 26),
                        const Spacer(),
                        Text(title, style: Theme.of(context).textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(subtitle, style: Theme.of(context).textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      }),
    );
