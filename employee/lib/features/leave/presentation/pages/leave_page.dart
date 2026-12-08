import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../../presence/domain/presence_models.dart';
import '../../../presence/presentation/pages/approvals_page.dart';
import '../../../search/presentation/search_page.dart';
import '../../domain/leave_models.dart';
import '../cubit/leave_cubits.dart';
import '../widgets/leave_balance_card.dart';
import 'apply_leave_page.dart';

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
    final submitted = await ApplyLeavePage.open(context);
    if (submitted == true) cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LeaveCubit>();
    final palette = context.palette;
    final theme = Theme.of(context);
    final session = context.select((AuthBloc bloc) => bloc.state.session);
    final rights = ApprovalRights.fromPermissions((p) => session?.hasPermission(p) ?? false);

    return Scaffold(
      appBar: const BrandAppBar(title: 'Leave', actions: [SearchButton(), NotificationBell()]),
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
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
          builder: (context, data) => [
            LeaveBalanceCard(balances: data.balances, showBreakdown: true),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(64, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm + 2)),
                ),
                onPressed: () => _apply(context),
                icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                label: const Text('Apply Leave'),
              ),
            ),
            if (rights.leave) ...[
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
                onTap: () => LeavePendingApprovalSheet.open(context),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: palette.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const Text('⏳', style: TextStyle(fontSize: 18)),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Leave Pending for Approval',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Approve pending leave requests',
                            style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: palette.textSecondary),
                  ],
                ),
              ),
            ],
            const SectionHeader('Leave History'),
            if (data.requests.isEmpty)
              const AppCard(child: Text("You haven't applied for leave yet."))
            else ...[
              for (final request in data.requests) ...[
                _RequestTile(request: request),
                const SizedBox(height: AppSpacing.sm + 2),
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

/// Leave History as a sheet over the Menu (`reference/screens/31-leave-history.png`).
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
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xs, AppSpacing.page, AppSpacing.xl),
              builder: (context, data) => [
                for (final request in data.requests) ...[
                  _RequestTile(request: request),
                  const SizedBox(height: AppSpacing.sm + 2),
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

/// Outlined leave history row matching `reference/screens/31-leave-history.png`:
/// icon on left, bold leave type, and `5 Dec 2024 - 7 Dec 2024 (3 days) • Approved` below.
class _RequestTile extends StatelessWidget {
  const _RequestTile({required this.request});

  static final _historyDate = DateFormat('d MMM yyyy');

  final LeaveRequestItem request;

  String _emoji() {
    if (request.emoji.trim().isNotEmpty && request.emoji != '🗓️') {
      return request.emoji;
    }
    final name = request.displayName.toLowerCase();
    if (name.contains('sick') || name.contains('medical')) return '🏥';
    if (name.contains('earned') || name.contains('annual') || name.contains('privilege')) return '📅';
    return '🗓️';
  }

  String _dateRangeText() {
    final from = request.from;
    final to = request.to;
    if (from == null) return '—';
    if (to == null || (from.year == to.year && from.month == to.month && from.day == to.day)) {
      return _historyDate.format(from);
    }
    return '${_historyDate.format(from)} - ${_historyDate.format(to)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final daysText = '${Fmt.number(request.days)} day${request.days == 1 ? '' : 's'}';
    final statusName = request.status.name;
    final statusCode = request.status.code.toLowerCase();
    final Color statusColor;
    if (statusCode.contains('pending') || statusCode.contains('submit')) {
      statusColor = palette.warning;
    } else if (statusCode.contains('reject') || statusCode.contains('cancel')) {
      statusColor = palette.danger;
    } else {
      statusColor = palette.textSecondary;
    }

    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showDetail(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Center(
                  child: Text(_emoji(), style: const TextStyle(fontSize: 25)),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.displayName,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text.rich(
                      TextSpan(
                        text: '${_dateRangeText()} ($daysText) • ',
                        style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
                        children: [
                          TextSpan(
                            text: statusName,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: statusColor == palette.textSecondary ? FontWeight.w400 : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    final cubit = context.read<LeaveCubit>();
    showAppSheet<void>(
      context,
      title: request.displayName,
      child: Builder(
        builder: (sheetContext) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xs, AppSpacing.page, AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              InfoRow(label: 'Dates', value: _dateRangeText()),
              InfoRow(label: 'Days', value: '${Fmt.number(request.days)} day${request.days == 1 ? '' : 's'}'),
              InfoRow(label: 'Status', value: request.status.name),
              InfoRow(label: 'Applied', value: Fmt.date(request.submittedAt)),
              if (request.canWithdraw) ...[
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: sheetContext.palette.danger),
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
