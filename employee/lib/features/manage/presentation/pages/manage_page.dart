import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../../core/widgets/hr_widgets.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../../search/presentation/search_page.dart';
import '../../domain/recruitment_models.dart';
import '../cubit/manage_cubits.dart';
import '../widgets/recruitment_sheets.dart';
import '../widgets/shortlist_credentials_dialog.dart';
import 'create_job_page.dart';

/// Manage tab matching references `36-manage-jobs.png`, `39-manage-applicants.png`,
/// and `41-manage-shortlisted.png`: Jobs · Applicants · Shortlisted.
class ManagePage extends StatefulWidget {
  const ManagePage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<ManagePage> {
  late int _tab = widget.initialTab.clamp(0, 2);
  late final JobsCubit _jobsCubit = JobsCubit(sl())..load();
  late final ApplicationsCubit _appsCubit = ApplicationsCubit(sl())..load();
  late final ApplicationsCubit _shortlistCubit = ApplicationsCubit(sl(), stage: 'Shortlisted')..load();

  @override
  void dispose() {
    _jobsCubit.close();
    _appsCubit.close();
    _shortlistCubit.close();
    super.dispose();
  }

  Future<void> _refreshAllApplications() async {
    await Future.wait([_appsCubit.refresh(), _shortlistCubit.refresh()]);
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _jobsCubit),
          BlocProvider.value(value: _appsCubit),
        ],
        child: Scaffold(
          appBar: const BrandAppBar(actions: [SearchButton(), NotificationBell()]),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
                child: HrSegmentedTabs(
                  tabs: const [
                    (Icons.description_outlined, 'Jobs'),
                    (Icons.people_outline_rounded, 'Applicants'),
                    (Icons.fact_check_outlined, 'Shortlisted'),
                  ],
                  selected: _tab,
                  onSelect: (i) => setState(() => _tab = i),
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    _JobsTab(onCreated: _jobsCubit.refresh),
                    _ApplicantsTab(
                      cubit: _appsCubit,
                      shortlistMode: false,
                      onChanged: _refreshAllApplications,
                    ),
                    _ApplicantsTab(
                      cubit: _shortlistCubit,
                      shortlistMode: true,
                      onChanged: _refreshAllApplications,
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
  const _JobsTab({required this.onCreated});

  final Future<void> Function() onCreated;

  Future<void> _openCreateJob(BuildContext context) async {
    final created = await CreateJobPage.open(context);
    if (created == true) {
      await onCreated();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return BlocBuilder<JobsCubit, LoadState<JobsOverview>>(
      builder: (context, state) => LoadStateView<JobsOverview>(
        state: state,
        onRefresh: context.read<JobsCubit>().refresh,
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
        isEmpty: (d) => false,
        builder: (context, data) => [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${data.jobs.length} Job Opening${data.jobs.length == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: palette.textSecondary),
                ),
              ),
              FilledButton.icon(
                key: const Key('create_job_button'),
                onPressed: () => _openCreateJob(context),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF4B5563),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
                ),
                icon: const Icon(Icons.post_add_rounded, size: 18),
                label: const Text('Create Job'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (data.jobs.isEmpty)
            Column(
              children: [
                const EmptyStateView(
                  icon: Icons.work_outline_rounded,
                  title: 'No jobs yet',
                  message: 'Tap Create Job to publish an opening live to the Kapsons Careers page.',
                ),
                FilledButton.icon(
                  onPressed: () => _openCreateJob(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create New Job'),
                ),
              ],
            )
          else
            for (final job in data.jobs) ...[
              _JobCard(job: job),
              const SizedBox(height: AppSpacing.md),
            ],
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.job});

  final JobItem job;
  static final _ddmmyyyy = DateFormat('dd-MM-yyyy');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final place = [job.department, job.location].where((s) => s.isNotEmpty).join(' • ');
    final facts = [
      if (job.employmentType.isNotEmpty) job.employmentType,
      if (job.experience.isNotEmpty) job.experience,
      if (job.salaryRange != null && job.salaryRange!.isNotEmpty) job.salaryRange!,
    ].join(' • ');

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(job.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: AppSpacing.sm),
              HrStatusPill(job.status),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Expanded(
                child: Text(
                  place.isEmpty ? 'Kapsons' : place,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
                ),
              ),
              if (job.expiresOn != null) ...[
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    'Expiry: ${_ddmmyyyy.format(job.expiresOn!)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary),
                  ),
                ),
              ],
            ],
          ),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(facts, style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              SquareActionButton(
                icon: Icons.visibility_outlined,
                tooltip: 'View job details',
                color: palette.accent,
                onTap: () => showJobDetailSheet(context, job),
              ),
              const SizedBox(width: AppSpacing.sm),
              SquareActionButton(
                icon: Icons.edit_note_rounded,
                tooltip: job.status.toLowerCase() == 'active' ? 'Set Inactive' : 'Publish / Activate',
                color: HrStatusColors.shortlisted,
                onTap: () => _toggleStatus(context),
              ),
              const SizedBox(width: AppSpacing.sm),
              SquareActionButton(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Deactivate job',
                color: HrStatusColors.rejected,
                onTap: () => _deactivate(context),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: (job.lastStatusUpdatedOn != null || job.updatedAt != null)
                    ? Text(
                        'Updated: ${_ddmmyyyy.format(job.lastStatusUpdatedOn ?? job.updatedAt!)}',
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _toggleStatus(BuildContext context) async {
    final cubit = context.read<JobsCubit>();
    final isCurrentlyActive = job.status.toLowerCase() == 'active' || job.isPublished;
    final target = isCurrentlyActive ? 'Inactive' : 'Active';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(target == 'Active' ? 'Publish & Activate job?' : 'Set job Inactive?'),
        content: Text(
          target == 'Active'
              ? '"${job.title}" will go live on the Kapsons Careers page.'
              : '"${job.title}" will be hidden from the Careers page until reactivated.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(target == 'Active' ? 'Activate' : 'Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final err = await cubit.changeStatus(job, target);
    if (!context.mounted) return;
    if (err == null) {
      AppSnackbar.success(context, target == 'Active' ? 'Job published to Careers.' : 'Job set to Inactive.');
    } else {
      AppSnackbar.exception(context, err);
    }
  }

  Future<void> _deactivate(BuildContext context) async {
    if (job.status.toLowerCase() == 'inactive' && !job.isPublished) {
      AppSnackbar.info(context, 'This job is already inactive.');
      return;
    }
    final cubit = context.read<JobsCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Close / Deactivate job?'),
        content: Text('"${job.title}" will stop accepting applications on the Careers page.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final err = await cubit.changeStatus(job, 'Inactive');
    if (!context.mounted) return;
    if (err == null) {
      AppSnackbar.success(context, 'Job deactivated.');
    } else {
      AppSnackbar.exception(context, err);
    }
  }
}

enum _ReadFilter { all, unread, read }

class _ApplicantsTab extends StatefulWidget {
  const _ApplicantsTab({
    required this.cubit,
    required this.shortlistMode,
    required this.onChanged,
  });

  final ApplicationsCubit cubit;
  final bool shortlistMode;
  final Future<void> Function() onChanged;

  @override
  State<_ApplicantsTab> createState() => _ApplicantsTabState();
}

class _ApplicantsTabState extends State<_ApplicantsTab> {
  String _selectedJob = 'All Positions';
  _ReadFilter _filter = _ReadFilter.all;
  bool _newestFirst = true;

  List<ApplicationItem> _applyFilters(List<ApplicationItem> items) {
    Iterable<ApplicationItem> list = items;
    if (_selectedJob != 'All Positions') {
      list = list.where((a) => a.jobTitle == _selectedJob);
    }
    if (!widget.shortlistMode) {
      switch (_filter) {
        case _ReadFilter.all:
          break;
        case _ReadFilter.unread:
          list = list.where((a) => a.isUndecided);
        case _ReadFilter.read:
          list = list.where((a) => !a.isUndecided);
      }
    }
    final sorted = list.toList()
      ..sort((a, b) {
        final at = a.appliedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bt = b.appliedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return _newestFirst ? bt.compareTo(at) : at.compareTo(bt);
      });
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return BlocBuilder<ApplicationsCubit, LoadState<List<ApplicationItem>>>(
      bloc: widget.cubit,
      builder: (context, state) => LoadStateView<List<ApplicationItem>>(
        state: state,
        onRefresh: widget.cubit.refresh,
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, AppSpacing.xxl),
        isEmpty: (items) => items.isEmpty,
        empty: EmptyStateView(
          icon: Icons.people_outline_rounded,
          title: widget.shortlistMode ? 'No shortlisted applicants yet' : 'No applicants yet',
          message: widget.shortlistMode
              ? 'Shortlist applicants from the Applicants tab to start their onboarding and invite them to interviews.'
              : 'Applications submitted on kapson.com/careers appear here automatically.',
        ),
        builder: (context, items) {
          final positions = <String>{
            'All Positions',
            for (final a in items)
              if (a.jobTitle.trim().isNotEmpty) a.jobTitle.trim(),
          }.toList();
          if (!positions.contains(_selectedJob)) {
            _selectedJob = 'All Positions';
          }
          final visible = _applyFilters(items);

          return [
            Text('Select Job Position', style: theme.textTheme.labelMedium?.copyWith(color: palette.textSecondary)),
            const SizedBox(height: AppSpacing.xs),
            DropdownButtonFormField<String>(
              initialValue: _selectedJob,
              isExpanded: true,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  borderSide: BorderSide(color: palette.border),
                ),
              ),
              items: [for (final p in positions) DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => _selectedJob = v ?? 'All Positions'),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!widget.shortlistMode) ...[
                  Text('Filter:', style: theme.textTheme.labelMedium),
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _filter == _ReadFilter.all,
                    onSelected: (_) => setState(() => _filter = _ReadFilter.all),
                  ),
                  ChoiceChip(
                    label: const Text('Unread'),
                    selected: _filter == _ReadFilter.unread,
                    onSelected: (_) => setState(() => _filter = _ReadFilter.unread),
                  ),
                  ChoiceChip(
                    label: const Text('Read'),
                    selected: _filter == _ReadFilter.read,
                    onSelected: (_) => setState(() => _filter = _ReadFilter.read),
                  ),
                ],
                ActionChip(
                  avatar: const Icon(Icons.sort_rounded, size: 16),
                  label: Text(_newestFirst ? 'Sort: Newest' : 'Sort: Oldest'),
                  onPressed: () => setState(() => _newestFirst = !_newestFirst),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (visible.isEmpty)
              const EmptyStateView(
                icon: Icons.filter_list_off_rounded,
                title: 'No matching applicants',
                message: 'Try selecting All Positions or switching the filter.',
              )
            else
              for (final app in visible) ...[
                _ApplicantManageCard(
                  application: app,
                  cubit: widget.cubit,
                  shortlistMode: widget.shortlistMode,
                  onChanged: widget.onChanged,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
          ];
        },
      ),
    );
  }
}

class _ApplicantManageCard extends StatefulWidget {
  const _ApplicantManageCard({
    required this.application,
    required this.cubit,
    required this.shortlistMode,
    required this.onChanged,
  });

  final ApplicationItem application;
  final ApplicationsCubit cubit;
  final bool shortlistMode;
  final Future<void> Function() onChanged;

  @override
  State<_ApplicantManageCard> createState() => _ApplicantManageCardState();
}

class _ApplicantManageCardState extends State<_ApplicantManageCard> {
  final _remarks = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _shortlist() async {
    if (_busy) return;
    setState(() => _busy = true);
    final remark = _remarks.text.trim().isEmpty ? 'Shortlisted by HR for onboarding' : _remarks.text.trim();
    final outcome = await widget.cubit.decide(widget.application, ApplicationDecision.shortlist, remark);
    if (!mounted) return;
    setState(() => _busy = false);
    if (outcome.error != null) {
      AppSnackbar.exception(context, outcome.error!);
      return;
    }
    await widget.onChanged();
    if (!mounted) return;
    if (outcome.result?.credentials != null) {
      await showShortlistCredentialsDialog(context, outcome.result!.credentials!);
    } else {
      AppSnackbar.success(context, outcome.result?.message ?? 'Applicant shortlisted.');
    }
  }

  Future<void> _reject() async {
    if (_busy) return;
    final typed = _remarks.text.trim().isNotEmpty
        ? _remarks.text.trim()
        : await showDecisionReasonDialog(context, decision: ApplicationDecision.reject);
    if (typed == null || typed.isEmpty || !mounted) return;
    setState(() => _busy = true);
    final outcome = await widget.cubit.decide(widget.application, ApplicationDecision.reject, typed);
    if (!mounted) return;
    setState(() => _busy = false);
    if (outcome.error != null) {
      AppSnackbar.exception(context, outcome.error!);
      return;
    }
    await widget.onChanged();
    if (mounted) {
      AppSnackbar.success(context, 'Applicant rejected.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final a = widget.application;
    final leftColor = a.isShortlisted
        ? HrStatusColors.shortlisted
        : (a.isRejected ? HrStatusColors.rejected : palette.accent);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.border),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(border: Border(left: BorderSide(color: leftColor, width: 4))),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: leftColor,
                  child: Icon(
                    a.isShortlisted ? Icons.check_rounded : Icons.priority_high_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.candidate.displayName,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        a.jobTitle,
                        style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
                      ),
                    ],
                  ),
                ),
                HrStatusPill(a.stage.name.isEmpty ? 'Applied' : a.stage.name),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ContactLine(icon: Icons.email_outlined, label: 'Email', value: a.email.isEmpty ? '—' : a.email),
                  const SizedBox(height: 4),
                  _ContactLine(icon: Icons.phone_outlined, label: 'Phone', value: a.phone.isEmpty ? '—' : a.phone),
                  if (a.appliedAt != null) ...[
                    const SizedBox(height: 4),
                    _ContactLine(icon: Icons.calendar_today_outlined, label: 'Applied', value: Fmt.date(a.appliedAt)),
                  ],
                ],
              ),
            ),
            if (!widget.shortlistMode && a.isUndecided) ...[
              const SizedBox(height: AppSpacing.sm),
              Text('Status Remarks', style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              TextField(
                controller: _remarks,
                enabled: !_busy,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'Enter Status Remarks',
                  isDense: true,
                  contentPadding: const EdgeInsets.all(10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    borderSide: BorderSide(color: palette.border),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _CardActionButton(
                    icon: Icons.visibility_outlined,
                    label: 'View Details',
                    color: palette.accent,
                    onTap: _busy
                        ? null
                        : () async {
                            final changed = await showApplicantDetailSheet(context, a);
                            if (changed == true) await widget.onChanged();
                          },
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                if (widget.shortlistMode || a.isShortlisted)
                  Expanded(
                    child: _CardActionButton(
                      icon: Icons.event_available_outlined,
                      label: 'Invite Interview',
                      color: HrStatusColors.amberAction,
                      onTap: _busy
                          ? null
                          : () async {
                              final sent = await showInviteInterviewSheet(context, a);
                              if (sent == true) await widget.onChanged();
                            },
                    ),
                  )
                else
                  Expanded(
                    child: _CardActionButton(
                      icon: Icons.check_rounded,
                      label: _busy ? 'Saving...' : 'Shortlist',
                      color: HrStatusColors.shortlisted,
                      onTap: _busy ? null : _shortlist,
                    ),
                  ),
                if (!a.isRejected) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _CardActionButton(
                      icon: Icons.close_rounded,
                      label: 'Reject',
                      color: HrStatusColors.rejected,
                      onTap: _busy ? null : _reject,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactLine extends StatelessWidget {
  const _ContactLine({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 14, color: palette.textSecondary),
        const SizedBox(width: 6),
        SizedBox(
          width: 58,
          child: Text(label, style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary)),
        ),
        Expanded(
          child: Text(': $value', maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
        ),
      ],
    );
  }
}

class _CardActionButton extends StatelessWidget {
  const _CardActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: onTap == null ? color.withValues(alpha: 0.5) : color,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: Colors.white),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
