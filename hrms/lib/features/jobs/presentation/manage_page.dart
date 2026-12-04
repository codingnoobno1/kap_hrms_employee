import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/load_cubit.dart';
import '../../../core/di/injection.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/hr_widgets.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../../core/widgets/state_views.dart';
import '../../applicants/presentation/applicant_list.dart';
import '../../applicants/presentation/applicants_cubits.dart';
import '../../recruitment/domain/recruitment_models.dart';
import '../../shell/hr_header.dart';
import 'job_detail_sheet.dart';
import 'jobs_cubits.dart';

/// Manage tab (reference 02): Jobs · Applicants · Shortlisted.
class ManagePage extends StatefulWidget {
  const ManagePage({super.key});

  @override
  State<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<ManagePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => JobsCubit(sl())..load()),
          BlocProvider(create: (_) => ApplicantsCubit(sl())..load()),
          BlocProvider(create: (_) => ApplicantQueryCubit()),
        ],
        child: Scaffold(
          appBar: const HrHeader(),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, 0),
                child: SegmentedTabs(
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
                    const _JobsTab(),
                    const ApplicantList(),
                    BlocProvider(
                      create: (_) => ApplicantsCubit(sl(), stage: 'Shortlisted')..load(),
                      child: BlocProvider(create: (_) => ApplicantQueryCubit(), child: const ApplicantList(showFilters: false)),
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
  Widget build(BuildContext context) => BlocBuilder<JobsCubit, LoadState<List<JobItem>>>(
        builder: (context, state) => LoadStateView<List<JobItem>>(
          state: state,
          onRefresh: context.read<JobsCubit>().refresh,
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, AppSpacing.xxl),
          isEmpty: (jobs) => jobs.isEmpty,
          empty: const EmptyStateView(icon: Icons.work_outline_rounded, title: 'No jobs yet', message: 'Jobs created on the HR portal appear here.'),
          builder: (context, jobs) => [
            for (final job in jobs) ...[
              JobCard(job: job),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      );
}

/// A job (reference 02): title, status pill, department · location, expiry, type ·
/// experience · salary, and the view / status actions.
class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.job});

  final JobItem job;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final place = [job.department, job.location].where((s) => s.isNotEmpty).join(' • ');
    final facts = [job.employmentType, job.experience, job.salaryRange ?? ''].where((s) => s.isNotEmpty).join(' • ');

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
              Expanded(child: Text(job.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
              const SizedBox(width: AppSpacing.sm),
              HrStatusPill(job.status),
            ],
          ),
          Row(
            children: [
              Expanded(child: Text(place, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall)),
              if (job.expiresOn != null)
                Flexible(child: Text('Expiry Date: ${Fmt.date(job.expiresOn)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary))),
            ],
          ),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(facts, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              SquareActionButton(
                icon: Icons.visibility_outlined,
                tooltip: 'View job details',
                color: palette.accent,
                onTap: () => showJobDetail(context, job),
              ),
              const SizedBox(width: AppSpacing.sm),
              SquareActionButton(
                icon: Icons.edit_note_rounded,
                tooltip: 'Change status',
                color: HrStatusColors.shortlisted,
                onTap: () => _changeStatus(context),
              ),
              const Spacer(),
              if (job.lastStatusUpdatedOn != null)
                Flexible(
                  child: Text(
                    'Last Status Updated: ${Fmt.date(job.lastStatusUpdatedOn)}',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Active jobs can be deactivated and inactive ones reactivated. Draft and expired jobs
  /// are changed on the HR portal, where the full job form lives.
  Future<void> _changeStatus(BuildContext context) async {
    final cubit = context.read<JobsCubit>();
    final s = job.status.toLowerCase();
    final target = s == 'active' ? 'Inactive' : (s == 'inactive' ? 'Active' : null);
    if (target == null) {
      AppSnackbar.info(context, '${job.status} jobs are edited on the HR portal.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(target == 'Active' ? 'Activate this job?' : 'Deactivate this job?'),
        content: Text(target == 'Active'
            ? '"${job.title}" will be open to applicants again.'
            : '"${job.title}" will stop taking applications. You can activate it again later.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(target == 'Active' ? 'Activate' : 'Deactivate')),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await cubit.changeStatus(job, target);
    if (!context.mounted) return;
    if (error == null) {
      AppSnackbar.success(context, target == 'Active' ? 'Job activated.' : 'Job deactivated.');
    } else {
      AppSnackbar.exception(context, error);
    }
  }
}
