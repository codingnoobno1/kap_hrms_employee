import 'package:flutter/material.dart';
import '../../../search/presentation/search_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../../core/widgets/kpi_tile.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../domain/recruitment_models.dart';
import '../cubit/manage_cubits.dart';

/// HR: jobs, applicants and the shortlist.
class ManagePage extends StatelessWidget {
  const ManagePage({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: const BrandAppBar(title: 'Manage', actions: [SearchButton(), NotificationBell()]),
          body: Column(
            children: [
              const TabBar(tabs: [Tab(text: 'Jobs'), Tab(text: 'Applicants'), Tab(text: 'Shortlisted')]),
              Expanded(
                child: TabBarView(
                  children: [
                    BlocProvider(create: (_) => JobsCubit(sl())..load(), child: const _JobsTab()),
                    BlocProvider(create: (_) => ApplicationsCubit(sl())..load(), child: const _ApplicationsTab()),
                    BlocProvider(
                      create: (_) => ApplicationsCubit(sl(), stage: 'Shortlisted')..load(),
                      child: const _ApplicationsTab(shortlist: true),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _JobsTab extends StatelessWidget {
  const _JobsTab();

  @override
  Widget build(BuildContext context) => BlocBuilder<JobsCubit, LoadState<JobsOverview>>(
        builder: (context, state) => LoadStateView<JobsOverview>(
          state: state,
          onRefresh: context.read<JobsCubit>().refresh,
          padding: const EdgeInsets.all(AppSpacing.page),
          isEmpty: (d) => d.jobs.isEmpty && (d.dashboard?.kpis.isEmpty ?? true),
          empty: const EmptyStateView(icon: Icons.work_outline_rounded, title: 'No jobs yet', message: 'Jobs created on the HR portal appear here.'),
          builder: (context, data) => [
            if (data.dashboard != null && data.dashboard!.kpis.isNotEmpty) ...[
              KpiGrid(children: [
                for (final (i, kpi) in data.dashboard!.kpis.where((k) => k.isAvailable).take(4).indexed)
                  KpiTile(label: kpi.title, value: kpi.value, unit: kpi.unit, color: context.palette.kpiAt(i), icon: iconForKpi(kpi.key)),
              ]),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (data.jobs.isEmpty) const AppCard(child: Text('No jobs yet.')),
            for (final job in data.jobs) ...[
              _JobCard(job: job),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      );
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.job});

  final JobItem job;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = switch (job.status.toLowerCase()) {
      'published' || 'open' || 'active' => 'success',
      'closed' || 'expired' => 'danger',
      'paused' || 'on-hold' => 'warning',
      _ => 'neutral',
    };
    final meta = [job.department, job.location, job.employmentType, job.workMode].where((s) => s.isNotEmpty).join(' · ');
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(job.title, style: theme.textTheme.titleSmall)),
              const SizedBox(width: AppSpacing.sm),
              StatusChip(label: job.status, tone: tone),
            ],
          ),
          if (meta.isNotEmpty) Text(meta, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.md,
            children: [
              if (job.salaryRange != null && job.salaryRange!.isNotEmpty) Text(job.salaryRange!, style: theme.textTheme.labelMedium),
              if (job.expiresOn != null) Text('Closes ${Fmt.date(job.expiresOn)}', style: theme.textTheme.labelMedium),
              if (job.updatedAt != null) Text('Updated ${Fmt.relative(job.updatedAt)}', style: theme.textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _ApplicationsTab extends StatelessWidget {
  const _ApplicationsTab({this.shortlist = false});

  final bool shortlist;

  @override
  Widget build(BuildContext context) => BlocBuilder<ApplicationsCubit, LoadState<List<ApplicationItem>>>(
        builder: (context, state) => LoadStateView<List<ApplicationItem>>(
          state: state,
          onRefresh: context.read<ApplicationsCubit>().refresh,
          padding: const EdgeInsets.all(AppSpacing.page),
          isEmpty: (items) => items.isEmpty,
          empty: EmptyStateView(
            icon: Icons.people_outline_rounded,
            title: shortlist ? 'No one shortlisted yet' : 'No applicants yet',
            message: shortlist ? 'Shortlisted applicants appear here.' : 'Applications to your jobs appear here.',
          ),
          builder: (context, items) => [
            for (final item in items) ...[
              _ApplicationCard(application: item),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      );
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.application});

  final ApplicationItem application;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => _showDetail(context),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: palette.accent.withValues(alpha: 0.14),
            child: Text(Fmt.initials(application.candidate.displayName), style: TextStyle(color: palette.accent, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(application.candidate.displayName, style: theme.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(application.jobTitle, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('Applied ${Fmt.date(application.appliedAt)}', style: theme.textTheme.labelSmall),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          StatusChip(label: application.stage.name, tone: application.stage.tone),
        ],
      ),
    );
  }

  void _showDetail(BuildContext context) {
    final cubit = context.read<ApplicationsCubit>();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(application.candidate.displayName, style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              InfoRow(label: 'Job', value: application.jobTitle),
              InfoRow(label: 'Stage', value: application.stage.name),
              InfoRow(label: 'Applied', value: Fmt.date(application.appliedAt)),
              if (application.rating != null) InfoRow(label: 'Rating', value: Fmt.number(application.rating)),
              if (application.isUndecided) ...[
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: context.palette.danger),
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Reject'),
                        onPressed: () => _decide(context, sheetContext, cubit, ApplicationDecision.reject),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Shortlist'),
                        onPressed: () => _decide(context, sheetContext, cubit, ApplicationDecision.shortlist),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _decide(
    BuildContext context,
    BuildContext sheetContext,
    ApplicationsCubit cubit,
    ApplicationDecision decision,
  ) async {
    final reason = await showDialog<String>(context: sheetContext, builder: (_) => _ReasonDialog(decision: decision));
    if (reason == null || !sheetContext.mounted) return;
    Navigator.of(sheetContext).pop();
    final error = await cubit.decide(application, decision, reason);
    if (!context.mounted) return;
    if (error == null) {
      AppSnackbar.success(context, decision == ApplicationDecision.shortlist ? 'Shortlisted.' : 'Rejected.');
    } else {
      AppSnackbar.exception(context, error);
    }
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.decision});

  final ApplicationDecision decision;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('${widget.decision.label} applicant'),
        content: TextField(
          controller: _controller,
          autofocus: true,
          maxLines: 3,
          maxLength: 1000,
          decoration: const InputDecoration(labelText: 'Reason'),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: _controller.text.trim().isEmpty ? null : () => Navigator.pop(context, _controller.text.trim()),
            child: Text(widget.decision.label),
          ),
        ],
      );
}
