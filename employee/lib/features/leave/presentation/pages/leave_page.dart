import 'package:flutter/material.dart';
import '../../../search/presentation/search_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../../core/widgets/kpi_tile.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../domain/leave_models.dart';
import '../cubit/leave_cubits.dart';

class LeavePage extends StatelessWidget {
  const LeavePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => LeaveCubit(sl())..load(),
        child: const _LeaveView(),
      );
}

class _LeaveView extends StatelessWidget {
  const _LeaveView();

  Future<void> _apply(BuildContext context) async {
    final cubit = context.read<LeaveCubit>();
    final submitted = await context.push<bool>(Routes.applyLeave);
    if (submitted == true) cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LeaveCubit>();
    return Scaffold(
      appBar: const BrandAppBar(title: 'Leave', actions: [SearchButton(), NotificationBell()]),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'apply-leave',
        onPressed: () => _apply(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Apply leave'),
      ),
      body: BlocBuilder<LeaveCubit, LoadState<LeaveOverview>>(
        builder: (context, state) => LoadStateView<LeaveOverview>(
          state: state,
          onRefresh: cubit.refresh,
          isEmpty: (data) => data.isEmpty,
          empty: const EmptyStateView(
            icon: Icons.beach_access_outlined,
            title: 'No leave policies yet',
            message: 'You have no leave policies assigned yet. HR sets these up.',
          ),
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, 96),
          builder: (context, data) => [
            Text('Balances', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            if (data.balances.isEmpty)
              const AppCard(child: Text('No leave balances for this year.'))
            else
              KpiGrid(children: [
                for (final (i, balance) in data.balances.indexed) _BalanceCard(balance: balance, index: i),
              ]),
            const SectionHeader('My requests'),
            if (data.requests.isEmpty)
              const AppCard(child: Text("You haven't applied for leave yet."))
            else ...[
              for (final request in data.requests) ...[
                _RequestTile(request: request),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (data.hasMore)
                Center(
                  child: TextButton(
                    onPressed: () async {
                      final error = await cubit.loadMore();
                      if (error != null && context.mounted) AppSnackbar.exception(context, error);
                    },
                    child: const Text('Load more'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Leave History as a sheet over the Menu, as in the designs: every request, newest first.
class LeaveHistorySheet extends StatelessWidget {
  const LeaveHistorySheet({super.key});

  static Future<void> open(BuildContext context) =>
      showAppSheet<void>(context, title: 'Leave History', child: const LeaveHistorySheet());

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => LeaveCubit(sl())..load(),
        child: BlocBuilder<LeaveCubit, LoadState<LeaveOverview>>(
          builder: (context, state) {
            final cubit = context.read<LeaveCubit>();
            return LoadStateView<LeaveOverview>(
              state: state,
              onRefresh: cubit.refresh,
              isEmpty: (data) => data.requests.isEmpty,
              empty: const EmptyStateView(
                icon: Icons.history_rounded,
                title: 'No leave yet',
                message: "You haven't applied for leave yet.",
              ),
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xl),
              builder: (context, data) => [
                for (final request in data.requests) ...[
                  _RequestTile(request: request),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (data.hasMore)
                  Center(
                    child: TextButton(
                      onPressed: () async {
                        final error = await cubit.loadMore();
                        if (error != null && context.mounted) AppSnackbar.exception(context, error);
                      },
                      child: const Text('Load more'),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.index});

  final LeaveBalance balance;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final color = palette.tone(balance.tone) == palette.textSecondary ? palette.kpiAt(index) : palette.tone(balance.tone);
    final total = balance.entitled > 0 ? balance.entitled : balance.accrued;
    final progress = total <= 0 ? 0.0 : (balance.available / total).clamp(0.0, 1.0);

    return AppCard(
      color: color.withValues(alpha: 0.08),
      borderColor: color.withValues(alpha: 0.25),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(balance.emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(balance.typeName, style: theme.textTheme.labelLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: Fmt.number(balance.available), style: theme.textTheme.headlineSmall?.copyWith(color: color)),
              TextSpan(text: ' / ${Fmt.number(total)}', style: theme.textTheme.bodySmall),
            ]),
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(value: progress, minHeight: 5, color: color, backgroundColor: color.withValues(alpha: 0.15)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Used ${Fmt.number(balance.used)} · Pending ${Fmt.number(balance.pending)}',
            style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  const _RequestTile({required this.request});

  final LeaveRequestItem request;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => _showDetail(context),
      child: Row(
        children: [
          Text(request.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.displayName, style: theme.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  '${Fmt.dateRange(request.from, request.to)} (${Fmt.number(request.days)} day${request.days == 1 ? '' : 's'})',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          StatusChip(label: request.status.name, tone: request.status.tone),
        ],
      ),
    );
  }

  void _showDetail(BuildContext context) {
    final cubit = context.read<LeaveCubit>();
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
              Text(request.displayName, style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              InfoRow(label: 'Dates', value: Fmt.dateRange(request.from, request.to)),
              InfoRow(label: 'Days', value: Fmt.number(request.days)),
              InfoRow(label: 'Status', value: request.status.name),
              InfoRow(label: 'Applied', value: Fmt.date(request.submittedAt)),
              if (request.canWithdraw) ...[
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: context.palette.danger),
                    icon: const Icon(Icons.undo_rounded),
                    label: const Text('Withdraw request'),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: sheetContext,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Withdraw this request?'),
                          content: const Text('Your approver will no longer see it.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Keep')),
                            TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Withdraw')),
                          ],
                        ),
                      );
                      if (confirmed != true || !sheetContext.mounted) return;
                      Navigator.of(sheetContext).pop();
                      final error = await cubit.withdraw(request);
                      if (!context.mounted) return;
                      if (error == null) {
                        AppSnackbar.success(context, 'Request withdrawn.');
                      } else {
                        AppSnackbar.exception(context, error);
                      }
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
