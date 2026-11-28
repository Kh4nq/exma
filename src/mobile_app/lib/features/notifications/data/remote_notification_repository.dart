import '../../../core/network/api_client.dart';
import '../domain/notification_models.dart';
import '../domain/notification_repository.dart';

/// REST implementation of [NotificationRepository] backed by DP2's [ApiClient] (HD06 §3.5).
class RemoteNotificationRepository implements NotificationRepository {
  final ApiClient _client;

  const RemoteNotificationRepository(this._client);

  @override
  Future<NotificationListPage> listNotifications({
    bool unreadOnly = false,
    int limit = 50,
    int offset = 0,
  }) async {
    final res = await _client.get(
      '/notifications',
      queryParameters: {
        'unread_only': unreadOnly,
        'limit': limit,
        'offset': offset,
      },
    );
    final rawList = (res.data['items'] ?? res.data['notifications'] ?? const []) as List;
    final items = rawList
        .map((e) => NotificationItemDto.fromJson(e as Map<String, dynamic>))
        .toList();
    final unreadCount = (res.data['unread_count'] as num?)?.toInt() ??
        items.where((n) => !n.isRead).length;
    final hasMore = (res.data['has_more'] as bool?) ?? false;
    return NotificationListPage(
      items: items,
      unreadCount: unreadCount,
      hasMore: hasMore,
    );
  }

  @override
  Future<NotificationItemDto> markRead(String notificationId) async {
    final res = await _client.post('/notifications/$notificationId/read');
    return NotificationItemDto.fromJson(res.data);
  }

  @override
  Future<void> markAllRead() async {
    await _client.post('/notifications/read-all');
  }

  @override
  Future<void> registerFcmToken({
    required String fcmToken,
    String platform = 'ANDROID',
  }) async {
    await _client.post(
      '/devices/fcm-token',
      body: {'fcm_token': fcmToken, 'platform': platform},
    );
  }

  @override
  Future<void> unregisterFcmToken(String fcmToken) async {
    final encoded = Uri.encodeQueryComponent(fcmToken);
    await _client.delete('/devices/fcm-token?fcm_token=$encoded');
  }
}
