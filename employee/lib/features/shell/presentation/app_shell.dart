import 'package:kapson_hrms/core/bloc/maybe_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../../home/presentation/cubit/work_phase_cubit.dart';
import '../../notifications/presentation/cubit/notifications_cubit.dart';
import 'quick_actions.dart';

/// Branch order in the shell route. The bar shows a subset depending on the user.
abstract final class ShellBranch {
  static const home = 0;
  static const leave = 1;
  static const attendance = 2;
  static const menu = 3;
  static const manage = 4;
  static const interviews = 5;
}

class _Destination {
  const _Destination(this.branch, this.label, this.icon, this.selectedIcon);

  final int branch;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

// The designs draw every slot as a thin outline icon; the active one changes colour only.
const _home = _Destination(ShellBranch.home, 'Home', Icons.home_outlined, Icons.home_outlined);
const _leave = _Destination(ShellBranch.leave, 'Leave', Icons.event_note_outlined, Icons.event_note_outlined);
const _attendance = _Destination(ShellBranch.attendance, 'Attendance', Icons.badge_outlined, Icons.badge_outlined);
const _yours = _Destination(ShellBranch.home, 'Yours', Icons.checklist_outlined, Icons.checklist_outlined);
const _withHr = _Destination(ShellBranch.home, 'With HR', Icons.apartment_outlined, Icons.apartment_outlined);
const _menu = _Destination(ShellBranch.menu, 'Menu', Icons.menu_rounded, Icons.menu_rounded);
const _manage = _Destination(ShellBranch.manage, 'Manage', Icons.grid_view_outlined, Icons.grid_view_outlined);
const _interviews = _Destination(ShellBranch.interviews, 'Interviews', Icons.groups_outlined, Icons.groups_outlined);

/// Bar and button sizes from the MAUI `Tokens`: 64pt bar, 56pt button riding 22pt above it.
abstract final class _Bar {
  static const height = 64.0;
  static const fab = 56.0;
  static const ring = 5.0;
  static const rise = 22.0;
  static const centreGap = fab + 24;

  /// Inactive slot colour (`Tokens.TabInactive`).
  static const inactiveLight = Color(0xFF6B6B6B);
}

List<_Destination> _tabs({required bool isHr, bool boarding = false}) {
  if (isHr) return const [_home, _manage, _interviews, _menu];
  if (boarding) return const [_home, _yours, _withHr, _menu];
  return const [_home, _leave, _attendance, _menu];
}

/// At work: Home · Leave · Attendance · Menu.
/// Still joining: Home · Yours · With HR · Menu, all on the home branch except Menu.
/// HR (`RECRUITMENT.VIEW`): Home · Manage · Interviews · Menu.
List<int> destinationsFor({required bool isHr, bool boarding = false}) =>
    [for (final tab in _tabs(isHr: isHr, boarding: boarding)) tab.branch];

/// The bottom navigation around the tab branches.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _lens = BoardingLensCubit();

  @override
  void initState() {
    super.initState();
    context.read<UnreadCountCubit>().refresh();
  }

  @override
  void dispose() {
    _lens.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isHr = context.select((AuthBloc bloc) => bloc.state.session?.isHr ?? false);
    final boarding = !isHr && (maybeBloc<WorkPhaseCubit>(context, listen: true)?.state.isBoarding ?? false);
    return BlocProvider.value(
      value: _lens,
      child: BlocBuilder<BoardingLensCubit, BoardingLens>(
        bloc: _lens,
        builder: (context, lens) {
          final destinations = _tabs(isHr: isHr, boarding: boarding);
          final current = widget.navigationShell.currentIndex;
          var selected = destinations.indexWhere((d) => d.branch == current);
          if (boarding) {
            selected = current == ShellBranch.menu
                ? 3
                : switch (lens) {
                    BoardingLens.overview => 0,
                    BoardingLens.yours => 1,
                    BoardingLens.withHr => 2,
                  };
          } else if (selected < 0) {
            // An HR user on Leave/Attendance (opened from Menu): keep Menu highlighted.
            selected = destinations.length - 1;
          }

          void select(int index) {
            if (boarding) {
              switch (index) {
                case 1:
                  _lens.show(BoardingLens.yours);
                  widget.navigationShell.goBranch(ShellBranch.home);
                case 2:
                  _lens.show(BoardingLens.withHr);
                  widget.navigationShell.goBranch(ShellBranch.home);
                case 3:
                  widget.navigationShell.goBranch(ShellBranch.menu, initialLocation: current == ShellBranch.menu);
                default:
                  _lens.show(BoardingLens.overview);
                  widget.navigationShell.goBranch(ShellBranch.home, initialLocation: current == ShellBranch.home);
              }
              return;
            }
            final branch = destinations[index].branch;
            // Re-tapping the current tab returns it to its first page.
            widget.navigationShell.goBranch(branch, initialLocation: branch == current);
          }

          return Scaffold(
            body: widget.navigationShell,
            bottomNavigationBar: _EmployeeTabBar(
              destinations: destinations,
              selected: selected,
              onSelect: select,
              onQuickActions: () => showQuickActions(context),
            ),
          );
        },
      ),
    );
  }
}

/// The bar from the designs (E01/E05) and the MAUI `EmployeeTabBar`: a plain surface bar
/// with a hairline on top, two slots either side, and the coral "+" floating over the middle
/// with a ring and a coral glow. No notch and no Material tint or indicator pill.
class _EmployeeTabBar extends StatelessWidget {
  const _EmployeeTabBar({
    required this.destinations,
    required this.selected,
    required this.onSelect,
    required this.onQuickActions,
  });

  final List<_Destination> destinations;
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onQuickActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;
    final surface = theme.colorScheme.surface;
    final inactive = dark ? palette.textSecondary : _Bar.inactiveLight;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    Widget slot(int index) {
      final d = destinations[index];
      final active = index == selected;
      final color = active ? palette.accent : inactive;
      return Expanded(
        child: Semantics(
          selected: active,
          button: true,
          label: d.label,
          excludeSemantics: true,
          child: InkResponse(
            onTap: () => onSelect(index),
            radius: 30,
            child: SizedBox(
              height: _Bar.height,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(active ? d.selectedIcon : d.icon, color: color, size: 24),
                  const SizedBox(height: 3),
                  Text(
                    d.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: color,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: _Bar.rise + _Bar.height + bottomInset,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _Bar.height + bottomInset,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
                border: Border(top: BorderSide(color: dark ? palette.border : const Color(0xFFEFEFEF))),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.3 : 0.06), blurRadius: 16, offset: const Offset(0, -4)),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.only(left: AppSpacing.sm, right: AppSpacing.sm, bottom: bottomInset),
                child: Row(
                  children: [
                    slot(0),
                    slot(1),
                    const SizedBox(width: _Bar.centreGap),
                    slot(2),
                    slot(3),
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
                  width: _Bar.fab + _Bar.ring * 2,
                  height: _Bar.fab + _Bar.ring * 2,
                  padding: const EdgeInsets.all(_Bar.ring),
                  // The coral glow (MAUI: opacity .35, radius 14, offset 5) sits on the ring,
                  // outside the button's ink layer, so nothing clips it into a square.
                  decoration: BoxDecoration(
                    color: surface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: palette.accent.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 5)),
                    ],
                  ),
                  child: Material(
                    color: palette.accent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onQuickActions,
                      child: const Tooltip(
                        message: 'Quick actions',
                        child: Center(child: Icon(Icons.add_rounded, color: Colors.white, size: 32)),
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
