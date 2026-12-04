import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/widgets/app_card.dart';

/// Appearance: light/dark/system and the colour palette.
class ThemeSettingsPage extends StatelessWidget {
  const ThemeSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<ThemeCubit>().state;
    final cubit = context.read<ThemeCubit>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
          children: [
            Text('Mode', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_outlined)),
                ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
              ],
              selected: {settings.mode},
              onSelectionChanged: (s) => cubit.selectMode(s.first),
            ),
            const SectionHeader('Palette'),
            for (final preset in ThemePreset.all) ...[
              AppCard(
                onTap: () => cubit.selectPreset(preset.key),
                borderColor: preset.key == settings.presetKey ? preset.primary : null,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(preset.name, style: theme.textTheme.titleSmall),
                          Text(preset.description, style: theme.textTheme.bodySmall),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.xs,
                            children: [
                              for (final c in [preset.primary, ...preset.kpi])
                                Container(width: 22, height: 22, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      selected: preset.key == settings.presetKey,
                      child: Icon(
                        preset.key == settings.presetKey ? Icons.check_circle_rounded : Icons.circle_outlined,
                        color: preset.key == settings.presetKey ? context.palette.accent : context.palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}
