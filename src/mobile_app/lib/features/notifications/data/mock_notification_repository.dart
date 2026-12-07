import '../../bills/data/bill_fixtures.dart';
import '../domain/notification_models.dart';
import '../domain/notification_repository.dart';

/// In-memory [NotificationRepository] used only when `EXMA_DEMO_MOCK=true`,
/// pre-populated with canonical Figma (`UI-40`) sample items pointing to valid
/// demo fixtures so notification filtering, read states, and deep links work.
class MockNotificationRepository implements NotificationRepository {
  final List<NotificationItemDto> _items = [
    NotificationItemDto(
      id: 'notif_demo_1',
      eventType: 'CLAIM_SUBMITTED',
      resourceType: 'BILL',
      resourceId: BillFixtures.h02.id,
      title: 'Bình đã gửi danh sách món',
      body: 'Bữa tối cuối tuần · 180.000 đ',
      isRead: false,
      createdAt: DateTime.parse('2026-11-07T14:20:00Z'),
    ),
    NotificationItemDto(
      id: 'notif_demo_2',
      eventType: 'BILL_CONFIRMED',
      resourceType: 'BILL',
      resourceId: BillFixtures.h01.id,
      title: 'Bữa tối nhà mình đã chốt',
      body: 'Cần nhận từ Bình & Chi · 270.000 đ',
      isRead: false,
      createdAt: DateTime.parse('2026-11-07T12:15:00Z'),
    ),
    NotificationItemDto(
      id: 'notif_demo_3',
      eventType: 'GROUP_INVITE',
      resourceType: 'INVITATION',
      resourceId: 'inv_demo_01',
      title: 'Chi đã mời bạn vào nhóm',
      body: 'Chuyến đi Đà Lạt',
      isRead: false,
      createdAt: DateTime.parse('2026-11-07T10:00:00Z'),
    ),
    NotificationItemDto(
      id: 'notif_demo_4',
      eventType: 'GROUP_UPDATED',
      resourceType: 'GROUP',
      resourceId: BillFixtures.groupId,
      title: 'Thông tin nhóm đã cập nhật',
      body: 'Nhà chung · 3 thành viên',
      isRead: true,
      createdAt: DateTime.parse('2026-11-06T18:30:00Z'),
    ),
  ];

  @override
  Future<NotificationListPage> listNotifications({
    bool unreadOnly = false,
    int limit = 50,
    int offset = 0,
  }) async {
    final unreadCount = _items.where((item) => !item.isRead).length;
    final filtered =
        unreadOnly ? _items.where((item) => !item.isRead).toList() : _items;
    final safeOffset = offset.clamp(0, filtered.length);
    final safeEnd = (safeOffset + limit).clamp(safeOffset, filtered.length);
    return NotificationListPage(
      items: List<NotificationItemDto>.unmodifiable(
        filtered.sublist(safeOffset, safeEnd),
      ),
      unreadCount: unreadCount,
      hasMore: safeEnd < filtered.length,
    );
  }

  @override
  Future<NotificationItemDto> markRead(String notificationId) async {
    final idx = _items.indexWhere((item) => item.id == notificationId);
    if (idx == -1) {
      return NotificationItemDto(
        id: notificationId,
        eventType: 'INFO',
        resourceType: 'GROUP',
        resourceId: BillFixtures.groupId,
        title: 'Thông báo',
        body: '',
        isRead: true,
        createdAt: DateTime.now().toUtc(),
      );
    }
    final updated = _items[idx].copyWith(isRead: true);
    _items[idx] = updated;
    return updated;
  }

  @override
  Future<void> markAllRead() async {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(isRead: true);
    }
  }

  @override
  Future<void> registerFcmToken({
    required String fcmToken,
    String platform = 'ANDROID',
  }) async {}

  @override
  Future<void> unregisterFcmToken(String fcmToken) async {}
}
