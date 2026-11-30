import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shown when a Guest Offline user tries to access an account-only route.
class GuestRequireLoginScreen extends StatelessWidget {
  const GuestRequireLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yêu cầu đăng nhập')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 16),
            Text(
              'Tính năng này cần tài khoản',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Nhóm, khai phần, công nợ và tất toán chỉ khả dụng khi bạn đăng nhập tài khoản ExMa. Dữ liệu Khách cục bộ của bạn vẫn được giữ nguyên.',
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('guest-go-login'),
              onPressed: () => context.go('/login'),
              child: const Text('Đăng nhập / Đăng ký'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              key: const Key('guest-continue-trial'),
              onPressed: () => context.go('/guest-home'),
              child: const Text('Tiếp tục dùng thử'),
            ),
          ],
        ),
      ),
    );
  }
}
