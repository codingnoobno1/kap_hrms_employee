import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/load_cubit.dart';
import '../../../core/di/injection.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/hr_widgets.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../recruitment/domain/recruitment_models.dart';
import 'applicants_cubits.dart';

/// "Full Application Details" (reference 07): summary block, personal and professional
/// details, recent activity, and Shortlist / Reject while undecided.
///
/// Personal fields the reference shows (gender, marital status, address) are not in the
/// mobile contract, so they are not shown; nothing is invented.
Future<void> showApplicantDetail(BuildContext context, ApplicationItem application) => showAppSheet<void>(
      context,
      title: 'Full Application Details',
      child: BlocProvider(
        create: (_) => ApplicantDetailCubit(sl(), application.id)..load(),
        child: _DetailBody(application: application),
      ),
    );

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.application});

  final ApplicationItem application;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ApplicantDetailCubit>();
    return BlocBuilder<ApplicantDetailCubit, LoadState<ApplicantDetailData>>(
      builder: (context, state) => LoadStateView<ApplicantDetailData>(
        state: state,
        onRefresh: cubit.refresh,
        builder: (context, data) {
          final a = data.detail.summary;
          final c = data.candidate;
          return [
            _SummaryBlock(application: a),
            SheetSection(
              icon: Icons.badge_outlined,
              title: 'Personal Information',
              child: KeyValueCard(rows: [
                ('Email', c?.email),
                ('Phone', c?.phone),
              ]),
            ),
            SheetSection(
              icon: Icons.work_outline_rounded,
              title: 'Professional Details',
              child: KeyValueCard(rows: [
                ('Applied for', a.jobTitle),
                ('Experience', c?.experienceYears == null ? null : '${Fmt.number(c!.experienceYears)} years'),
                ('Skills', c == null || c.skills.isEmpty ? null : c.skills.join(', ')),
                ('Rating', a.rating == null ? null : '${Fmt.number(a.rating)}/5'),
                ('Source', data.detail.source),
                ('Documents', '${data.detail.documentCount}'),
              ]),
            ),
            if (data.detail.activity.isNotEmpty)
              SheetSection(
                icon: Icons.history_rounded,
                title: 'Recent Activity',
                child: KeyValueCard(rows: [
                  for (final e in data.detail.activity.take(5))
                    (Fmt.date(e.at), [e.summary, if (e.actor != null) e.actor!].join(' · ')),
                ]),
              ),
            if (a.isUndecided) ...[
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: HrStatusColors.danger),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Reject'),
                      onPressed: () => _decide(context, cubit, ApplicationDecision.reject),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Shortlist'),
                      onPressed: () => _decide(context, cubit, ApplicationDecision.shortlist),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
          ];
        },
      ),
    );
  }

  Future<void> _decide(BuildContext context, ApplicantDetailCubit cubit, ApplicationDecision decision) async {
    final reason = await showDialog<String>(context: context, builder: (_) => _ReasonDialog(decision: decision));
    if (reason == null) return;
    final error = await cubit.decide(decision, reason);
    if (!context.mounted) return;
    if (error == null) {
      AppSnackbar.success(context, decision == ApplicationDecision.shortlist ? 'Shortlisted.' : 'Rejected.');
    } else {
      AppSnackbar.exception(context, error);
    }
  }
}

class _SummaryBlock extends StatelessWidget {
  const _SummaryBlock({required this.application});

  final ApplicationItem application;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: palette.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(application.candidate.displayName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text(application.jobTitle, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Icon(Icons.calendar_month_outlined, size: 15, color: palette.textSecondary),
                    const SizedBox(width: 4),
                    Flexible(child: Text('Applied: ${Fmt.date(application.appliedAt)}', style: theme.textTheme.bodySmall)),
                  ],
                ),
              ],
            ),
          ),
          HrStatusPill(application.stage.name.isEmpty ? 'Applied' : application.stage.name),
        ],
      ),
    );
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
