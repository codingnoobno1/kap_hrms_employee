import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/hr_logo.dart';
import '../auth/presentation/bloc/auth_bloc.dart';

/// The navigation drawer (reference 05): logo and product line, the signed-in person,
/// Profile, Home (selected: full-width blue row), Recruitment with its two nested cards,
/// then Setting and Logout.
class HrDrawer extends StatelessWidget {
  const HrDrawer({super.key, required this.onHome});

  /// Switches the shell to the Home tab.
  final VoidCallback onHome;

  static const productLine = 'Employee Leave Status, Attendance & Milestone Tracking System';

  void _go(BuildContext context, void Function(GoRouter router) action) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    action(router);
  }

  Future<void> _signOut(BuildContext context) async {
    final bloc = context.read<AuthBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need your username and password to sign in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Log out')),
        ],
      ),
    );
    if (confirmed == true) bloc.add(const AuthSignOutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final session = context.select((AuthBloc bloc) => bloc.state.session);
    final name = (session?.displayName.isNotEmpty ?? false) ? session!.displayName : (session?.userName ?? '');

    return Drawer(
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.lg, AppSpacing.lg),
              child: HrLogo(markSize: 44, inline: true, subtitle: productLine),
            ),
            Divider(color: palette.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: palette.card,
                    child: Text(Fmt.initials(name), style: TextStyle(color: palette.accent, fontSize: 26, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  Text(session?.portal.isNotEmpty == true ? session!.portal.toUpperCase() : 'HR',
                      style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary)),
                ],
              ),
            ),
            Divider(color: palette.border),
            _Item(icon: Icons.person_outline_rounded, label: 'Profile', onTap: () => _go(context, (r) => r.push(Routes.profile))),
            _Item(
              icon: Icons.home_outlined,
              label: 'Home',
              selected: true,
              onTap: () {
                Navigator.of(context).pop();
                onHome();
              },
            ),
            _Item(icon: Icons.person_search_outlined, label: 'Recruitment', onTap: null),
            Padding(
              padding: const EdgeInsets.fromLTRB(56, 0, AppSpacing.lg, AppSpacing.sm),
              child: Column(
                children: [
                  _NestedCard(
                    icon: Icons.person_outline_rounded,
                    title: 'Stalled Applicants',
                    subtitle: 'View all applicants in recruitment pipeline',
                    onTap: () => _go(context, (r) => r.push(Routes.stalledApplicants)),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _NestedCard(
                    icon: Icons.bar_chart_rounded,
                    title: 'Rejected Applicants',
                    subtitle: 'View all rejected candidates',
                    onTap: () => _go(context, (r) => r.push(Routes.rejectedApplicants)),
                  ),
                ],
              ),
            ),
            Divider(color: palette.border),
            _Item(icon: Icons.settings_outlined, label: 'Setting', onTap: () => _go(context, (r) => r.push(Routes.settings))),
            _Item(icon: Icons.logout_rounded, label: 'Logout', onTap: () => _signOut(context)),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.label, required this.onTap, this.selected = false});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? Colors.white : palette.textPrimary;
    return Material(
      color: selected ? palette.accent : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: color))),
            ],
          ),
        ),
      ),
    );
  }
}

class _NestedCard extends StatelessWidget {
  const _NestedCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm), side: BorderSide(color: palette.border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: const Color(0xFF9E9E9E), borderRadius: BorderRadius.circular(4)),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
