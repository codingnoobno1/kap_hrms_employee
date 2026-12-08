import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/common_models.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../../core/widgets/hr_kpi_tile.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notifications/presentation/cubit/notifications_cubit.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../../search/presentation/search_page.dart';
import '../../domain/recruitment_models.dart';
import '../cubit/manage_cubits.dart';
import '../widgets/recruitment_sheets.dart';

/// Admin / HR Home Dashboard matching reference `35-hr-home.png`:
/// 3 KPI tiles (Total Jobs, Active Jobs, Total Applicants), collapsible Interview Schedule,
/// and Applicants Analytics (Job Title Wise & Stage Wise).
class HrDashboardPage extends StatelessWidget {
  const HrDashboardPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => HrDashboardCubit(sl())..load(),
        child: const _HrDashboardView(),
      );
}

class _HrDashboardView extends StatelessWidget {
  const _HrDashboardView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HrDashboardCubit>();
    return Scaffold(
      appBar: const BrandAppBar(actions: [SearchButton(), NotificationBell()]),
      body: BlocBuilder<HrDashboardCubit, LoadState<RecruitmentDashboard>>(
        builder: (context, state) => LoadStateView<RecruitmentDashboard>(
          state: state,
          onRefresh: () async {
            final unread = context.read<UnreadCountCubit>();
            await Future.wait([cubit.refresh(), unread.refresh()]);
          },
          skeleton: const SkeletonDashboard(),
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xxl),
          builder: (context, data) => [
            _KpiRow(kpis: data.kpis.where((k) => k.isAvailable).take(3).toList()),
            const SizedBox(height: AppSpacing.xl),
            _InterviewScheduleCard(interviews: data.upcomingInterviews),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Icon(Icons.bar_chart_rounded, color: context.palette.accent),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Applicants Analytics',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _AnalyticsCard(
              icon: Icons.work_outline_rounded,
              title: 'Job Title Wise',
              rows: data.byJobTitle,
            ),
            if (data.byStage.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              _AnalyticsCard(
                icon: Icons.timeline_rounded,
                title: 'Stage Wise',
                rows: data.byStage,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.kpis});

  final List<Kpi> kpis;

  @override
  Widget build(BuildContext context) {
    final display = kpis.isNotEmpty
        ? kpis
        : const [
            Kpi(key: 'total-jobs', title: 'Total Jobs', value: '0'),
            Kpi(key: 'active-jobs', title: 'Active Jobs', value: '0'),
            Kpi(key: 'total-applicants', title: 'Total Applicants', value: '0'),
          ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, kpi) in display.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: HrKpiTile(
                title: kpi.title,
                value: kpi.value,
                color: hrKpiColors[i % hrKpiColors.length],
                icon: iconForHrKpi(kpi.key),
                onTap: () => context.go(Routes.manage),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InterviewScheduleCard extends StatefulWidget {
  const _InterviewScheduleCard({required this.interviews});

  final List<InterviewItem> interviews;

  @override
  State<_InterviewScheduleCard> createState() => _InterviewScheduleCardState();
}

class _InterviewScheduleCardState extends State<_InterviewScheduleCard> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.border),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Row(
              children: [
                Icon(Icons.forum_outlined, size: 20, color: palette.textPrimary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Interview Schedule',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                CircleAvatar(
                  radius: 15,
                  backgroundColor: palette.card,
                  child: Text(
                    '${widget.interviews.length}',
                    style: TextStyle(color: palette.accent, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: palette.textSecondary),
              ],
            ),
          ),
          if (_open) ...[
            const SizedBox(height: AppSpacing.md),
            if (widget.interviews.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Text(
                  'No interviews scheduled yet.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
                ),
              )
            else
              for (final interview in widget.interviews.take(3)) ...[
                HrInterviewCard(
                  interview: interview,
                  onTap: () => showHrInterviewDetail(context, interview),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            if (widget.interviews.length > 3)
              TextButton(
                onPressed: () => context.go(Routes.interviews),
                child: const Text('See all interviews'),
              ),
          ],
        ],
      ),
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  const _AnalyticsCard({required this.icon, required this.title, required this.rows});

  final IconData icon;
  final String title;
  final List<CountRow> rows;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final max = rows.fold<int>(1, (m, r) => r.count > m ? r.count : m);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: palette.textSecondary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                'Analytics appear once applications arrive.',
                style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
              ),
            ),
          for (final (i, row) in rows.take(8).indexed) ...[
            if (i > 0) Divider(color: palette.border, height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(row.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(flex: 5, child: _CountBar(fraction: row.count / max, count: row.count)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CountBar extends StatelessWidget {
  const _CountBar({required this.fraction, required this.count});

  final double fraction;
  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: '$count',
      child: LayoutBuilder(
        builder: (context, c) {
          final width = (c.maxWidth * fraction.clamp(0.0, 1.0)).clamp(30.0, c.maxWidth);
          return Container(
            height: 22,
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            alignment: Alignment.centerLeft,
            child: Container(
              width: width,
              height: 22,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF555555), Color(0xFFAAAAAA)]),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              alignment: Alignment.centerRight,
              child: Container(
                constraints: const BoxConstraints(minWidth: 16),
                height: 16,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$count',
                  style: TextStyle(fontSize: 10, color: palette.accent, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
