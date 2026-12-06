import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../application/notification_controller.dart';
import '../domain/notification_models.dart';

/// Notifications list screen with unread filter, mark-all-read, and
/// permission-checked deep linking (UC-19, FR-040, FR-041).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(notificationControllerProvider.notifier).loadNotifications(),
    );
  }

  Future<void> _onTapItem(NotificationItemDto item) async {
    final route = await ref
        .read(notificationControllerProvider.notifier)
        .resolveAndOpen(item);
    if (!mounted) return;
    if (route != null) {
      context.push(route);
      return;
    }
    final blocked =
        ref.read(notificationControllerProvider).navigationBlockedMessage;
    if (blocked != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(blocked)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationControllerProvider);
    final controller = ref.read(notificationControllerProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        actions: [
          IconButton(
            key: const Key('notif-search'),
            tooltip: 'Tìm kiếm',
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'),
          ),
          if (state.unreadCount > 0)
            TextButton(
              key: const Key('notif-mark-all'),
              onPressed: controller.markAllAsRead,
              child: const Text('Đọc tất cả'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  key: const Key('notif-filter-all'),
                  label: const Text('Tất cả'),
                  selected: !state.unreadOnly,
                  onSelected: (_) =>
                      controller.loadNotifications(unreadOnly: false),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  key: const Key('notif-filter-unread'),
                  label: const Text('Chưa đọc'),
                  selected: state.unreadOnly,
                  onSelected: (_) =>
                      controller.loadNotifications(unreadOnly: true),
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildBody(state, controller, scheme),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    NotificationsState state,
    NotificationController controller,
    ColorScheme scheme,
  ) {
    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.errorMessage != null && state.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(state.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: controller.loadNotifications,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }
    if (state.items.isEmpty) {
      return const Center(child: Text('Không có thông báo nào.'));
    }

    final actionNeeded = state.items.where((i) => !i.isRead).toList();
    final updates = state.items.where((i) => i.isRead).toList();

    return RefreshIndicator(
      onRefresh: controller.loadNotifications,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          if (actionNeeded.isNotEmpty) ...[
            _sectionHeader(context, 'CẦN XỬ LÝ'),
            for (final item in actionNeeded) _buildCard(item, scheme),
          ],
          if (updates.isNotEmpty) ...[
            _sectionHeader(context, 'CẬP NHẬT'),
            for (final item in updates) _buildCard(item, scheme),
          ],
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String label) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF4A582C),
              ),
        ),
      );

  Widget _buildCard(NotificationItemDto item, ColorScheme scheme) => Card(
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: item.isRead
              ? null
              : const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: Color(0xFF4A582C), width: 4),
                  ),
                ),
          child: ListTile(
            key: Key('notif-item-${item.id}'),
            leading: Icon(
              item.isRead
                  ? Icons.notifications_none
                  : Icons.notifications_active,
              color: item.isRead ? scheme.onSurfaceVariant : scheme.primary,
            ),
            title: Text(
              item.title,
              style: TextStyle(
                fontWeight: item.isRead ? FontWeight.normal : FontWeight.w700,
              ),
            ),
            subtitle: Text(item.body),
            trailing: item.isRead
                ? null
                : Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
            onTap: () => _onTapItem(item),
          ),
        ),
      );
}
