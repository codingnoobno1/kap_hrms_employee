import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/presence_models.dart';
import '../../domain/presence_repository.dart';
import '../cubit/presence_cubits.dart';
import '../widgets/presence_widgets.dart';

String punchesText(List<CorrectionPunch> punches) {
  if (punches.isEmpty) return 'No punches';
  return punches.map((p) => '${p.type.toLowerCase() == 'out' ? 'Out' : 'In'} ${Fmt.time(p.at)}').join(' · ');
}

/// E03. My attendance corrections, with withdraw while still pending.
class MyCorrectionsPage extends StatelessWidget {
  const MyCorrectionsPage({super.key});

  @override
  Widget build(BuildContext context) => PresenceListScaffold<MyCorrectionsCubit, AttendanceCorrection>(
        title: 'My corrections',
        create: () => MyCorrectionsCubit(sl()),
        newLabel: 'New correction',
        onNew: (context) => context.push<bool>(Routes.requestCorrection),
        empty: const EmptyStateView(
          icon: Icons.build_circle_outlined,
          title: 'No corrections',
          message: 'If a punch is missing or wrong, request a correction and your approver will fix it.',
        ),
        itemBuilder: (context, c) => CorrectionCard(
          correction: c,
          trailing: c.canWithdraw
              ? Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: context.palette.danger),
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text('Withdraw'),
                    onPressed: () async {
                      final cubit = context.read<MyCorrectionsCubit>();
                      final ok = await confirmAction(
                        context,
                        title: 'Withdraw this correction?',
                        message: 'Your approver will no longer see it.',
                        confirmLabel: 'Withdraw',
                        cancelLabel: 'Keep',
                      );
                      if (!ok) return;
                      final error = await cubit.withdraw(c);
                      if (context.mounted) showOutcome(context, error, 'Correction withdrawn.');
                    },
                  ),
                )
              : null,
        ),
      );
}

/// One correction, used by My corrections and the approvals queue.
class CorrectionCard extends StatelessWidget {
  const CorrectionCard({super.key, required this.correction, this.trailing, this.showPerson = false});

  final AttendanceCorrection correction;
  final Widget? trailing;
  final bool showPerson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  showPerson && correction.employeeName != null
                      ? '${correction.employeeName} · ${Fmt.dayDate(correction.date)}'
                      : Fmt.dayDate(correction.date),
                  style: theme.textTheme.titleSmall,
                ),
              ),
              StatusChip(label: correction.status.name, tone: correction.status.tone),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('Recorded: ${punchesText(correction.originalPunches)}', style: theme.textTheme.bodySmall),
          Text('Asked for: ${punchesText(correction.requestedPunches)}', style: theme.textTheme.bodySmall),
          if (correction.reason.isNotEmpty) Text(correction.reason, style: theme.textTheme.bodySmall),
          if (trailing != null) ...[const SizedBox(height: AppSpacing.xs), trailing!],
        ],
      ),
    );
  }
}

/// E02. Request a fix for a missed or wrong punch.
class RequestCorrectionPage extends StatefulWidget {
  const RequestCorrectionPage({super.key, this.date});

  /// Pre-filled when opened from a day on the attendance screens.
  final DateTime? date;

  @override
  State<RequestCorrectionPage> createState() => _RequestCorrectionPageState();
}

class _RequestCorrectionPageState extends State<RequestCorrectionPage> with FormSubmitter {
  final _comment = TextEditingController();
  late DateTime _date = widget.date ?? DateUtils.dateOnly(DateTime.now());
  String _reason = correctionReasons.first.$1;
  Duration? _in;
  Duration? _out;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_in == null) return showProblem('Choose the check-in time.');
    if (_out != null && _out! <= _in!) return showProblem('Check-out must be after check-in.');
    await submit(
      (key) => sl<PresenceRepository>().requestCorrection(
        date: _date,
        reasonCode: _reason,
        comment: _comment.text.trim(),
        checkIn: _in!,
        checkOut: _out,
        idempotencyKey: key,
      ),
      success: 'Correction sent for approval.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance correction')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            DateField(
              label: 'Day',
              value: _date,
              firstDate: today.subtract(const Duration(days: 62)),
              lastDate: today,
              enabled: !busy,
              onChanged: (d) {
                setState(() => _date = d);
                formChanged();
              },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _reason,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Reason', prefixIcon: Icon(Icons.help_outline_rounded)),
              items: [
                for (final (code, label) in correctionReasons)
                  DropdownMenuItem(value: code, child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: busy
                  ? null
                  : (v) {
                      setState(() => _reason = v ?? _reason);
                      formChanged();
                    },
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: TimeField(
                    label: 'Check-in',
                    value: _in,
                    enabled: !busy,
                    onChanged: (t) {
                      setState(() => _in = t);
                      formChanged();
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TimeField(
                    label: 'Check-out (optional)',
                    value: _out,
                    enabled: !busy,
                    onChanged: (t) {
                      setState(() => _out = t);
                      formChanged();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _comment,
              label: 'Comment (optional)',
              maxLines: 3,
              maxLength: 2000,
              enabled: !busy,
              onChanged: (_) => formChanged(),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              FormErrorBox(message: errorMessage!, errors: errorList),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppPrimaryButton(label: 'Send for approval', icon: Icons.send_rounded, loading: busy, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
