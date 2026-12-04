import 'package:equatable/equatable.dart';

class NotificationItem extends Equatable {
  const NotificationItem({
    required this.id,
    required this.title,
    this.category = '',
    this.preview = '',
    this.priority = 'normal',
    this.isRead = false,
    this.occurredAt,
    this.actionRoute,
  });

  final String id;
  final String category;
  final String title;
  final String preview;
  final String priority;
  final bool isRead;
  final DateTime? occurredAt;
  final String? actionRoute;

  NotificationItem markedRead() => NotificationItem(
        id: id,
        category: category,
        title: title,
        preview: preview,
        priority: priority,
        isRead: true,
        occurredAt: occurredAt,
        actionRoute: actionRoute,
      );

  @override
  List<Object?> get props => [id, category, title, preview, priority, isRead, occurredAt, actionRoute];
}

class NotificationFeed extends Equatable {
  const NotificationFeed({this.items = const [], this.nextCursor, this.hasMore = false, this.loadingMore = false});

  final List<NotificationItem> items;
  final String? nextCursor;
  final bool hasMore;
  final bool loadingMore;

  int get unreadCount => items.where((item) => !item.isRead).length;

  NotificationFeed copyWith({
    List<NotificationItem>? items,
    String? nextCursor,
    bool? hasMore,
    bool? loadingMore,
  }) =>
      NotificationFeed(
        items: items ?? this.items,
        nextCursor: nextCursor ?? this.nextCursor,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
      );

  @override
  List<Object?> get props => [items, nextCursor, hasMore, loadingMore];
}
