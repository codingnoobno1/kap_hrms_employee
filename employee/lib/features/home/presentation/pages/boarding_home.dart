import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/app_buttons.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../menu/domain/self_service_models.dart';
import '../cubit/work_phase_cubit.dart';

/// The joining home. Forms stay on the page HR sent; this phone shows whose turn it is.
class BoardingHome extends StatelessWidget {
  const BoardingHome({super.key, required this.onboarding, required this.lens});

  final Onboarding onboarding;
  final BoardingLens lens;

  @override
  Widget build(BuildContext context) {
    final yours = onboarding.tasks.where((task) => task.isMine).toList();
    final withHr = onboarding.tasks.where((task) => !task.isMine).toList();
    final palette = context.palette;
    final theme = Theme.of(context);
    final open = onboarding.outstandingRequiredCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('STILL JOINING', style: theme.textTheme.labelSmall?.copyWith(color: palette.accent, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
              const SizedBox(height: AppSpacing.xs),
              Text(onboarding.jobTitle ?? 'Your joining', style: theme.textTheme.titleMedium),
              if (onboarding.joiningOn != null)
                Text('Joining ${Fmt.date(onboarding.joiningOn)}', style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: onboarding.completionPercent / 100,
                  minHeight: 8,
                  backgroundColor: palette.surfaceMuted,
                  color: palette.accent,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                open == 0
                    ? '${onboarding.completionPercent}% complete. HR is closing your joining.'
                    : '${onboarding.completionPercent}% complete. $open required ${open == 1 ? 'item' : 'items'} still open.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        if (lens != BoardingLens.withHr) ...[
          const SizedBox(height: AppSpacing.lg),
          _TaskGroup(title: 'Yours', empty: 'Nothing is waiting on you.', tasks: yours),
        ],
        if (lens != BoardingLens.yours) ...[
          const SizedBox(height: AppSpacing.lg),
          _TaskGroup(title: 'With HR', empty: 'HR has nothing left on your joining.', tasks: withHr),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppPrimaryButton(label: 'Welcome guide', onPressed: () => context.push(Routes.joiningGuide)),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Fill the forms and upload the documents on the joining page HR sent you. Attendance, leave and pay open here after HR marks you hired.',
          style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
        ),
      ],
    );
  }
}

class _TaskGroup extends StatelessWidget {
  const _TaskGroup({required this.title, required this.empty, required this.tasks});

  final String title;
  final String empty;
  final List<OnboardingTask> tasks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title.toUpperCase(), style: theme.textTheme.labelMedium?.copyWith(color: context.palette.textSecondary, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
        const SizedBox(height: AppSpacing.sm),
        if (tasks.isEmpty)
          AppCard(child: Text(empty, style: theme.textTheme.bodyMedium))
        else
          for (final task in tasks) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(task.title, style: theme.textTheme.titleSmall)),
                      if (task.status.isNotEmpty) StatusChip(label: task.status, tone: task.tone),
                    ],
                  ),
                  if ((task.instructions ?? '').isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(task.instructions!, style: theme.textTheme.bodySmall?.copyWith(color: context.palette.textSecondary)),
                  ],
                  if (task.isRequired) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text('Required', style: theme.textTheme.labelSmall?.copyWith(color: context.palette.accent)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}
