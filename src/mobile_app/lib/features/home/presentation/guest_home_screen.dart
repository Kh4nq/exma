import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/session/session_state.dart';

/// Offline Guest home screen matching Figma `UI-57` & `UI-58`.
/// Does not render the 4-tab account `MainShell` and preserves `guest_*` SQLite.
class GuestHomeScreen extends ConsumerWidget {
  const GuestHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('guest-home-back'),
          tooltip: 'Quay lại',
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            await ref.read(sessionProvider.notifier).logout();
            if (context.mounted) {
              context.go('/login');
            }
          },
        ),
        title: const Text('Trang chủ của bạn'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFECF2C4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.offline_bolt_outlined, color: Color(0xFF232A16)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Chế độ Khách (Offline) — dữ liệu lưu cục bộ trên thiết bị.',
                      style: TextStyle(color: Color(0xFF232A16)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                key: const Key('guest-home-stats'),
                leading: const CircleAvatar(child: Icon(Icons.bar_chart)),
                title: const Text('CHI TIÊU THÁNG'),
                subtitle: const Text('Xem thống kê phần chi tiêu cá nhân offline'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/stats'),
              ),
            ),
            Card(
              child: ListTile(
                key: const Key('guest-home-groups'),
                leading: CircleAvatar(
                  backgroundColor: scheme.surfaceContainerHighest,
                  child: const Icon(Icons.lock_outline),
                ),
                title: const Text('Nhóm · Đăng nhập để dùng nhóm'),
                subtitle: const Text('Tạo nhóm, khai phần và tất toán công nợ'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/guest-require-login'),
              ),
            ),
            Card(
              child: ListTile(
                key: const Key('guest-home-bills'),
                leading: const CircleAvatar(child: Icon(Icons.receipt_long)),
                title: const Text('Nhập hoặc quét hóa đơn'),
                subtitle: const Text('Mở kho hóa đơn Khách & bản nháp offline'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/bills'),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('guest-home-new-bill'),
              onPressed: () => context.push('/bills/new'),
              icon: const Icon(Icons.add),
              label: const Text('Chia hóa đơn trực tiếp'),
            ),
          ],
        ),
      ),
    );
  }
}
