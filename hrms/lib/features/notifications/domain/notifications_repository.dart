import '../../../core/network/api_client.dart';
import 'notification_models.dart';

abstract class NotificationsRepository {
  Future<CursorPage<NotificationItem>> list({String? cursor});
  Future<void> markRead(List<String> ids);
  Future<void> delete(String id);
}
