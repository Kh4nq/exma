import '../../bills/data/bill_fixtures.dart';
import '../domain/notification_models.dart';
import '../domain/notification_repository.dart';

/// Per-user in-memory [NotificationRepository] used when `EXMA_DEMO_MOCK=true`.
///
/// Stores separate notification timelines for each demo user (`An`, `Bình`,
/// `Chi`, `Mai`) and accepts cross-user event pushes from `MockGroupRepository`
/// and `MockSettlementRepository` so multi-role workflows work end to end.
class MockNotificationRepository implements NotificationRepository {
  static const String _maiId = '01930000-0000-7000-8000-000000000004';

  String currentUserId;
  int _seq = 100;
  final Map<String, List<NotificationItemDto>> _byUser = {};

  MockNotificationRepository({this.currentUserId = BillFixtures.an}) {
    _byUser[BillFixtures.an] = [
      NotificationItemDto(
        id: 'notif_an_1',
        eventType: 'CLAIM_SUBMITTED',
        resourceType: 'BILL',
        resourceId: BillFixtures.h02.id,
        title: 'Bình đã gửi danh sách món',
        body: 'Bữa tối cuối tuần · 180.000 đ',
        isRead: false,
        createdAt: DateTime.parse('2026-11-07T14:20:00Z'),
      ),
      NotificationItemDto(
        id: 'notif_an_2',
        eventType: 'BILL_CONFIRMED',
        resourceType: 'BILL',
        resourceId: BillFixtures.h01.id,
        title: 'Bữa tối nhà mình đã chốt',
        body: 'Cần nhận từ Bình & Chi · 270.000 đ',
        isRead: false,
        createdAt: DateTime.parse('2026-11-07T12:15:00Z'),
      ),
      NotificationItemDto(
        id: 'notif_an_3',
        eventType: 'GROUP_UPDATED',
        resourceType: 'GROUP',
        resourceId: BillFixtures.groupId,
        title: 'Thông tin nhóm đã cập nhật',
        body: 'Nhà chung · 3 thành viên',
        isRead: true,
        createdAt: DateTime.parse('2026-11-06T18:30:00Z'),
      ),
    ];

    _byUser[BillFixtures.binh] = [
      NotificationItemDto(
        id: 'notif_binh_1',
        eventType: 'CLAIM_OPEN',
        resourceType: 'BILL',
        resourceId: BillFixtures.h02.id,
        title: 'An đã mở chốt món cho bạn',
        body: 'Bữa tối cuối tuần · Nhấn để chọn món của bạn',
        isRead: false,
        createdAt: DateTime.parse('2026-11-07T13:45:00Z'),
      ),
      NotificationItemDto(
        id: 'notif_binh_2',
        eventType: 'BILL_CONFIRMED',
        resourceType: 'BILL',
        resourceId: BillFixtures.h01.id,
        title: 'Bữa tối nhà mình đã chốt',
        body: 'Phần của bạn cần thanh toán cho An · 135.000 đ',
        isRead: false,
        createdAt: DateTime.parse('2026-11-07T12:15:00Z'),
      ),
    ];

    _byUser[BillFixtures.chi] = [
      NotificationItemDto(
        id: 'notif_chi_1',
        eventType: 'BILL_CONFIRMED',
        resourceType: 'BILL',
        resourceId: BillFixtures.h01.id,
        title: 'Bữa tối nhà mình đã chốt',
        body: 'Phần của bạn cần thanh toán cho An · 135.000 đ',
        isRead: false,
        createdAt: DateTime.parse('2026-11-07T12:15:00Z'),
      ),
      NotificationItemDto(
        id: 'notif_chi_2',
        eventType: 'GROUP_UPDATED',
        resourceType: 'GROUP',
        resourceId: BillFixtures.groupId,
        title: 'Bạn đang quản lý nhóm Nhà chung',
        body: 'Nhà chung · 3 thành viên',
        isRead: true,
        createdAt: DateTime.parse('2026-11-06T18:30:00Z'),
      ),
    ];

    _byUser[_maiId] = [];
  }

  List<NotificationItemDto> get _currentItems =>
      _byUser.putIfAbsent(currentUserId, () => []);

  void pushNotification({
    required String userId,
    required String eventType,
    required String resourceType,
    required String resourceId,
    required String title,
    required String body,
  }) {
    final list = _byUser.putIfAbsent(userId, () => []);
    list.insert(
      0,
      NotificationItemDto(
        id: 'notif_${++_seq}',
        eventType: eventType,
        resourceType: resourceType,
        resourceId: resourceId,
        title: title,
        body: body,
        isRead: false,
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<NotificationListPage> listNotifications({
    bool unreadOnly = false,
    int limit = 50,
    int offset = 0,
  }) async {
    final items = _currentItems;
    final unreadCount = items.where((item) => !item.isRead).length;
    final filtered =
        unreadOnly ? items.where((item) => !item.isRead).toList() : items;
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
    final items = _currentItems;
    final idx = items.indexWhere((item) => item.id == notificationId);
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
    final updated = items[idx].copyWith(isRead: true);
    items[idx] = updated;
    return updated;
  }

  @override
  Future<void> markAllRead() async {
    final items = _currentItems;
    for (var i = 0; i < items.length; i++) {
      items[i] = items[i].copyWith(isRead: true);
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
