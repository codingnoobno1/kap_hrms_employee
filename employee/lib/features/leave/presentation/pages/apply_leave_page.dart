import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/leave_models.dart';
import '../cubit/leave_cubits.dart';

class ApplyLeavePage extends StatelessWidget {
  const ApplyLeavePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => ApplyLeaveCubit(sl())..loadTypes(),
        child: const _ApplyLeaveView(),
      );
}

class _ApplyLeaveView extends StatefulWidget {
  const _ApplyLeaveView();

  @override
  State<_ApplyLeaveView> createState() => _ApplyLeaveViewState();
}

class _ApplyLeaveViewState extends State<_ApplyLeaveView> {
  final _reason = TextEditingController();
  String? _typeCode;
  DateTimeRange? _range;
  bool _firstHalf = false;
  bool _lastHalf = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  LeaveQuery? get _query => _typeCode == null || _range == null
      ? null
      : LeaveQuery(
          typeCode: _typeCode!,
          from: _range!.start,
          to: _range!.end,
          firstDayHalf: _firstHalf,
          lastDayHalf: _lastHalf && _range!.end != _range!.start,
        );

  void _changed(VoidCallback change) {
    setState(change);
    context.read<ApplyLeaveCubit>().formChanged();
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _range,
      helpText: 'Leave dates',
    );
    if (picked != null) _changed(() => _range = picked);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ApplyLeaveCubit, ApplyLeaveState>(
      listener: (context, state) {
        if (state.status == ApplyLeaveStatus.submitted) {
          AppSnackbar.success(context, 'Leave request submitted.');
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final cubit = context.read<ApplyLeaveCubit>();
        final theme = Theme.of(context);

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
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
            children: [
              DropdownButtonFormField<String>(
                initialValue: _typeCode,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Leave type'),
                items: [
                  for (final t in state.types)
                    DropdownMenuItem(
                      value: t.typeCode,
                      child: Text('${t.emoji} ${t.typeName} · ${Fmt.number(t.available)} left', overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: state.isBusy ? null : (v) => _changed(() => _typeCode = v),
              ),
              const SizedBox(height: AppSpacing.lg),
              InkWell(
                onTap: state.isBusy ? null : _pickDates,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Dates', prefixIcon: Icon(Icons.date_range_rounded)),
                  child: Text(_range == null ? 'Choose dates' : Fmt.dateRange(_range!.start, _range!.end)),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('First day is a half day'),
                value: _firstHalf,
                onChanged: state.isBusy ? null : (v) => _changed(() => _firstHalf = v),
              ),
              if (_range != null && _range!.end != _range!.start)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Last day is a half day'),
                  value: _lastHalf,
                  onChanged: state.isBusy ? null : (v) => _changed(() => _lastHalf = v),
                ),
              const SizedBox(height: AppSpacing.sm),
              if (calc == null)
                AppSecondaryButton(
                  label: state.status == ApplyLeaveStatus.calculating ? 'Checking…' : 'Check days',
                  icon: Icons.calculate_outlined,
                  onPressed: _query == null || state.isBusy ? null : () => cubit.calculate(_query!),
                )
              else
                _CalculationCard(calculation: calc),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _reason,
                label: 'Reason',
                hint: 'Tell your approver why',
                maxLines: 3,
                maxLength: 2000,
                enabled: !state.isBusy,
                textInputAction: TextInputAction.newline,
                keyboardType: TextInputType.multiline,
              ),
              if (state.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(state.errorMessage!, style: TextStyle(color: theme.colorScheme.error)),
                for (final e in state.errors)
                  Text('• $e', style: TextStyle(color: theme.colorScheme.error)),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppPrimaryButton(
                label: 'Submit request',
                icon: Icons.send_rounded,
                loading: state.status == ApplyLeaveStatus.submitting,
                onPressed: calc == null ? null : () => cubit.submit(_reason.text),
              ),
              if (calc == null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    'Check the days first: the server works out how many are charged.',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Apply leave')),
          body: SafeArea(top: false, child: body),
        );
      },
    );
  }
}

class _CalculationCard extends StatelessWidget {
  const _CalculationCard({required this.calculation});

  final LeaveCalculation calculation;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AppCard(
      color: palette.success.withValues(alpha: 0.06),
      borderColor: palette.success.withValues(alpha: 0.3),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoRow(label: 'Days requested', value: Fmt.number(calculation.requestedDays)),
          InfoRow(label: 'Days charged', value: Fmt.number(calculation.chargeableDays), emphasis: true),
          InfoRow(label: 'Balance now', value: Fmt.number(calculation.balanceBefore)),
          InfoRow(label: 'Balance after', value: Fmt.number(calculation.balanceAfter)),
          if (calculation.excludedDates.isNotEmpty)
            InfoRow(label: 'Not charged', value: calculation.excludedDates.map(Fmt.shortDate).join(', ')),
          for (final warning in calculation.warnings)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.xs),
              child: Text('⚠ $warning', style: TextStyle(color: palette.warning)),
            ),
        ],
      ),
    );
  }
}
