import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/error_reporter.dart';
import '../../domain/notification_models.dart';
import '../../domain/notifications_repository.dart';

/// The notification list: paging, mark read, delete. Writes are optimistic.
class NotificationsCubit extends LoadCubit<NotificationFeed> {
  NotificationsCubit(this._repository);

  final NotificationsRepository _repository;

  @override
  Future<NotificationFeed> fetch() async {
    final page = await _repository.list();
    return NotificationFeed(items: page.items, nextCursor: page.nextCursor, hasMore: page.hasMore);
  }

  /// Loads the next page. Returns the error to show, if any.
  Future<AppException?> loadMore() async {
    final feed = state.data;
    if (feed == null || !feed.hasMore || feed.loadingMore) return null;

    replaceData(feed.copyWith(loadingMore: true));
    try {
      final page = await _repository.list(cursor: feed.nextCursor);
      final known = feed.items.map((item) => item.id).toSet();
      if (!isClosed) {
        replaceData(NotificationFeed(
          items: [...feed.items, ...page.items.where((item) => !known.contains(item.id))],
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        ));
      }
      return null;
    } on AppException catch (error) {
      if (!isClosed) replaceData(feed.copyWith(loadingMore: false));
      return error;
    }
  }

  Future<void> markRead(NotificationItem item) async {
    final feed = state.data;
    if (feed == null || item.isRead) return;

    replaceData(feed.copyWith(
      items: [for (final i in feed.items) i.id == item.id ? i.markedRead() : i],
    ));
    try {
      await _repository.markRead([item.id]);
    } on Object catch (error, stack) {
      // Not worth interrupting anyone: it will show as unread again on the next refresh.
      ErrorReporter.report(error, stack, context: 'markRead');
    }
  }

  Future<AppException?> markAllRead() async {
    final feed = state.data;
    if (feed == null) return null;
    final unread = feed.items.where((item) => !item.isRead).map((item) => item.id).toList();
    if (unread.isEmpty) return null;

    replaceData(feed.copyWith(items: [for (final i in feed.items) i.markedRead()]));
    try {
      await _repository.markRead(unread);
      return null;
    } on AppException catch (error) {
      if (!isClosed) replaceData(feed);
      return error;
    }
  }

  /// Removes the notification. Restores it and returns the error if the server refuses.
  Future<AppException?> delete(NotificationItem item) async {
    final feed = state.data;
    if (feed == null) return null;

    replaceData(feed.copyWith(items: feed.items.where((i) => i.id != item.id).toList()));
    try {
      await _repository.delete(item.id);
      return null;
    } on AppException catch (error) {
      if (!isClosed) replaceData(feed);
      return error;
    }
  }
}

/// The unread count on the bell. Failures leave the last known count.
class UnreadCountCubit extends Cubit<int> {
  UnreadCountCubit(this._repository) : super(0);

  final NotificationsRepository _repository;

  Future<void> refresh() async {
    try {
      final page = await _repository.list();
      if (!isClosed) emit(page.items.where((item) => !item.isRead).length);
    } on Object {
      // The bell is decoration; a failed count is not an error worth showing.
    }
  }

  void set(int count) => emit(count < 0 ? 0 : count);
}
