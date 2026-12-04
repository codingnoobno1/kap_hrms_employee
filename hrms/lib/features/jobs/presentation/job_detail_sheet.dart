import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/load_cubit.dart';
import '../../../core/di/injection.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/hr_widgets.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../recruitment/domain/recruitment_models.dart';
import 'jobs_cubits.dart';

/// "View Job Details" (reference 03): header block, summary, description,
/// responsibilities and qualifications.
Future<void> showJobDetail(BuildContext context, JobItem job) => showAppSheet<void>(
      context,
      title: 'View Job Details',
      child: BlocProvider(
        create: (_) => JobDetailCubit(sl(), job.id)..load(),
        child: BlocBuilder<JobDetailCubit, LoadState<JobDetail>>(
          builder: (context, state) => LoadStateView<JobDetail>(
            state: state,
            onRefresh: context.read<JobDetailCubit>().refresh,
            builder: (context, d) => jobDetailContent(context, d),
          ),
        ),
      ),
    );

List<Widget> jobDetailContent(BuildContext context, JobDetail d) {
  final theme = Theme.of(context);
  final palette = context.palette;
  final j = d.job;
  return [
    Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: palette.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(j.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                if (j.department.isNotEmpty) Text(j.department, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Icon(Icons.calendar_month_outlined, size: 15, color: palette.textSecondary),
                    const SizedBox(width: 4),
                    Flexible(child: Text('Posted: ${Fmt.date(d.publishedAt)}', style: theme.textTheme.bodySmall)),
                  ],
                ),
              ],
            ),
          ),
          HrStatusPill(j.status),
        ],
      ),
    ),
    SheetSection(
      icon: Icons.work_outline_rounded,
      title: 'Job Summary',
      child: KeyValueCard(rows: [
        ('Location', j.location),
        ('Job Type', [j.employmentType, j.workMode].where((s) => s.isNotEmpty).join(' · ')),
        ('Experience', j.experience),
        ('Salary', j.salaryRange ?? 'Not disclosed'),
        ('Expiry Date', Fmt.date(j.expiresOn)),
      ]),
    ),
    if (j.summary.isNotEmpty)
      SheetSection(icon: Icons.description_outlined, title: 'Job Description', child: _TextCard(text: j.summary)),
    if (d.responsibilities.isNotEmpty)
      SheetSection(icon: Icons.track_changes_rounded, title: 'Key Responsibilities', child: _BulletCard(items: d.responsibilities)),
    if (d.requirements.isNotEmpty)
      SheetSection(icon: Icons.school_outlined, title: 'Required Qualifications', child: _BulletCard(items: d.requirements)),
    const SizedBox(height: AppSpacing.xl),
  ];
}

class _TextCard extends StatelessWidget {
  const _TextCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(border: Border.all(color: context.palette.border), borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5)),
      );
}

class _BulletCard extends StatelessWidget {
  const _BulletCard({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(border: Border.all(color: context.palette.border), borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('- $item', style: Theme.of(context).textTheme.bodyMedium),
              ),
          ],
        ),
      );
}
