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

  bool get isEmpty =>
      eventType.trim().isEmpty &&
      resourceType.trim().isEmpty &&
      resourceId.trim().isEmpty;

  static String _str(Object? value) => value?.toString().trim() ?? '';

  factory PushPayload.fromMap(Map<Object?, Object?> data) {
    final rawNotifId = _str(data['notification_id']);
    return PushPayload(
      notificationId: rawNotifId.isEmpty ? null : rawNotifId,
      eventType: _str(data['type'] ?? data['event_type']),
      resourceType: _str(data['ref_type'] ?? data['resource_type']),
      resourceId: _str(data['ref_id'] ?? data['resource_id']),
      title: _str(data['title']),
      body: _str(data['body']),
    );
  }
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
  final normalizedEvent = eventType?.trim().toUpperCase() ?? '';
  final normalizedResource = resourceType.trim().toUpperCase();
  final trimmedId = resourceId.trim();

  if (normalizedEvent == 'GROUP_MEMBER_REMOVED') {
    return const NotificationTargetRoute(path: '/groups');
  }
  if (normalizedResource == 'INVITATION') {
    return const NotificationTargetRoute(path: '/groups');
  }
  if (normalizedResource == 'DEBTS') {
    if (trimmedId.isNotEmpty) {
      return NotificationTargetRoute(
        path: '/debts/pair/$trimmedId',
        verificationEndpoint: '/debts/counterparties/$trimmedId',
      );
    }
    if (normalizedEvent == 'DEBT_REMINDER') {
      return const NotificationTargetRoute(path: '/debts');
    }
    return null;
  }
  if (trimmedId.isEmpty) return null;
  switch (normalizedResource) {
    case 'BILL':
      return NotificationTargetRoute(
        path: '/bills/$trimmedId',
        verificationEndpoint: '/bills/$trimmedId',
      );
    case 'CLAIM_REQUEST':
      return NotificationTargetRoute(
        path: '/claims/$trimmedId',
        verificationEndpoint: '/claim-requests/$trimmedId',
      );
    case 'GROUP':
      return NotificationTargetRoute(
        path: '/groups/$trimmedId',
        verificationEndpoint: '/groups/$trimmedId',
      );
    case 'SETTLEMENT_BATCH':
      return NotificationTargetRoute(
        path: '/settlements/$trimmedId',
        verificationEndpoint: '/settlements/$trimmedId',
      );
    case 'DEBTS':
      final peer = Uri.encodeComponent(resourceId);
      return NotificationTargetRoute(
        path: '/debts/pair/$peer',
        verificationEndpoint: '/debts/counterparties/$peer',
      );
    case 'TRANSFER':
      return NotificationTargetRoute(
        path: '/transfers/$trimmedId',
        verificationEndpoint: '/transfers/$trimmedId',
      );
    default:
      return null;
  }
}
