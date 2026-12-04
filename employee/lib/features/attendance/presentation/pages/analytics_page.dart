import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/kpi_tile.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/attendance_models.dart';
import '../cubit/attendance_cubits.dart';

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => AnalyticsCubit(sl())..load(),
        child: const _AnalyticsView(),
      );
}

class _AnalyticsView extends StatelessWidget {
  const _AnalyticsView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AnalyticsCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance analytics')),
      body: SafeArea(
        top: false,
        child: BlocBuilder<AnalyticsCubit, LoadState<AttendanceAnalytics>>(
          builder: (context, state) => Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page, vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    for (final period in AnalyticsPeriod.values)
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: ChoiceChip(
                          label: Text(period.label),
                          selected: cubit.period == period,
                          onSelected: (_) => cubit.selectPeriod(period),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: LoadStateView<AttendanceAnalytics>(
                  state: state,
                  onRefresh: cubit.refresh,
                  skeleton: const SkeletonDashboard(),
                  isEmpty: (a) => a.isEmpty,
                  empty: const EmptyStateView(
                    icon: Icons.insights_rounded,
                    title: 'No attendance to analyse yet',
                    message: 'Analytics appear once attendance has been recorded for this period.',
                  ),
                  builder: (context, a) => [
                    if (a.from != null)
                      Text(
                        '${a.periodLabel} · ${Fmt.dateRange(a.from, a.to)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    const SizedBox(height: AppSpacing.md),
                    if (a.kpis.isNotEmpty)
                      KpiGrid(children: [for (final (i, kpi) in a.kpis.indexed) _AnalyticsKpiTile(kpi: kpi, index: i)]),
                    if (a.months.isNotEmpty) ...[
                      const SectionHeader('Monthly trend'),
                      AppCard(child: _BarChart(bars: a.months, target: a.targetPercent.toDouble())),
                    ],
                    if (a.weeks.isNotEmpty) ...[
                      const SectionHeader('Weekly'),
                      AppCard(
                        child: Column(children: [for (final w in a.weeks) _WeekBar(bar: w, target: a.targetPercent)]),
                      ),
                    ],
                    if (a.insights.isNotEmpty) ...[
                      const SectionHeader('Insights'),
                      for (final insight in a.insights) ...[
                        _InsightCard(insight: insight),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                    const SectionHeader('Statistics'),
                    AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                      child: Column(
                        children: [
                          InfoRow(label: 'Working days', value: '${a.workingDays}'),
                          InfoRow(label: 'Present', value: '${a.present}'),
                          InfoRow(label: 'Absent', value: '${a.absent}'),
                          InfoRow(label: 'Half days', value: '${a.halfDays}'),
                          InfoRow(label: 'Attendance rate', value: '${Fmt.number(a.attendanceRate)}%', emphasis: true),
                          InfoRow(label: 'Target', value: '${a.targetPercent}%'),
                        ],
                      ),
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

class _AnalyticsKpiTile extends StatelessWidget {
  const _AnalyticsKpiTile({required this.kpi, required this.index});

  final AnalyticsKpi kpi;
  final int index;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final deltaColor = kpi.tone == 'good'
        ? palette.success
        : kpi.tone == 'bad'
            ? palette.danger
            : palette.textSecondary;
    final arrow = switch (kpi.direction) {
      'up' => Icons.arrow_upward_rounded,
      'down' => Icons.arrow_downward_rounded,
      _ => null,
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconForKpi(kpi.key), color: palette.kpiAt(index)),
          const SizedBox(height: AppSpacing.sm),
          Text(kpi.label, style: theme.textTheme.labelMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
          Text(kpi.value, style: theme.textTheme.headlineSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (kpi.deltaText.isNotEmpty)
            Row(
              children: [
                if (arrow != null) Icon(arrow, size: 12, color: deltaColor),
                Expanded(
                  child: Text(kpi.deltaText, style: theme.textTheme.labelSmall?.copyWith(color: deltaColor)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Vertical bars with a dashed-style target line. Percentages are server-computed.
class _BarChart extends StatelessWidget {
  const _BarChart({required this.bars, required this.target});

  final List<AnalyticsBar> bars;
  final double target;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    const chartHeight = 140.0;
    return Column(
      children: [
        SizedBox(
          height: chartHeight,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: chartHeight * (target.clamp(0, 100) / 100),
                child: Container(height: 1, color: palette.accent.withValues(alpha: 0.6)),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final bar in bars)
                    Expanded(
                      child: Semantics(
                        label: '${bar.label}: ${Fmt.number(bar.percent)}%',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Container(
                            height: chartHeight * (bar.percent.clamp(0, 100) / 100),
                            decoration: BoxDecoration(
                              color: bar.percent >= target ? palette.chart : palette.chart.withValues(alpha: 0.45),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            for (final bar in bars)
              Expanded(
                child: Text(
                  bar.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('Line: ${target.round()}% target', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: palette.accent)),
      ],
    );
  }
}

class _WeekBar extends StatelessWidget {
  const _WeekBar({required this.bar, required this.target});

  final AnalyticsBar bar;
  final int target;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(width: 72, child: Text(bar.label, style: Theme.of(context).textTheme.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: (bar.percent / 100).clamp(0, 1),
                minHeight: 8,
                backgroundColor: palette.surfaceMuted,
                color: bar.percent >= target ? palette.success : palette.warning,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text('${bar.percent.round()}%', style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight});

  final AnalyticsInsight insight;

  @override
  Widget build(BuildContext context) => AppCard(
        color: context.palette.card,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(insight.emoji.isEmpty ? '💡' : insight.emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(insight.title, style: Theme.of(context).textTheme.titleSmall),
                  if (insight.text.isNotEmpty) Text(insight.text, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      );
}
