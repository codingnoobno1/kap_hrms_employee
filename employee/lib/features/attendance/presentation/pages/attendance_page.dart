import 'package:flutter/material.dart';
import '../../../search/presentation/search_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../domain/attendance_models.dart';
import '../cubit/attendance_cubits.dart';
import '../widgets/attendance_widgets.dart';
import '../widgets/day_detail_sheet.dart';

class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AttendanceCubit(sl())..load()),
          BlocProvider(create: (_) => PunchCubit(sl())),
        ],
        child: const _AttendanceView(),
      );
}

class _AttendanceView extends StatelessWidget {
  const _AttendanceView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<PunchCubit, PunchCubitState>(
      listener: (context, state) {
        if (state.status == PunchStatus.success) {
          AppSnackbar.success(context, state.message ?? 'Done.');
          context.read<AttendanceCubit>().refresh();
        } else if (state.status == PunchStatus.failure) {
          AppSnackbar.error(context, state.message ?? 'The punch was not recorded.');
        }
      },
      child: Scaffold(
        appBar: const BrandAppBar(title: 'Attendance', actions: [SearchButton(), NotificationBell()]),
        body: BlocBuilder<AttendanceCubit, LoadState<AttendanceOverview>>(
          builder: (context, state) => LoadStateView<AttendanceOverview>(
            state: state,
            onRefresh: context.read<AttendanceCubit>().refresh,
            skeleton: const SkeletonDashboard(),
            builder: (context, data) => [
              if (data.punch != null) ...[
                _PunchCard(punch: data.punch!, requiresLocation: data.features.requireLocationForPunch),
                const SizedBox(height: AppSpacing.lg),
              ],
              Text(
                data.month.workingDays > 0
                    ? '${data.month.label} · ${data.month.workingDays} working days'
                    : data.month.label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              if (data.month.kpis.isNotEmpty) AttendanceKpiGrid(kpis: data.month.kpis),
              const SectionHeader('Recent attendance'),
              if (data.recent.isEmpty)
                const AppCard(child: Text('No attendance recorded in the last 30 days.'))
              else
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                  child: Column(
                    children: [
                      for (final (i, day) in data.recent.take(10).indexed) ...[
                        if (i > 0) const Divider(),
                        AttendanceDayRow(
                          day: day,
                          onTap: () => showDayDetail(
                            context,
                            date: day.date,
                            day: day,
                            allowCorrection: data.features.allowAttendanceCorrections,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: AppSecondaryButton(
                      label: 'Full month',
                      icon: Icons.calendar_month_rounded,
                      onPressed: () => context.push(Routes.fullMonth),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppPrimaryButton(
                      label: 'Analytics',
                      icon: Icons.insights_rounded,
                      onPressed: () => context.push(Routes.analytics),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PunchCard extends StatelessWidget {
  const _PunchCard({required this.punch, required this.requiresLocation});

  final PunchState punch;
  final bool requiresLocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final last = punch.lastPunch;
    final action = punch.nextAction?.toLowerCase();
    final checkedIn = last?.isIn ?? false;

    final headline = last == null
        ? 'You have not checked in today'
        : '${checkedIn ? 'Checked in' : 'Checked out'} at ${Fmt.time(last.occurredAt)}';

    return AppCard(
      color: palette.card,
      borderColor: palette.accent.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.fingerprint_rounded, color: palette.accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(headline, style: theme.textTheme.titleSmall)),
            ],
          ),
          if (punch.policySummary != null && punch.policySummary!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(punch.policySummary!, style: theme.textTheme.bodySmall),
          ],
          if (requiresLocation) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your punches need a location. If this one is refused, punch at the device on site.',
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (action == 'in' || action == 'out') ...[
            const SizedBox(height: AppSpacing.md),
            BlocBuilder<PunchCubit, PunchCubitState>(
              builder: (context, state) => AppPrimaryButton(
                label: action == 'in' ? 'Check in' : 'Check out',
                icon: action == 'in' ? Icons.login_rounded : Icons.logout_rounded,
                loading: state.status == PunchStatus.submitting,
                onPressed: () => context.read<PunchCubit>().punch(action!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
