import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/notification_controller.dart';
import '../domain/notification_models.dart';

/// Notifications list screen matching Figma `UI-40` with unread filter,
/// mark-all-read, and permission-checked deep linking (UC-19, FR-040, FR-041).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _openingTap = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(notificationControllerProvider.notifier).loadNotifications(),
    );
  }

  Future<void> _onTapItem(NotificationItemDto item) async {
    if (_openingTap) return;
    _openingTap = true;
    try {
      final route = await ref
          .read(notificationControllerProvider.notifier)
          .resolveAndOpen(item);
      if (!mounted) return;
      if (route != null) {
        await context.push(route);
        return;
      }
      final blocked =
          ref.read(notificationControllerProvider).navigationBlockedMessage;
      if (blocked != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(blocked)));
      }
    } finally {
      _openingTap = false;
    }
  }

  IconData _iconForItem(NotificationItemDto item) {
    final res = item.resourceType.toUpperCase();
    final evt = item.eventType.toUpperCase();
    if (res == 'CLAIM_REQUEST' || evt.contains('CLAIM')) {
      return Icons.fact_check_outlined;
    }
    if (res == 'DEBTS' || evt == 'DEBT_REMINDER') {
      return Icons.notifications_active_outlined;
    }
    if (res == 'TRANSFER' ||
        res == 'SETTLEMENT_BATCH' ||
        evt.contains('TRANSFER')) {
      return Icons.swap_horiz_rounded;
    }
    if (evt == 'GROUP_MEMBER_REMOVED') {
      return Icons.person_remove_outlined;
    }
    if (evt == 'GROUP_MEMBER_LEFT') {
      return Icons.logout_rounded;
    }
    if (res == 'INVITATION' || res == 'GROUP' || evt.contains('GROUP')) {
      return Icons.group_add_outlined;
    }
    return Icons.receipt_long_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationControllerProvider);
    final controller = ref.read(notificationControllerProvider.notifier);

    final actionNeeded = state.items.where((i) => !i.isRead).toList();
    final updates = state.items.where((i) => i.isRead).toList();

    return BillPage(
      title: 'Thông báo',
      waveVariant: ExmaWaveVariant.topRightRings,
      onRefresh: controller.loadNotifications,
      actions: [
        IconButton(
          key: const Key('notif-search'),
          tooltip: 'Tìm kiếm',
          icon: const Icon(Icons.search_rounded),
          onPressed: () => context.push('/search'),
        ),
      ],
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Hộp thông báo',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: ExmaColors.pastelInk,
                ),
              ),
            ),
            if (state.unreadCount > 0)
              Material(
                color: Colors.white,
                shape: const StadiumBorder(
                  side: BorderSide(color: ExmaColors.border),
                ),
                child: InkWell(
                  key: const Key('notif-mark-all'),
                  customBorder: const StadiumBorder(),
                  onTap: controller.markAllAsRead,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: Text(
                      'Đánh dấu đã đọc',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _FilterPill(
              pillKey: const Key('notif-filter-all'),
              label: 'Tất cả',
              selected: !state.unreadOnly,
              onTap: () => controller.loadNotifications(unreadOnly: false),
            ),
            const SizedBox(width: 8),
            _FilterPill(
              pillKey: const Key('notif-filter-unread'),
              label: 'Chưa đọc',
              selected: state.unreadOnly,
              onTap: () => controller.loadNotifications(unreadOnly: true),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (state.isLoading && state.items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.errorMessage != null && state.items.isEmpty)
          ExmaCalloutCard(
            backgroundColor: ExmaColors.dangerBg,
            borderColor: ExmaColors.dangerInk.withValues(alpha: 0.25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  state.errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: ExmaColors.dangerInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: controller.loadNotifications,
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          )
        else if (state.items.isEmpty)
          const ExmaEmptyState(
            mascotSize: 68,
            title: 'Không có thông báo nào.',
          )
        else ...[
          if (state.errorMessage != null) ...[
            ExmaCalloutCard(
              backgroundColor: ExmaColors.dangerBg,
              borderColor: ExmaColors.dangerInk.withValues(alpha: 0.25),
              child: Text(
                state.errorMessage!,
                style: const TextStyle(
                  color: ExmaColors.dangerInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (actionNeeded.isNotEmpty) ...[
            const ExmaSectionLabel('CẦN XỬ LÝ'),
            for (var i = 0; i < actionNeeded.length; i++) ...[
              _buildNotificationCard(
                actionNeeded[i],
                highlighted: i == 0,
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (updates.isNotEmpty) ...[
            const ExmaSectionLabel('CẬP NHẬT'),
            for (final item in updates) ...[
              _buildNotificationCard(item, highlighted: false),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ],
    );
  }

  Widget _buildNotificationCard(
    NotificationItemDto item, {
    required bool highlighted,
  }) {
    final unread = !item.isRead;
    final cardBg = highlighted ? ExmaColors.pastel : Colors.white;
    final cardBorder =
        highlighted ? ExmaColors.calloutBorder : ExmaColors.border;

    return Material(
      color: cardBg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cardBorder),
      ),
      child: InkWell(
        key: Key('notif-item-${item.id}'),
        onTap: () => _onTapItem(item),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (unread)
                Container(width: 4, color: ExmaColors.olive),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    unread ? 12 : 14,
                    13,
                    14,
                    13,
                  ),
                  child: Row(
                    children: [
                      ExmaBadgeIcon(
                        _iconForItem(item),
                        backgroundColor: highlighted
                            ? Colors.white.withValues(alpha: 0.85)
                            : ExmaColors.pastel,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item.title,
                              style: TextStyle(
                                fontWeight: unread
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                fontSize: 15,
                                color: ExmaColors.pastelInk,
                              ),
                            ),
                            if (item.body.trim().isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                item.body,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: ExmaColors.mutedInk,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (unread) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: ExmaColors.olive,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: ExmaColors.mutedInk,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final Key pillKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.pillKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? ExmaColors.olive : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? ExmaColors.olive : ExmaColors.border,
        ),
      ),
      child: InkWell(
        key: pillKey,
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : ExmaColors.pastelInk,
            ),
          ),
        ),
      ),
    );
  }
}
