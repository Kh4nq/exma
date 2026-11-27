import 'notification_models.dart';

/// Repository contract for notifications & FCM device registration (HD06 §3.5).
abstract class NotificationRepository {
  Future<NotificationListPage> listNotifications({
    bool unreadOnly = false,
    int limit = 50,
    int offset = 0,
  });

  /// Marks a single notification read (`is_read = true`); never mutates business state.
  Future<NotificationItemDto> markRead(String notificationId);

  Future<void> markAllRead();

  Future<void> registerFcmToken({
    required String fcmToken,
    String platform = 'ANDROID',
  });

  Future<void> unregisterFcmToken(String fcmToken);
}
