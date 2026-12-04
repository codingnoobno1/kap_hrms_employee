import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/notification_models.dart';
import '../cubit/notifications_cubit.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => NotificationsCubit(sl())..load(),
        child: const _NotificationsView(),
      );
}

class _NotificationsView extends StatelessWidget {
  const _NotificationsView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<NotificationsCubit, LoadState<NotificationFeed>>(
      listenWhen: (a, b) => a.data?.unreadCount != b.data?.unreadCount && b.data != null,
      listener: (context, state) => context.read<UnreadCountCubit>().set(state.data!.unreadCount),
      child: BlocBuilder<NotificationsCubit, LoadState<NotificationFeed>>(
        builder: (context, state) {
          final cubit = context.read<NotificationsCubit>();
          final hasUnread = (state.data?.unreadCount ?? 0) > 0;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Notifications'),
              actions: [
                if (hasUnread)
                  TextButton(
                    onPressed: () async {
                      final error = await cubit.markAllRead();
                      if (error != null && context.mounted) AppSnackbar.exception(context, error);
                    },
                    child: const Text('Mark all read'),
                  ),
              ],
            ),
            body: SafeArea(
              top: false,
              child: LoadStateView<NotificationFeed>(
                state: state,
                onRefresh: cubit.refresh,
                isEmpty: (feed) => feed.items.isEmpty,
                empty: const EmptyStateView(
                  icon: Icons.notifications_none_rounded,
                  title: "You're all caught up",
                  message: 'Updates on your leave, attendance and passes will appear here.',
                ),
                builder: (context, feed) => [
                  for (final item in feed.items) ...[
                    _NotificationTile(item: item),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (feed.hasMore)
                    Center(
                      child: feed.loadingMore
                          ? const Padding(
                              padding: EdgeInsets.all(AppSpacing.lg),
                              child: CircularProgressIndicator(),
                            )
                          : TextButton(
                              onPressed: () async {
                                final error = await cubit.loadMore();
                                if (error != null && context.mounted) AppSnackbar.exception(context, error);
                              },
                              child: const Text('Load more'),
                            ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final NotificationItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final cubit = context.read<NotificationsCubit>();
    final color = _categoryColor(palette, item.category);

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        decoration: BoxDecoration(color: palette.danger, borderRadius: BorderRadius.circular(AppRadius.lg)),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) async {
        final error = await cubit.delete(item);
        if (!context.mounted) return;
        if (error != null) {
          AppSnackbar.exception(context, error);
        } else {
          AppSnackbar.info(context, 'Notification removed.');
        }
      },
      child: AppCard(
        color: item.isRead ? null : palette.accent.withValues(alpha: 0.05),
        padding: const EdgeInsets.all(AppSpacing.md),
        onTap: () {
          cubit.markRead(item);
          _showDetail(context, item);
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(icon: _categoryIcon(item.category), color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: item.isRead ? FontWeight.w500 : FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!item.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: AppSpacing.sm),
                          decoration: BoxDecoration(color: palette.accent, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  if (item.preview.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(item.preview, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Text(Fmt.relative(item.occurredAt), style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, NotificationItem item) {
    final route = _appRouteFor(item.actionRoute);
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
              Text(item.title, style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                [if (item.category.isNotEmpty) item.category, Fmt.date(item.occurredAt), Fmt.time(item.occurredAt)].join(' · '),
                style: Theme.of(sheetContext).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(item.preview.isEmpty ? 'No further details.' : item.preview),
              if (route != null) ...[
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      context.go(route);
                    },
                    child: const Text('Open'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Maps a server action route to a screen this app has, or `null`.
  static String? _appRouteFor(String? actionRoute) {
    final r = (actionRoute ?? '').toLowerCase();
    if (r.contains('leave')) return Routes.leave;
    if (r.contains('attendance') || r.contains('correction')) return Routes.attendance;
    if (r.contains('interview')) return Routes.interviews;
    return null;
  }

  static IconData _categoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('leave')) return Icons.beach_access_outlined;
    if (c.contains('attend') || c.contains('correction')) return Icons.fingerprint_rounded;
    if (c.contains('interview') || c.contains('recruit')) return Icons.event_note_rounded;
    if (c.contains('pass') || c.contains('gate')) return Icons.badge_outlined;
    if (c.contains('pay') || c.contains('salary')) return Icons.payments_outlined;
    return Icons.notifications_outlined;
  }

  static Color _categoryColor(AppPalette palette, String category) {
    final c = category.toLowerCase();
    if (c.contains('leave')) return palette.kpiAt(1);
    if (c.contains('attend')) return palette.kpiAt(2);
    if (c.contains('interview') || c.contains('recruit')) return palette.accent;
    if (c.contains('pass')) return palette.kpiAt(3);
    return palette.info;
  }
}

/// The bell for tab app bars: shows the unread count and opens Notifications.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.watch<UnreadCountCubit>().state;
    return BadgeIconButton(
      icon: Icons.notifications_none_rounded,
      tooltip: 'Notifications',
      count: count,
      onPressed: () => context.push(Routes.notifications),
    );
  }
}
