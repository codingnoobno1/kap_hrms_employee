import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/theme_cubit.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/hr_widgets.dart';
import '../auth/presentation/bloc/auth_bloc.dart';

/// The signed-in HR user, from the session the server issued.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.select((AuthBloc bloc) => bloc.state.session);
    final palette = context.palette;
    final theme = Theme.of(context);
    final name = (session?.displayName.isNotEmpty ?? false) ? session!.displayName : (session?.userName ?? '');
    final permissions = [...?session?.permissions]..sort();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: palette.card,
              child: Text(Fmt.initials(name), style: TextStyle(color: palette.accent, fontSize: 28, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(child: Text(name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
          Center(child: Text(session?.portal ?? 'HR', style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary))),
          SheetSection(
            icon: Icons.badge_outlined,
            title: 'Account',
            child: KeyValueCard(rows: [
              ('Username', session?.userName),
              ('Portal', session?.portal),
              ('Tenant', session?.tenantKey),
            ]),
          ),
          if (permissions.isNotEmpty)
            SheetSection(
              icon: Icons.verified_user_outlined,
              title: 'What you can do',
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [for (final p in permissions) Chip(label: Text(p, style: theme.textTheme.labelSmall))],
              ),
            ),
        ],
      ),
    );
  }
}

/// Setting: appearance, password and sign out.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<ThemeCubit>().state;
    final theme = context.read<ThemeCubit>();
    final palette = context.palette;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Setting')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Text('Mode', style: text.titleMedium),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
              ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_outlined)),
            ],
            selected: {settings.mode},
            onSelectionChanged: (s) => theme.selectMode(s.first),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Colours', style: text.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          for (final preset in ThemePreset.all)
            Card(
              child: ListTile(
                onTap: () => theme.selectPreset(preset.key),
                title: Text(preset.name),
                subtitle: Wrap(
                  spacing: 4,
                  children: [for (final c in [preset.primary, ...preset.kpi]) CircleAvatar(radius: 9, backgroundColor: c)],
                ),
                trailing: Icon(
                  preset.key == settings.presetKey ? Icons.check_circle_rounded : Icons.circle_outlined,
                  color: preset.key == settings.presetKey ? palette.accent : palette.textSecondary,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.password_rounded),
                  title: const Text('Change password'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.changePassword),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.logout_rounded, color: palette.danger),
                  title: Text('Log out', style: TextStyle(color: palette.danger)),
                  onTap: () => context.read<AuthBloc>().add(const AuthSignOutRequested()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
