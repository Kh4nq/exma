import 'notification_models.dart';

/// Injectable push-messaging gateway wrapping FCM so tests & builds without
/// `google-services.json` run cleanly.
abstract class PushMessagingGateway {
  Future<bool> requestPermission();
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
  Stream<PushPayload> get onForegroundMessage;
  Stream<PushPayload> get onNotificationOpened;
}

class NoopPushMessagingGateway implements PushMessagingGateway {
  const NoopPushMessagingGateway();

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Stream<PushPayload> get onForegroundMessage => const Stream.empty();

  @override
  Stream<PushPayload> get onNotificationOpened => const Stream.empty();
}
