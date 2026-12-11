import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/session/session_state.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_models.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../search_stats/application/search_stats_providers.dart';

/// Offline Guest home screen matching Figma `UI-57` & `UI-58`.
/// Does not render the 4-tab account `MainShell` and preserves `guest_*` SQLite.
class GuestHomeScreen extends ConsumerWidget {
  const GuestHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(billSessionProvider);
    final vaultBills =
        ref.watch(unfilteredBillListProvider).valueOrNull?.data ??
            const <BillSummaryDto>[];
    final confirmedBills =
        vaultBills.where((b) => b.status == BillStatus.confirmed).toList();
    final selectedMonth = ref.watch(selectedStatsMonthProvider);
    final monthlyStats = session.mode == AppMode.unauthenticated
        ? null
        : ref.watch(monthlyStatsProvider(selectedMonth)).valueOrNull?.data;
    final totalSpentVnd = monthlyStats?.totalSpentVnd ?? 0;
    final formattedMonth = selectedMonth.length >= 7
        ? '${selectedMonth.substring(5, 7)}/${selectedMonth.substring(0, 4)}'
        : selectedMonth;

    return Scaffold(
      backgroundColor: ExmaColors.cream,
      body: Stack(
        children: [
          const ExmaWaveBackground(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Tooltip(
                            message: 'Quay lại',
                            child: InkWell(
                              key: const Key('guest-home-back'),
                              borderRadius: BorderRadius.circular(999),
                              onTap: () async {
                                ref.invalidate(billFilterProvider);
                                await ref
                                    .read(sessionProvider.notifier)
                                    .logout();
                                if (context.mounted) {
                                  context.go('/login');
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  right: 6,
                                  top: 2,
                                  bottom: 2,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: ExmaColors.pastel,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: ExmaColors.calloutBorder,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.arrow_back_rounded,
                                        size: 19,
                                        color: ExmaColors.olive,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Quay lại',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: ExmaColors.olive,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Trang chủ của bạn',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: ExmaColors.pastelInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Chế độ Khách (Offline) · Dữ liệu lưu trên thiết bị',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: ExmaColors.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                        children: [
                          // Hero pastel monthly spend card matching UI-57
                          Material(
                            color: ExmaColors.pastel,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                              side: const BorderSide(
                                color: ExmaColors.calloutBorder,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              key: const Key('guest-home-stats'),
                              onTap: () => context.push('/stats'),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'CHI TIÊU THÁNG',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.6,
                                              color: ExmaColors.olive,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            formatVnd(totalSpentVnd),
                                            style: const TextStyle(
                                              fontSize: 26,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.4,
                                              color: ExmaColors.pastelInk,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            confirmedBills.isEmpty
                                                ? 'Tháng $formattedMonth · Chưa có hóa đơn đã xác nhận · Chạm xem thống kê'
                                                : 'Tháng $formattedMonth · ${confirmedBills.length} hóa đơn đã xác nhận · Chạm xem thống kê',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: ExmaColors.oliveSoft,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const ExmaGhostMascot(
                                      key: Key('guest-home-mascot'),
                                      size: 54,
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: ExmaColors.olive,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _GuestActionCard(
                            cardKey: const Key('guest-home-groups'),
                            icon: Icons.lock_outline_rounded,
                            badgeBg: ExmaColors.mutedBg,
                            badgeIconColor: ExmaColors.mutedInk,
                            title: 'Nhóm · Đăng nhập để dùng nhóm',
                            subtitle: 'Tạo nhóm, khai phần và tất toán công nợ',
                            onTap: () => context.push('/guest-require-login'),
                          ),
                          const SizedBox(height: 10),
                          _GuestActionCard(
                            cardKey: const Key('guest-home-bills'),
                            icon: Icons.receipt_long_outlined,
                            title: 'Nhập hoặc quét hóa đơn',
                            subtitle: 'Mở kho hóa đơn Khách & bản nháp offline',
                            onTap: () => context.push('/bills'),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: FilledButton.icon(
                        key: const Key('guest-home-new-bill'),
                        onPressed: () => context.push('/bills/new'),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Chia hóa đơn trực tiếp'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestActionCard extends StatelessWidget {
  final Key cardKey;
  final IconData icon;
  final Color? badgeBg;
  final Color? badgeIconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _GuestActionCard({
    required this.cardKey,
    required this.icon,
    this.badgeBg,
    this.badgeIconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: ExmaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: cardKey,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              ExmaBadgeIcon(
                icon,
                backgroundColor: badgeBg,
                iconColor: badgeIconColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: ExmaColors.pastelInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: ExmaColors.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: ExmaColors.mutedInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
