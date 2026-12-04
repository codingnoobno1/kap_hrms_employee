import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/common_models.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/hr_widgets.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../interviews/presentation/interviews_cubits.dart';
import '../../../interviews/presentation/interviews_page.dart';
import '../../domain/notification_models.dart';
import '../cubit/notifications_cubit.dart';

/// Notifications (references 08 and 09): General · Interview Schedule.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => NotificationsCubit(sl())..load()),
          BlocProvider(create: (_) => InterviewsCubit(sl())..load()),
        ],
        child: BlocListener<NotificationsCubit, LoadState<NotificationFeed>>(
          listenWhen: (a, b) => b.data != null && a.data?.unreadCount != b.data?.unreadCount,
          listener: (context, state) => context.read<UnreadCountCubit>().set(state.data!.unreadCount),
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Notifications'),
              actions: [
                if (_tab == 0)
                  Builder(
                    builder: (context) => TextButton(
                      onPressed: () async {
                        final error = await context.read<NotificationsCubit>().markAllRead();
                        if (error != null && context.mounted) AppSnackbar.exception(context, error);
                      },
                      child: const Text('Mark all read'),
                    ),
                  ),
              ],
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, 0),
                  child: SegmentedTabs(
                    tabs: const [(Icons.mark_chat_unread_outlined, 'General'), (Icons.forum_outlined, 'Interview Schedule')],
                    selected: _tab,
                    onSelect: (i) => setState(() => _tab = i),
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: _tab,
                    children: [
                      const _GeneralTab(),
                      BlocBuilder<InterviewsCubit, LoadState<List<InterviewItem>>>(
                        builder: (context, state) => InterviewList(state: state, onRefresh: context.read<InterviewsCubit>().refresh),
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

class _GeneralTab extends StatelessWidget {
  const _GeneralTab();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NotificationsCubit>();
    return BlocBuilder<NotificationsCubit, LoadState<NotificationFeed>>(
      builder: (context, state) => LoadStateView<NotificationFeed>(
        state: state,
        onRefresh: cubit.refresh,
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, AppSpacing.xxl),
        isEmpty: (feed) => feed.items.isEmpty,
        empty: const EmptyStateView(
          icon: Icons.notifications_none_rounded,
          title: "You're all caught up",
          message: 'Updates on jobs, applicants and interviews appear here.',
        ),
        builder: (context, feed) => [
          for (final item in feed.items) ...[
            NotificationCard(item: item),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (feed.hasMore)
            Center(
              child: feed.loadingMore
                  ? const Padding(padding: EdgeInsets.all(AppSpacing.lg), child: CircularProgressIndicator())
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
    );
  }
}

/// Reference 08's card: bold title, time and date top-right, two-line preview. Unread ones
/// carry a blue edge.
class NotificationCard extends StatelessWidget {
  const NotificationCard({super.key, required this.item});

  final NotificationItem item;

  static final _time = DateFormat('HH:mm');
  static final _date = DateFormat('d MMM, yyyy');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final at = item.occurredAt;
    final cubit = context.read<NotificationsCubit>();

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        decoration: BoxDecoration(color: HrStatusColors.danger, borderRadius: BorderRadius.circular(AppRadius.sm)),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) async {
        final error = await cubit.delete(item);
        if (error != null && context.mounted) AppSnackbar.exception(context, error);
      },
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: BorderSide(color: item.isRead ? palette.border : palette.accent.withValues(alpha: 0.5)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: () {
            cubit.markRead(item);
            showAppSheet<void>(
              context,
              title: item.title,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text([if (item.category.isNotEmpty) item.category, Fmt.date(at), Fmt.time(at)].join(' · '), style: theme.textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.md),
                    Text(item.preview.isEmpty ? 'No further details.' : item.preview),
                  ],
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title on the left, time and date on the right; on a narrow screen or with
                // large text the time and date drop under the title.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    Text(
                      item.title,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800),
                    ),
                    if (at != null)
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(Icons.schedule_rounded, size: 14, color: palette.textSecondary),
                          const SizedBox(width: 3),
                          Text(_time.format(at), style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary)),
                          const SizedBox(width: AppSpacing.md),
                          Text(_date.format(at), style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary)),
                        ],
                      ),
                  ],
                ),
                if (item.preview.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(item.preview, maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(height: 1.5)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
