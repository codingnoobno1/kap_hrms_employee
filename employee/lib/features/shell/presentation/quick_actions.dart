import 'package:kapson_hrms/core/bloc/maybe_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../../home/presentation/cubit/work_phase_cubit.dart';

/// The "+" in the bottom bar: the actions people take most, one tap away (as the MAUI
/// app's quick-actions sheet).
Future<void> showQuickActions(BuildContext context) => showAppSheet<void>(
      context,
      title: 'Quick actions',
      child: const _QuickActions(),
    );

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isHr = context.read<AuthBloc>().state.session?.isHr ?? false;
    final boarding = !isHr && (maybeBloc<WorkPhaseCubit>(context)?.state.isBoarding ?? false);
    if (boarding) {
      final lens = maybeBloc<BoardingLensCubit>(context);
      void focus(BoardingLens next) {
        final router = GoRouter.of(context);
        lens?.show(next);
        Navigator.of(context).pop();
        router.go(Routes.home);
      }

      return _ActionGrid(actions: [
        ('📋', 'Your tasks', 'What you still have to finish', palette.accent, () => focus(BoardingLens.yours)),
        ('🏢', 'With HR', 'What HR still has to finish', palette.kpiAt(1), () => focus(BoardingLens.withHr)),
      ]);
    }

    final actions = <(String, String, String, Color, void Function(GoRouter))>[
      ('⏱️', 'Punch in / out', 'Record your attendance now', palette.kpiAt(0), (r) => r.go(Routes.attendance)),
      ('📝', 'Apply Leave', 'Request time off', palette.kpiAt(1), (r) => r.push(Routes.applyLeave)),
      ('🚪', 'Apply Gate Pass', 'Early exit or late entry', palette.kpiAt(3), (r) => r.push(Routes.applyGatePass)),
      ('🛠️', 'Attendance correction', 'Fix a missed punch', palette.kpiAt(2), (r) => r.push(Routes.requestCorrection)),
      ('🚶', 'Going out', "Stepping out? Tell HR, then tap I'm back", palette.info, (r) => r.push(Routes.goingOut)),
      ('📌', 'Apply On Duty', 'Working away from your usual location', palette.accent, (r) => r.push(Routes.applyOnDuty)),
    ];

    return _ActionGrid(
      actions: [
        for (final (emoji, title, subtitle, color, go) in actions)
          (emoji, title, subtitle, color, () {
            // Taken before the sheet closes; its context is gone afterwards.
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            go(router);
          }),
      ],
    );
  }
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({required this.actions});

  final List<(String, String, String, Color, VoidCallback)> actions;

  @override
  Widget build(BuildContext context) => GridView.count(
      shrinkWrap: true,
      crossAxisCount: 2,
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: 1.25,
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xs, AppSpacing.page, AppSpacing.xl),
      children: [
        for (final (emoji, title, subtitle, color, go) in actions)
          Material(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              onTap: go,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 24)),
                    const Spacer(),
                    Text(title, style: Theme.of(context).textTheme.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
}
