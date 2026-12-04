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

/// My on-duty requests.
class MyOnDutyPage extends StatelessWidget {
  const MyOnDutyPage({super.key});

  @override
  Widget build(BuildContext context) => PresenceListScaffold<MyOnDutyCubit, OnDutyRequest>(
        title: 'My on duty requests',
        create: () => MyOnDutyCubit(sl()),
        newLabel: 'Apply',
        onNew: (context) => context.push<bool>(Routes.applyOnDuty),
        empty: const EmptyStateView(
          icon: Icons.push_pin_outlined,
          title: 'No on duty requests',
          message: 'Apply for on duty when work takes you away from your usual location.',
        ),
        itemBuilder: (context, r) => OnDutyCard(
          request: r,
          trailing: r.canWithdraw
              ? Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: context.palette.danger),
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text('Withdraw'),
                    onPressed: () async {
                      final cubit = context.read<MyOnDutyCubit>();
                      final ok = await confirmAction(
                        context,
                        title: 'Withdraw this request?',
                        message: 'Your approver will no longer see it.',
                        confirmLabel: 'Withdraw',
                        cancelLabel: 'Keep',
                      );
                      if (!ok) return;
                      final error = await cubit.withdraw(r);
                      if (context.mounted) showOutcome(context, error, 'On duty request withdrawn.');
                    },
                  ),
                )
              : null,
        ),
      );
}

/// One on-duty request, used by My on duty and the approvals queue.
class OnDutyCard extends StatelessWidget {
  const OnDutyCard({super.key, required this.request, this.trailing, this.showPerson = false});

  final OnDutyRequest request;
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
                  showPerson ? request.displayName : request.purpose,
                  style: theme.textTheme.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusChip(label: request.status.name, tone: request.status.tone),
            ],
          ),
          if (showPerson) Text(request.purpose, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.xxs),
          Text('${Fmt.dateRange(request.fromDate, request.toDate)} · ${request.location}', style: theme.textTheme.bodySmall),
          if (request.reason.isNotEmpty) Text(request.reason, style: theme.textTheme.bodySmall, maxLines: 3, overflow: TextOverflow.ellipsis),
          if (request.decisionComment != null && request.decisionComment!.isNotEmpty)
            Text('Comment: ${request.decisionComment}', style: theme.textTheme.bodySmall),
          if (trailing != null) ...[const SizedBox(height: AppSpacing.xs), trailing!],
        ],
      ),
    );
  }
}

/// Apply for on-duty status (working away from the usual location).
class ApplyOnDutyPage extends StatefulWidget {
  const ApplyOnDutyPage({super.key});

  @override
  State<ApplyOnDutyPage> createState() => _ApplyOnDutyPageState();
}

class _ApplyOnDutyPageState extends State<ApplyOnDutyPage> with FormSubmitter {
  final _purpose = TextEditingController();
  final _location = TextEditingController();
  final _reason = TextEditingController();
  DateTime _from = DateUtils.dateOnly(DateTime.now());
  DateTime _to = DateUtils.dateOnly(DateTime.now());

  @override
  void dispose() {
    _purpose.dispose();
    _location.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final purpose = _purpose.text.trim();
    final location = _location.text.trim();
    final reason = _reason.text.trim();
    if (purpose.isEmpty) return showProblem('Add the purpose.');
    if (location.isEmpty) return showProblem('Add where you will be.');
    if (reason.isEmpty) return showProblem('Add a reason.');
    if (_to.isBefore(_from)) return showProblem('The end date is before the start date.');
    await submit(
      (key) => sl<PresenceRepository>().requestOnDuty(
        purpose: purpose,
        fromDate: _from,
        toDate: _to,
        location: location,
        reason: reason,
        idempotencyKey: key,
      ),
      success: "On duty requested. You'll be notified when it is decided.",
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Apply on duty')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            AppTextField(
              controller: _purpose,
              label: 'Purpose',
              hint: 'Client visit, training, store audit…',
              maxLength: 200,
              enabled: !busy,
              onChanged: (_) => formChanged(),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: DateField(
                    label: 'From',
                    value: _from,
                    firstDate: today.subtract(const Duration(days: 30)),
                    enabled: !busy,
                    onChanged: (d) {
                      setState(() {
                        _from = d;
                        if (_to.isBefore(d)) _to = d;
                      });
                      formChanged();
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DateField(
                    label: 'To',
                    value: _to,
                    firstDate: _from,
                    enabled: !busy,
                    onChanged: (d) {
                      setState(() => _to = d);
                      formChanged();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _location,
              label: 'Location',
              maxLength: 200,
              enabled: !busy,
              onChanged: (_) => formChanged(),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _reason,
              label: 'Reason',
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
            AppPrimaryButton(label: 'Request on duty', icon: Icons.send_rounded, loading: busy, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
