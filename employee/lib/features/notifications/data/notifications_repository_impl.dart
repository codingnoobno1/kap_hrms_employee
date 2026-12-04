import '../../../core/json/json_reader.dart';
import '../../../core/network/api_client.dart';
import '../domain/notification_models.dart';
import '../domain/notifications_repository.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this._api);

  static const _base = 'api/mobile/v1/notifications';

  final ApiClient _api;

  @override
  Future<CursorPage<NotificationItem>> list({String? cursor}) => _api.getPage(
        _base,
        parseNotification,
        query: cursor == null ? null : {'cursor': cursor},
      );

  @override
  Future<void> markRead(List<String> ids) => _api.post('$_base/read', body: {'notificationIds': ids});

  @override
  Future<void> delete(String id) => _api.delete('$_base/${Uri.encodeComponent(id)}');

  static NotificationItem parseNotification(JsonReader json) => NotificationItem(
        id: json.string('id'),
        category: json.string('category'),
        title: json.string('title', 'Notification'),
        preview: json.string('preview'),
        priority: json.string('priority', 'normal'),
        isRead: json.boolean('isRead'),
        occurredAt: json.dateTime('occurredUtc'),
        actionRoute: json.stringOrNull('actionRoute'),
      );
}
