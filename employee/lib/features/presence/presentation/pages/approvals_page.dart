import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/presence_models.dart';
import '../cubit/presence_cubits.dart';
import '../widgets/presence_widgets.dart';
import 'corrections_pages.dart';
import 'gate_pass_pages.dart';
import 'on_duty_pages.dart';

/// Which queue the approvals screen opens on.
enum ApprovalTab { leave, passes, corrections, onDuty }

/// Leave, gate pass, correction and on-duty requests waiting for the caller's decision,
/// one tab per queue the caller may decide. Decisions go through the same services as the
/// HR web portal, which enforces who may decide what.
class ApprovalsPage extends StatelessWidget {
  const ApprovalsPage({super.key, this.initial = ApprovalTab.leave});

  final ApprovalTab initial;

  @override
  Widget build(BuildContext context) {
    final session = context.read<AuthBloc>().state.session;
    final rights = ApprovalRights.fromPermissions((p) => session?.hasPermission(p) ?? false);
    final tabs = [
      if (rights.leave) ApprovalTab.leave,
      if (rights.passes) ApprovalTab.passes,
      if (rights.corrections) ApprovalTab.corrections,
      if (rights.onDuty) ApprovalTab.onDuty,
    ];

    if (tabs.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Approvals')),
        body: const Center(
          child: EmptyStateView(
            icon: Icons.verified_user_outlined,
            title: 'Nothing to approve',
            message: 'Your account does not approve requests.',
          ),
        ),
      );
    }

    final start = tabs.contains(initial) ? tabs.indexOf(initial) : 0;
    return BlocProvider(
      create: (_) => ApprovalsCubit(sl(), rights)..load(),
      child: DefaultTabController(
        length: tabs.length,
        initialIndex: start,
        child: BlocBuilder<ApprovalsCubit, LoadState<ApprovalQueues>>(
          builder: (context, state) {
            final q = state.data ?? const ApprovalQueues();
            String label(ApprovalTab t) => switch (t) {
                  ApprovalTab.leave => 'Leave (${q.leave.length})',
                  ApprovalTab.passes => 'Gate passes (${q.passes.length})',
                  ApprovalTab.corrections => 'Corrections (${q.corrections.length})',
                  ApprovalTab.onDuty => 'On duty (${q.onDuty.length})',
                };
            return Scaffold(
              appBar: AppBar(
                title: const Text('Approvals'),
                bottom: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [for (final t in tabs) Tab(text: state.data == null ? label(t).split(' (').first : label(t))],
                ),
              ),
              body: SafeArea(
                top: false,
                child: TabBarView(children: [for (final t in tabs) _Queue(tab: t, state: state)]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Queue extends StatelessWidget {
  const _Queue({required this.tab, required this.state});

  final ApprovalTab tab;
  final LoadState<ApprovalQueues> state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ApprovalsCubit>();
    return LoadStateView<ApprovalQueues>(
      state: state,
      onRefresh: cubit.refresh,
      isEmpty: (q) => switch (tab) {
        ApprovalTab.leave => q.leave.isEmpty,
        ApprovalTab.passes => q.passes.isEmpty,
        ApprovalTab.corrections => q.corrections.isEmpty,
        ApprovalTab.onDuty => q.onDuty.isEmpty,
      },
      empty: const EmptyStateView(
        icon: Icons.task_alt_rounded,
        title: 'All caught up',
        message: 'Nothing is waiting for your decision.',
      ),
      builder: (context, q) => switch (tab) {
        ApprovalTab.leave => [for (final r in q.leave) ..._spaced(_LeaveApprovalCard(row: r))],
        ApprovalTab.passes => [
            for (final p in q.passes)
              ..._spaced(GatePassCard(
                pass: p,
                showPerson: true,
                trailing: _DecisionButtons(
                  subject: "${p.displayName}'s ${p.typeLabel.toLowerCase()}",
                  decide: (d, c) => cubit.decidePass(p, d, comment: c),
                ),
              )),
          ],
        ApprovalTab.corrections => [
            for (final c in q.corrections)
              ..._spaced(CorrectionCard(
                correction: c,
                showPerson: true,
                trailing: _DecisionButtons(
                  subject: 'the correction for ${Fmt.dayDate(c.date)}',
                  decide: (d, comment) => cubit.decideCorrection(c, d, comment: comment),
                ),
              )),
          ],
        ApprovalTab.onDuty => [
            for (final r in q.onDuty)
              ..._spaced(OnDutyCard(
                request: r,
                showPerson: true,
                trailing: _DecisionButtons(
                  subject: "${r.displayName}'s on duty request",
                  decide: (d, c) => cubit.decideOnDuty(r, d, comment: c),
                ),
              )),
          ],
      },
    );
  }

  static List<Widget> _spaced(Widget child) => [child, const SizedBox(height: AppSpacing.sm)];
}

class _LeaveApprovalCard extends StatelessWidget {
  const _LeaveApprovalCard({required this.row});

  final LeaveApproval row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final cubit = context.read<ApprovalsCubit>();
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: palette.accent.withValues(alpha: 0.14),
                child: Text(Fmt.initials(row.displayName), style: TextStyle(color: palette.accent, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.displayName, style: theme.textTheme.titleSmall),
                    Text(
                      [if (row.designation != null) row.designation!, if (row.department != null) row.department!].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(row.employeeNumber, style: theme.textTheme.labelLarge?.copyWith(color: palette.accent)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(row.leaveType, style: theme.textTheme.titleSmall),
          InfoRow(label: 'Dates', value: Fmt.dateRange(row.from, row.to)),
          InfoRow(label: 'Duration', value: '${Fmt.number(row.days)} day${row.days == 1 ? '' : 's'}'),
          InfoRow(label: 'Applied on', value: Fmt.date(row.submittedAt)),
          if (row.reason.isNotEmpty) Text(row.reason, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.sm),
          if (row.isOwn)
            Text('This is your own request. Someone else decides it.', style: theme.textTheme.bodySmall)
          else
            _DecisionButtons(
              subject: "${row.displayName}'s ${row.leaveType}",
              allowCancel: true,
              decide: (d, c) => cubit.decideLeave(row, d, comment: c),
            ),
        ],
      ),
    );
  }
}

/// Approve / reject (and for leave, cancel). Reject and cancel ask for a reason.
class _DecisionButtons extends StatefulWidget {
  const _DecisionButtons({required this.subject, required this.decide, this.allowCancel = false});

  final String subject;
  final Future<AppException?> Function(String decision, String? comment) decide;
  final bool allowCancel;

  @override
  State<_DecisionButtons> createState() => _DecisionButtonsState();
}

class _DecisionButtonsState extends State<_DecisionButtons> {
  bool _busy = false;

  Future<void> _run(String decision) async {
    String? comment;
    if (decision != 'approve') {
      comment = await askReason(
        context,
        title: decision == 'reject' ? 'Reject request' : 'Cancel request',
        hint: decision == 'reject' ? 'Why is this being rejected?' : 'Why is this being cancelled?',
        confirmLabel: decision == 'reject' ? 'Reject' : 'Cancel request',
      );
      if (comment == null) return;
    } else {
      final ok = await confirmAction(
        context,
        title: 'Approve?',
        message: 'Approve ${widget.subject}.',
        confirmLabel: 'Approve',
      );
      if (!ok) return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    final error = await widget.decide(decision, comment);
    if (!mounted) return;
    setState(() => _busy = false);
    final verb = switch (decision) { 'approve' => 'Approved', 'reject' => 'Rejected', _ => 'Cancelled' };
    showOutcome(context, error, '$verb ${widget.subject}.');
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (_busy) return const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()));
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.success),
            onPressed: () => _run('approve'),
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Approve'),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: palette.danger),
            onPressed: () => _run('reject'),
            icon: const Icon(Icons.block_rounded, size: 18),
            label: const Text('Reject'),
          ),
        ),
        if (widget.allowCancel) ...[
          const SizedBox(width: AppSpacing.sm),
          IconButton(
            tooltip: 'Cancel request',
            onPressed: () => _run('cancel'),
            icon: Icon(Icons.close_rounded, color: palette.textSecondary),
          ),
        ],
      ],
    );
  }
}
