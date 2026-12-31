/// Notification item matching BE7 `NotificationOut` (HD06 §3.5).
class NotificationItemDto {
  final String id;
  final String eventType;
  final String resourceType;
  final String resourceId;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  const NotificationItemDto({
    required this.id,
    required this.eventType,
    required this.resourceType,
    required this.resourceId,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  NotificationItemDto copyWith({bool? isRead}) => NotificationItemDto(
        id: id,
        eventType: eventType,
        resourceType: resourceType,
        resourceId: resourceId,
        title: title,
        body: body,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );

  factory NotificationItemDto.fromJson(Map<String, dynamic> json) =>
      NotificationItemDto(
        id: json['id'] as String,
        eventType: json['event_type'] as String,
        resourceType: json['resource_type'] as String,
        resourceId: json['resource_id'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        isRead: json['is_read'] as bool,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class NotificationListPage {
  final List<NotificationItemDto> items;
  final int unreadCount;
  final bool hasMore;

  const NotificationListPage({
    required this.items,
    required this.unreadCount,
    this.hasMore = false,
  });
}

/// Sanitized FCM push payload (HD06 §3.5: never carries bank numbers, JWT, or images).
class PushPayload {
  final String? notificationId;
  final String eventType;
  final String resourceType;
  final String resourceId;
  final String title;
  final String body;

  const PushPayload({
    this.notificationId,
    required this.eventType,
    required this.resourceType,
    required this.resourceId,
    required this.title,
    required this.body,
  });

  factory PushPayload.fromMap(Map<String, dynamic> data) => PushPayload(
        notificationId: data['notification_id'] as String?,
        eventType: (data['type'] ?? data['event_type'] ?? '') as String,
        resourceType: (data['ref_type'] ?? data['resource_type'] ?? '') as String,
        resourceId: (data['ref_id'] ?? data['resource_id'] ?? '') as String,
        title: (data['title'] ?? '') as String,
        body: (data['body'] ?? '') as String,
      );
}

class NotificationTargetRoute {
  final String path;
  final String? verificationEndpoint;

  const NotificationTargetRoute({
    required this.path,
    this.verificationEndpoint,
  });
}

/// Maps notification `resource_type` + `resource_id` to an in-app route and
/// an optional pre-navigation permission/state check endpoint (FR-041).
NotificationTargetRoute? resolveNotificationTargetRoute(
  String resourceType,
  String resourceId, {
  String? eventType,
}) {
  if (eventType != null &&
      eventType.trim().toUpperCase() == 'GROUP_MEMBER_REMOVED') {
    return const NotificationTargetRoute(path: '/groups');
  }
  if (resourceId.trim().isEmpty) return null;
  switch (resourceType.toUpperCase()) {
    case 'BILL':
      return NotificationTargetRoute(
        path: '/bills/$resourceId',
        verificationEndpoint: '/bills/$resourceId',
      );
    case 'CLAIM_REQUEST':
      return NotificationTargetRoute(
        path: '/claims/$resourceId',
        verificationEndpoint: '/claim-requests/$resourceId',
      );
    case 'GROUP':
      return NotificationTargetRoute(
        path: '/groups/$resourceId',
        verificationEndpoint: '/groups/$resourceId',
      );
    case 'INVITATION':
      return const NotificationTargetRoute(path: '/groups');
    case 'SETTLEMENT_BATCH':
      return NotificationTargetRoute(
        path: '/settlements/$resourceId',
        verificationEndpoint: '/settlements/$resourceId',
      );
    case 'DEBTS':
      final peer = Uri.encodeComponent(resourceId);
      return NotificationTargetRoute(
        path: '/debts/pair/$peer',
        verificationEndpoint: '/debts/counterparties/$peer',
      );
    case 'TRANSFER':
      return NotificationTargetRoute(
        path: '/transfers/$resourceId',
        verificationEndpoint: '/transfers/$resourceId',
      );
    default:
      return null;
  }
}
