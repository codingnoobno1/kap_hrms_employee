import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_sheet.dart';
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

/// Leave Pending for Approval as a bottom sheet over Menu, matching
/// `reference/screens/33-leave-pending-approval.png`.
class LeavePendingApprovalSheet extends StatelessWidget {
  const LeavePendingApprovalSheet({super.key});

  static Future<void> open(BuildContext context) => showAppSheet<void>(
        context,
        title: 'Leave Pending for Approval',
        child: const LeavePendingApprovalSheet(),
      );

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => ApprovalsCubit(sl(), const ApprovalRights(leave: true))..load(),
        child: BlocBuilder<ApprovalsCubit, LoadState<ApprovalQueues>>(
          builder: (context, state) {
            final cubit = context.read<ApprovalsCubit>();
            return LoadStateView<ApprovalQueues>(
              state: state,
              onRefresh: cubit.refresh,
              isEmpty: (q) => q.leave.isEmpty,
              empty: const EmptyStateView(
                icon: Icons.task_alt_rounded,
                title: 'All caught up',
                message: 'No leave requests are waiting for your approval.',
              ),
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xs, AppSpacing.page, AppSpacing.xl),
              builder: (context, q) => [
                _PendingCountBanner(count: q.leave.length),
                const SizedBox(height: AppSpacing.md),
                for (final r in q.leave) ...[
                  _LeaveApprovalCard(row: r),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            );
          },
        ),
      );
}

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
        ApprovalTab.leave => [
            _PendingCountBanner(count: q.leave.length),
            const SizedBox(height: AppSpacing.md),
            for (final r in q.leave) ...[
              _LeaveApprovalCard(row: r),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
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

/// Warm amber count banner at the top of Leave Pending for Approval.
class _PendingCountBanner extends StatelessWidget {
  const _PendingCountBanner({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: dark ? palette.warning.withValues(alpha: 0.14) : const Color(0xFFFFF8E6),
        borderRadius: BorderRadius.circular(AppRadius.sm + 2),
        border: Border.all(
          color: dark ? palette.warning.withValues(alpha: 0.35) : const Color(0xFFF3E2B3),
        ),
      ),
      child: Text(
        '$count Leave request(s) awaiting approval',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: dark ? palette.warning : const Color(0xFF9A6B16),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LeaveCardTone {
  const _LeaveCardTone({required this.headerBg, required this.headerText, required this.accent});

  final Color headerBg;
  final Color headerText;
  final Color accent;

  static _LeaveCardTone resolve(String leaveType, {required bool dark}) {
    final lower = leaveType.toLowerCase();
    if (lower.contains('sick') || lower.contains('medical')) {
      return _LeaveCardTone(
        headerBg: dark ? const Color(0xFF3E1C2A) : const Color(0xFFFBE7EE),
        headerText: dark ? const Color(0xFFF8BBD0) : const Color(0xFF2F4388),
        accent: const Color(0xFFA82A68),
      );
    }
    if (lower.contains('earned') || lower.contains('annual') || lower.contains('privilege')) {
      return _LeaveCardTone(
        headerBg: dark ? const Color(0xFF1A3524) : const Color(0xFFE7F5EC),
        headerText: dark ? const Color(0xFFA5D6A7) : const Color(0xFF285580),
        accent: const Color(0xFF3A7D3F),
      );
    }
    return _LeaveCardTone(
      headerBg: dark ? const Color(0xFF1A2A48) : const Color(0xFFEAF1FE),
      headerText: dark ? const Color(0xFF90CAF9) : const Color(0xFF2B4A8B),
      accent: const Color(0xFF3563C8),
    );
  }
}

/// Redesign matching `reference/screens/33-leave-pending-approval.png`:
/// tinted leave-type header + Pending pill + info button, employee row with EMP ID,
/// 2×2 FROM / To / Duration / Applied On grid, REASON box, and Approve / Disapprove / Cancel Request.
class _LeaveApprovalCard extends StatelessWidget {
  const _LeaveApprovalCard({required this.row});

  static final _cardDate = DateFormat('dd MMM yyyy');

  final LeaveApproval row;

  String _fmtDate(DateTime? d) => d == null ? '—' : _cardDate.format(d);

  void _showInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(row.leaveType),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InfoRow(label: 'Employee', value: row.displayName),
              if (row.employeeNumber.isNotEmpty) InfoRow(label: 'EMP ID', value: row.employeeNumber),
              if ((row.designation ?? '').isNotEmpty) InfoRow(label: 'Designation', value: row.designation),
              if ((row.department ?? '').isNotEmpty) InfoRow(label: 'Department', value: row.department),
              InfoRow(label: 'From', value: _fmtDate(row.from)),
              InfoRow(label: 'To', value: _fmtDate(row.to)),
              InfoRow(label: 'Duration', value: '${Fmt.number(row.days)} ${row.days == 1 ? 'Day' : 'Days'}'),
              InfoRow(label: 'Applied On', value: _fmtDate(row.submittedAt)),
              if (row.waitingDays > 0)
                InfoRow(label: 'Waiting', value: '${row.waitingDays} day${row.waitingDays == 1 ? '' : 's'}'),
              if (row.reason.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text('Reason', style: Theme.of(dialogContext).textTheme.labelMedium),
                const SizedBox(height: 2),
                Text(row.reason, style: Theme.of(dialogContext).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;
    final tone = _LeaveCardTone.resolve(row.leaveType, dark: dark);
    final cubit = context.read<ApprovalsCubit>();
    final subtitle = [
      if ((row.designation ?? '').isNotEmpty) row.designation!,
      if ((row.department ?? '').isNotEmpty) row.department!,
    ].join(' · ');

    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: dark ? palette.border : const Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: tone.headerBg,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    row.leaveType,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: tone.headerText,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4A93B),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'Pending',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => _showInfo(context),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2563EB),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.info_outline_rounded, size: 14, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: tone.accent,
                      child: Text(
                        Fmt.initials(row.displayName),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.displayName,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (subtitle.isNotEmpty)
                            Text(
                              subtitle,
                              style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    if (row.employeeNumber.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'EMP ID',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            row.employeeNumber,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: tone.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1, color: palette.border),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _MetaField('FROM', _fmtDate(row.from))),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: _MetaField('To', _fmtDate(row.to))),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _MetaField(
                        'Duration',
                        '${Fmt.number(row.days)} ${row.days == 1 ? 'Day' : 'Days'}',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: _MetaField('Applied On', _fmtDate(row.submittedAt))),
                  ],
                ),
                if (row.reason.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: palette.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'REASON',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.textSecondary,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          row.reason,
                          style: theme.textTheme.bodySmall?.copyWith(color: palette.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (row.isOwn)
                  Text('This is your own request. Someone else decides it.', style: theme.textTheme.bodySmall)
                else
                  _LeaveDecisionBar(
                    subject: "${row.displayName}'s ${row.leaveType}",
                    decide: (d, c) => cubit.decideLeave(row, d, comment: c),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaField extends StatelessWidget {
  const _MetaField(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: context.palette.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.palette.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Three solid color buttons matching `reference/screens/33-leave-pending-approval.png`:
/// green `✓ Approve`, amber `⊘ Disapprove`, grey `× Cancel Request`.
class _LeaveDecisionBar extends StatefulWidget {
  const _LeaveDecisionBar({required this.subject, required this.decide});

  final String subject;
  final Future<AppException?> Function(String decision, String? comment) decide;

  @override
  State<_LeaveDecisionBar> createState() => _LeaveDecisionBarState();
}

class _LeaveDecisionBarState extends State<_LeaveDecisionBar> {
  bool _busy = false;

  Future<void> _run(String decision) async {
    String? comment;
    if (decision != 'approve') {
      comment = await askReason(
        context,
        title: decision == 'reject' ? 'Disapprove request' : 'Cancel request',
        hint: decision == 'reject' ? 'Why is this being disapproved?' : 'Why is this being cancelled?',
        confirmLabel: decision == 'reject' ? 'Disapprove' : 'Cancel Request',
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
    final verb = switch (decision) { 'approve' => 'Approved', 'reject' => 'Disapproved', _ => 'Cancelled' };
    showOutcome(context, error, '$verb ${widget.subject}.');
  }

  Widget _actionButton({
    required Color color,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
      ),
      onPressed: onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_busy) {
      return const Center(
        child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()),
      );
    }

    final approveBtn = _actionButton(
      color: const Color(0xFF539C52),
      icon: Icons.check_rounded,
      label: 'Approve',
      onPressed: () => _run('approve'),
    );
    final disapproveBtn = _actionButton(
      color: const Color(0xFFF3AE3D),
      icon: Icons.block_rounded,
      label: 'Disapprove',
      onPressed: () => _run('reject'),
    );
    final cancelBtn = _actionButton(
      color: const Color(0xFF7E8285),
      icon: Icons.close_rounded,
      label: 'Cancel Request',
      onPressed: () => _run('cancel'),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        if (constraints.maxWidth < 290 || textScale > 1.25) {
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [approveBtn, disapproveBtn, cancelBtn],
          );
        }
        return Row(
          children: [
            Expanded(flex: 10, child: approveBtn),
            const SizedBox(width: 6),
            Expanded(flex: 11, child: disapproveBtn),
            const SizedBox(width: 6),
            Expanded(flex: 13, child: cancelBtn),
          ],
        );
      },
    );
  }
}

/// Approve / reject for Gate Pass, Corrections, and On Duty queues.
class _DecisionButtons extends StatefulWidget {
  const _DecisionButtons({required this.subject, required this.decide});

  final String subject;
  final Future<AppException?> Function(String decision, String? comment) decide;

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
      ],
    );
  }
}
