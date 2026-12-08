import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../../menu/presentation/pages/self_service_pages.dart';

/// Admin navigation drawer matching reference `42-hr-drawer.png`:
/// KAPSONS header, user avatar & Admin/HR subtitle, Profile, coral Home,
/// Recruitment (Stalled Applicants, Rejected Applicants), Employee Self-Service, Setting, Logout.
class HrDrawer extends StatelessWidget {
  const HrDrawer({super.key, required this.onHome});

  final VoidCallback onHome;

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
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Logout')),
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
    final name = (session?.displayName.isNotEmpty ?? false) ? session!.displayName : (session?.userName ?? 'Admin');

    return Drawer(
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.lg, AppSpacing.lg),
              child: Column(
                children: [
                  Text(
                    'KAPSONS',
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 2.5),
                  ),
                  Text(
                    'DOOR TO GLOBAL FASHION',
                    style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary, letterSpacing: 1.2),
                  ),
                ],
              ),
            ),
            Divider(color: palette.border, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: palette.card,
                    child: Text(
                      Fmt.initials(name),
                      style: TextStyle(color: palette.accent, fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  Text(
                    session?.portal.isNotEmpty == true ? session!.portal.toUpperCase() : 'HR',
                    style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
                  ),
                ],
              ),
            ),
            Divider(color: palette.border, height: 1),
            _DrawerItem(
              icon: Icons.person_outline_rounded,
              label: 'Profile',
              onTap: () {
                Navigator.of(context).pop();
                ProfilePage.open(context);
              },
            ),
            _DrawerItem(
              icon: Icons.home_outlined,
              label: 'Home',
              selected: true,
              onTap: () {
                Navigator.of(context).pop();
                onHome();
              },
            ),
            const _DrawerItem(icon: Icons.person_search_outlined, label: 'Recruitment', onTap: null),
            Padding(
              padding: const EdgeInsets.fromLTRB(48, 0, AppSpacing.lg, AppSpacing.md),
              child: Column(
                children: [
                  _NestedDrawerCard(
                    icon: Icons.person_outline_rounded,
                    title: 'Stalled Applicants',
                    subtitle: 'View all applicants in recruitment pipeline',
                    onTap: () => _go(context, (r) => r.push(Routes.stalledApplicants)),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _NestedDrawerCard(
                    icon: Icons.bar_chart_rounded,
                    title: 'Rejected Applicants',
                    subtitle: 'View all rejected candidates',
                    onTap: () => _go(context, (r) => r.push(Routes.rejectedApplicants)),
                  ),
                ],
              ),
            ),
            Divider(color: palette.border, height: 1),
            _DrawerItem(
              icon: Icons.work_history_outlined,
              label: 'Employee Self-Service',
              onTap: () => _go(context, (r) => r.go(Routes.menu)),
            ),
            _DrawerItem(
              icon: Icons.settings_outlined,
              label: 'Setting',
              onTap: () => _go(context, (r) => r.push(Routes.themeSettings)),
            ),
            _DrawerItem(
              icon: Icons.logout_rounded,
              label: 'Logout',
              onTap: () => _signOut(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({required this.icon, required this.label, required this.onTap, this.selected = false});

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
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: 13),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: color))),
            ],
          ),
        ),
      ),
    );
  }
}

class _NestedDrawerCard extends StatelessWidget {
  const _NestedDrawerCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: palette.border),
      ),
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
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary),
                    ),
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
