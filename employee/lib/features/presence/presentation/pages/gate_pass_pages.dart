import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/presence_models.dart';
import '../../domain/presence_repository.dart';
import '../cubit/presence_cubits.dart';
import '../widgets/presence_widgets.dart';

/// E05. My gate passes: status, withdraw, and the QR the gate scans.
class MyGatePassesPage extends StatelessWidget {
  const MyGatePassesPage({super.key});

  @override
  Widget build(BuildContext context) => PresenceListScaffold<MyPassesCubit, GatePass>(
        title: 'My gate passes',
        create: () => MyPassesCubit(sl()),
        newLabel: 'Apply',
        onNew: (context) => context.push<bool>(Routes.applyGatePass),
        empty: const EmptyStateView(
          icon: Icons.confirmation_number_outlined,
          title: 'No gate passes yet',
          message: 'Apply for a pass when you need to leave early or come in late.',
        ),
        itemBuilder: (context, pass) => GatePassCard(
          pass: pass,
          onTap: () => _showPass(context, pass),
        ),
      );

  void _showPass(BuildContext context, GatePass pass) {
    final cubit = context.read<MyPassesCubit>();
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
              Text(pass.typeLabel, style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              ..._passFacts(pass),
              if (pass.canShowCredential) ...[
                const SizedBox(height: AppSpacing.xl),
                AppPrimaryButton(
                  label: 'Show pass at the gate',
                  icon: Icons.qr_code_2_rounded,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    showGatePassCredential(context, pass);
                  },
                ),
              ],
              if (pass.canWithdraw) ...[
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: context.palette.danger),
                    icon: const Icon(Icons.undo_rounded),
                    label: const Text('Withdraw pass'),
                    onPressed: () async {
                      final ok = await confirmAction(
                        sheetContext,
                        title: 'Withdraw this pass?',
                        message: 'It will no longer be valid at the gate.',
                        confirmLabel: 'Withdraw',
                        cancelLabel: 'Keep',
                      );
                      if (!ok || !sheetContext.mounted) return;
                      Navigator.of(sheetContext).pop();
                      final error = await cubit.withdraw(pass);
                      if (context.mounted) showOutcome(context, error, 'Pass withdrawn.');
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

List<Widget> _passFacts(GatePass pass) => [
      InfoRow(label: 'Status', value: pass.status.name),
      InfoRow(label: 'Dates', value: Fmt.dateRange(pass.fromDate, pass.toDate)),
      if (!pass.isMultiDay && (pass.fromTime != null || pass.toTime != null))
        InfoRow(label: 'Time', value: '${Fmt.timeOfDay(pass.fromTime)} – ${Fmt.timeOfDay(pass.toTime)}'),
      InfoRow(label: 'Purpose', value: pass.purpose),
      if (pass.destination != null && pass.destination!.isNotEmpty) InfoRow(label: 'Destination', value: pass.destination!),
      if (pass.decidedBy != null) InfoRow(label: 'Decided by', value: pass.decidedBy!),
      if (pass.decisionComment != null && pass.decisionComment!.isNotEmpty)
        InfoRow(label: 'Comment', value: pass.decisionComment!),
    ];

/// One pass in a list, used by My gate passes and the approvals queue.
class GatePassCard extends StatelessWidget {
  const GatePassCard({super.key, required this.pass, this.onTap, this.showPerson = false, this.trailing});

  final GatePass pass;
  final VoidCallback? onTap;
  final bool showPerson;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final typeColor = pass.isMultiDay ? palette.success : palette.info;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            children: [
              StatusChip(label: pass.typeLabel.toUpperCase(), color: typeColor),
              StatusChip(label: pass.status.name, tone: pass.status.tone),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (showPerson)
            Text(
              [pass.displayName, if (pass.designation != null) pass.designation!].join(' · '),
              style: theme.textTheme.titleSmall,
            ),
          Text(pass.purpose, style: showPerson ? theme.textTheme.bodyMedium : theme.textTheme.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            [
              Fmt.dateRange(pass.fromDate, pass.toDate),
              if (!pass.isMultiDay && pass.fromTime != null) '${Fmt.timeOfDay(pass.fromTime)} – ${Fmt.timeOfDay(pass.toTime)}',
            ].join(' · '),
            style: theme.textTheme.bodySmall,
          ),
          if (trailing != null) ...[const SizedBox(height: AppSpacing.md), trailing!],
        ],
      ),
    );
  }
}

/// E06. The signed token as a QR, fetched only while the sheet is open.
Future<void> showGatePassCredential(BuildContext context, GatePass pass) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheetContext) => _CredentialSheet(pass: pass),
    );

class _CredentialSheet extends StatefulWidget {
  const _CredentialSheet({required this.pass});

  final GatePass pass;

  @override
  State<_CredentialSheet> createState() => _CredentialSheetState();
}

class _CredentialSheetState extends State<_CredentialSheet> {
  late Future<GatePassCredential> _credential = sl<PresenceRepository>().getCredential(widget.pass.id);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
        child: FutureBuilder<GatePassCredential>(
          future: _credential,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox(height: 260, child: Center(child: CircularProgressIndicator()));
            }
            final error = snapshot.error;
            if (error != null || !snapshot.hasData || snapshot.data!.token.isEmpty) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StateMessage(
                    icon: Icons.qr_code_2_rounded,
                    title: 'Pass not available',
                    message: error is AppException ? error.message : 'This pass has no gate code. It may have been withdrawn.',
                    actionLabel: 'Try again',
                    onAction: () => setState(() => _credential = sl<PresenceRepository>().getCredential(widget.pass.id)),
                  ),
                ],
              );
            }
            final credential = snapshot.data!;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Show this at the gate', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.lg)),
                  child: QrImageView(data: credential.token, size: 240, backgroundColor: Colors.white),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(widget.pass.typeLabel, style: theme.textTheme.titleSmall),
                Text('Valid ${Fmt.dateRange(credential.validFrom, credential.validTo)}', style: theme.textTheme.bodySmall),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// E04. Apply for a day pass (early exit / late entry) or a multi-day pass.
class ApplyGatePassPage extends StatefulWidget {
  const ApplyGatePassPage({super.key});

  @override
  State<ApplyGatePassPage> createState() => _ApplyGatePassPageState();
}

class _ApplyGatePassPageState extends State<ApplyGatePassPage> with FormSubmitter {
  final _purpose = TextEditingController();
  final _destination = TextEditingController();
  bool _multiDay = false;
  DateTime _from = DateUtils.dateOnly(DateTime.now());
  DateTime _to = DateUtils.dateOnly(DateTime.now());
  Duration? _fromTime;
  Duration? _toTime;

  @override
  void dispose() {
    _purpose.dispose();
    _destination.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final purpose = _purpose.text.trim();
    if (purpose.isEmpty) return showProblem('Say what the pass is for.');
    if (_multiDay && _to.isBefore(_from)) return showProblem('The end date is before the start date.');
    if (!_multiDay && (_fromTime == null || _toTime == null)) return showProblem('Choose the time you go out and come back.');
    if (!_multiDay && _toTime! <= _fromTime!) return showProblem('The return time must be after the going-out time.');

    await submit(
      (key) => sl<PresenceRepository>().requestPass(
        multiDay: _multiDay,
        fromDate: _from,
        toDate: _to,
        fromTime: _fromTime,
        toTime: _toTime,
        purpose: purpose,
        destination: _destination.text.trim(),
        idempotencyKey: key,
      ),
      success: "Gate pass requested. You'll be notified when it is decided.",
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Apply gate pass')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Day pass'), icon: Icon(Icons.today_rounded)),
                ButtonSegment(value: true, label: Text('Multi-day'), icon: Icon(Icons.date_range_rounded)),
              ],
              selected: {_multiDay},
              onSelectionChanged: busy
                  ? null
                  : (s) {
                      setState(() => _multiDay = s.first);
                      formChanged();
                    },
            ),
            const SizedBox(height: AppSpacing.lg),
            DateField(
              label: _multiDay ? 'From' : 'Date',
              value: _from,
              firstDate: today,
              enabled: !busy,
              onChanged: (d) {
                setState(() {
                  _from = d;
                  if (_to.isBefore(d)) _to = d;
                });
                formChanged();
              },
            ),
            const SizedBox(height: AppSpacing.md),
            if (_multiDay)
              DateField(
                label: 'To',
                value: _to,
                firstDate: _from,
                enabled: !busy,
                onChanged: (d) {
                  setState(() => _to = d);
                  formChanged();
                },
              )
            else
              Row(
                children: [
                  Expanded(
                    child: TimeField(
                      label: 'Going out',
                      value: _fromTime,
                      enabled: !busy,
                      onChanged: (t) {
                        setState(() => _fromTime = t);
                        formChanged();
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TimeField(
                      label: 'Back by',
                      value: _toTime,
                      enabled: !busy,
                      onChanged: (t) {
                        setState(() => _toTime = t);
                        formChanged();
                      },
                    ),
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _purpose,
              label: 'Purpose',
              hint: 'Bank visit, family function…',
              maxLines: 3,
              maxLength: 500,
              enabled: !busy,
              onChanged: (_) => formChanged(),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _destination,
              label: 'Destination (optional)',
              maxLength: 200,
              enabled: !busy,
              onChanged: (_) => formChanged(),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              FormErrorBox(message: errorMessage!, errors: errorList),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppPrimaryButton(label: 'Request pass', icon: Icons.send_rounded, loading: busy, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

/// Used by the approvals screen to show a snackbar when a credential is unavailable.
void showCredentialProblem(BuildContext context, AppException error) => AppSnackbar.exception(context, error);
