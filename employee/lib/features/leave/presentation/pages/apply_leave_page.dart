import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/leave_models.dart';
import '../cubit/leave_cubits.dart';
import '../widgets/leave_balance_card.dart';

/// Apply Leave screen — matches the Kapsons Figma sheet (`reference/screens/30-apply-leave.png`).
/// Opens as a modal sheet from Menu/Leave/Quick Actions via [ApplyLeavePage.open], or as a
/// full page via `/apply-leave`.
class ApplyLeavePage extends StatelessWidget {
  const ApplyLeavePage({super.key, this.asSheet = false});

  final bool asSheet;

  static Future<bool?> open(BuildContext context) => showAppSheet<bool>(
        context,
        title: 'Apply Leave',
        child: const ApplyLeavePage(asSheet: true),
      );

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => ApplyLeaveCubit(sl())..loadTypes(),
        child: _ApplyLeaveView(asSheet: asSheet),
      );
}

class _ApplyLeaveView extends StatefulWidget {
  const _ApplyLeaveView({required this.asSheet});

  final bool asSheet;

  @override
  State<_ApplyLeaveView> createState() => _ApplyLeaveViewState();
}

class _ApplyLeaveViewState extends State<_ApplyLeaveView> {
  static final _ddMmYyyy = DateFormat('dd/MM/yyyy');

  final _reason = TextEditingController();
  String? _typeCode;
  DateTime? _from;
  DateTime? _to;
  bool _firstHalf = false;
  bool _lastHalf = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  LeaveQuery? get _query {
    if (_typeCode == null || _from == null || _to == null) return null;
    if (_to!.isBefore(_from!)) return null;
    return LeaveQuery(
      typeCode: _typeCode!,
      from: _from!,
      to: _to!,
      firstDayHalf: _firstHalf,
      lastDayHalf: _lastHalf && _to != _from,
    );
  }

  void _onSelectionChanged(VoidCallback change) {
    setState(change);
    final cubit = context.read<ApplyLeaveCubit>();
    cubit.formChanged();
    final q = _query;
    if (q != null) cubit.calculate(q);
  }

  Future<void> _pickFromDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 1);
    final last = DateTime(now.year + 1, 12, 31);
    var initial = _from ?? now;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: 'From Date',
    );
    if (picked == null || !mounted) return;
    final day = DateTime(picked.year, picked.month, picked.day);
    _onSelectionChanged(() {
      _from = day;
      if (_to != null && _to!.isBefore(day)) {
        _to = day;
        _lastHalf = false;
      }
    });
  }

  Future<void> _pickToDate() async {
    final now = DateTime.now();
    final first = _from ?? DateTime(now.year - 1);
    final last = DateTime(now.year + 1, 12, 31);
    var initial = _to ?? _from ?? now;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: 'To Date',
    );
    if (picked == null || !mounted) return;
    final day = DateTime(picked.year, picked.month, picked.day);
    _onSelectionChanged(() {
      _to = day;
      if (_from != null && day == _from) _lastHalf = false;
    });
  }

  InputDecoration _fieldDecoration(BuildContext context, {String? hintText, Widget? suffixIcon}) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;
    final borderColor = dark ? palette.border : const Color(0xFFD8DCE2);
    final radius = BorderRadius.circular(AppRadius.sm + 2);
    return InputDecoration(
      hintText: hintText,
      hintStyle: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
      filled: true,
      fillColor: dark ? palette.surfaceMuted : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      suffixIcon: suffixIcon,
      counterText: '',
      border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: borderColor)),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: borderColor)),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: palette.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: palette.danger)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ApplyLeaveCubit, ApplyLeaveState>(
      listener: (context, state) {
        if (state.status == ApplyLeaveStatus.submitted) {
          AppSnackbar.success(context, 'Leave application submitted.');
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final cubit = context.read<ApplyLeaveCubit>();
        final theme = Theme.of(context);
        final palette = context.palette;
        final submitting = state.status == ApplyLeaveStatus.submitting;
        final bottomInset = widget.asSheet ? MediaQuery.viewInsetsOf(context).bottom : 0.0;

        Widget body;
        if (state.status == ApplyLeaveStatus.loadingTypes) {
          body = const Padding(padding: EdgeInsets.all(AppSpacing.page), child: SkeletonList(count: 3));
        } else if (state.typesError != null) {
          body = Center(child: ErrorStateView(error: state.typesError!, onRetry: cubit.loadTypes));
        } else if (state.types.isEmpty) {
          body = const EmptyStateView(
            icon: Icons.beach_access_outlined,
            title: 'No leave types',
            message: 'You have no leave policies assigned yet. HR sets these up.',
          );
        } else {
          final calc = state.calculation;
          body = ListView(
            shrinkWrap: widget.asSheet,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              widget.asSheet ? AppSpacing.xs : AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xl + bottomInset,
            ),
            children: [
              LeaveBalanceCard(balances: state.types),
              const SizedBox(height: AppSpacing.md + 2),
              const _RequiredLabel('Leave Type'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _typeCode,
                isExpanded: true,
                icon: Icon(Icons.arrow_drop_down_rounded, color: palette.textSecondary),
                decoration: _fieldDecoration(context, hintText: 'Select Leave Type'),
                hint: Text(
                  'Select Leave Type',
                  style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
                ),
                items: [
                  for (final t in state.types)
                    DropdownMenuItem(
                      value: t.typeCode,
                      child: Text(t.typeName, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: submitting ? null : (v) => _onSelectionChanged(() => _typeCode = v),
              ),
              const SizedBox(height: AppSpacing.md),
              const _RequiredLabel('From Date'),
              const SizedBox(height: 6),
              _DateInputBox(
                value: _from == null ? null : _ddMmYyyy.format(_from!),
                placeholder: 'dd/mm/yyyy',
                enabled: !submitting,
                onTap: _pickFromDate,
              ),
              const SizedBox(height: AppSpacing.md),
              const _RequiredLabel('To Date'),
              const SizedBox(height: 6),
              _DateInputBox(
                value: _to == null ? null : _ddMmYyyy.format(_to!),
                placeholder: 'dd/mm/yyyy',
                enabled: !submitting,
                onTap: _pickToDate,
              ),
              if (_from != null && _to != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    FilterChip(
                      label: const Text('First day half'),
                      selected: _firstHalf,
                      visualDensity: VisualDensity.compact,
                      onSelected: submitting ? null : (v) => _onSelectionChanged(() => _firstHalf = v),
                    ),
                    if (_to != _from)
                      FilterChip(
                        label: const Text('Last day half'),
                        selected: _lastHalf,
                        visualDensity: VisualDensity.compact,
                        onSelected: submitting ? null : (v) => _onSelectionChanged(() => _lastHalf = v),
                      ),
                  ],
                ),
              ],
              if (state.status == ApplyLeaveStatus.calculating) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: palette.accent),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text('Calculating leave days…', style: theme.textTheme.bodySmall),
                  ],
                ),
              ] else if (calc != null) ...[
                const SizedBox(height: AppSpacing.sm),
                _CalculationSummary(calculation: calc),
              ],
              const SizedBox(height: AppSpacing.md),
              const _RequiredLabel('Reason'),
              const SizedBox(height: 6),
              TextField(
                controller: _reason,
                enabled: !submitting,
                minLines: 3,
                maxLines: 4,
                maxLength: 2000,
                textInputAction: TextInputAction.newline,
                keyboardType: TextInputType.multiline,
                decoration: _fieldDecoration(context, hintText: 'Provide reason for leave...'),
                onChanged: (_) {
                  if (state.errorMessage != null) {
                    // Clear validation banner on typing without dropping server calculation.
                    setState(() {});
                  }
                },
              ),
              if (state.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: palette.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                    border: Border.all(color: palette.danger.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.errorMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      for (final e in state.errors)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text('• $e', style: theme.textTheme.bodySmall?.copyWith(color: palette.danger)),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(64, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm + 2)),
                  ),
                  onPressed: submitting
                      ? null
                      : () => cubit.submitApplication(
                            typeCode: _typeCode,
                            from: _from,
                            to: _to,
                            firstDayHalf: _firstHalf,
                            lastDayHalf: _lastHalf,
                            reason: _reason.text,
                          ),
                  child: submitting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_box_outlined, size: 18),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Submit Application',
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          );
        }

        if (widget.asSheet) return body;
        return Scaffold(
          appBar: AppBar(title: const Text('Apply Leave')),
          body: SafeArea(top: false, child: body),
        );
      },
    );
  }
}

class _RequiredLabel extends StatelessWidget {
  const _RequiredLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        text: text,
        style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        children: [
          TextSpan(
            text: '*',
            style: TextStyle(color: context.palette.danger, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _DateInputBox extends StatelessWidget {
  const _DateInputBox({
    required this.value,
    required this.placeholder,
    required this.enabled,
    required this.onTap,
  });

  final String? value;
  final String placeholder;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;
    final borderColor = dark ? palette.border : const Color(0xFFD8DCE2);
    final radius = BorderRadius.circular(AppRadius.sm + 2);

    return Material(
      color: dark ? palette.surfaceMuted : Colors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value ?? placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: value == null ? palette.textSecondary : palette.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.calendar_today_outlined, size: 18, color: palette.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalculationSummary extends StatelessWidget {
  const _CalculationSummary({required this.calculation});

  final LeaveCalculation calculation;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final charged = Fmt.number(calculation.chargeableDays);
    final dayWord = calculation.chargeableDays == 1 ? 'day' : 'days';
    final after = Fmt.number(calculation.balanceAfter);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.sm + 2),
        border: Border.all(color: palette.success.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chargeable: $charged $dayWord · Balance after: $after ${calculation.balanceAfter == 1 ? 'day' : 'days'}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (calculation.excludedDates.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                'Excluded (holidays/off): ${calculation.excludedDates.map(Fmt.shortDate).join(', ')}',
                style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary),
              ),
            ),
          for (final warning in calculation.warnings)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text('⚠ $warning', style: theme.textTheme.labelSmall?.copyWith(color: palette.warning)),
            ),
        ],
      ),
    );
  }
}
