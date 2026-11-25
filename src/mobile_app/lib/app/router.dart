import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/session/session_state.dart';
import '../features/bills/application/bill_providers.dart';
import '../features/bills/presentation/bill_detail_screen.dart';
import '../features/bills/presentation/bill_editor_screen.dart';
import '../features/bills/presentation/bill_vault_screen.dart';
import '../features/ocr/presentation/ocr_scan_screen.dart';

const _authRoutes = {'/login', '/register', '/verify-otp'};
const _guestAllowedRoutes = {
  '/guest-home',
  '/guest-require-login',
  '/home',
  '/bills',
  '/bills/new',
  '/bills/trash',
  '/search',
  '/search/history',
  '/stats',
};

/// Pure route guard matching HD02 §1 & §6:
/// - `guestOffline` is redirected to `/guest-require-login` for account-only routes.
/// - `unauthenticated` is redirected to `/login` for protected routes.
String? guardRoute(SessionState session, String location) {
  if (_authRoutes.contains(location)) {
    if (session.isAuthenticated) return '/bills';
    return null;
  }

  final isGuestBillRoute =
      location.startsWith('/bills/') &&
      !location.endsWith('/claims') &&
      !location.endsWith('/cancel');
  final isGuestAllowed =
      _guestAllowedRoutes.contains(location) || isGuestBillRoute;

  if (session.isGuest) {
    return isGuestAllowed ? null : '/guest-require-login';
  }

  if (session.mode == AppMode.unauthenticated) {
    return location == '/guest-home' ? null : '/login';
  }

  return null;
}

final billRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(billSessionProvider);
  final router = createBillRouter(session: session);
  ref.onDispose(router.dispose);
  return router;
});

Widget _placeholderScreen(String title, String subtitle) => Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(subtitle),
      ),
    );

GoRouter createBillRouter({
  String initialLocation = '/bills',
  SessionState? session,
}) =>
    GoRouter(
      initialLocation: initialLocation,
      redirect: session == null
          ? null
          : (_, state) => guardRoute(session, state.matchedLocation),
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, __) =>
              _placeholderScreen('Đăng nhập', 'Màn hình đăng nhập (DP3).'),
        ),
        GoRoute(
          path: '/register',
          builder: (_, __) =>
              _placeholderScreen('Đăng ký', 'Màn hình đăng ký (DP3).'),
        ),
        GoRoute(
          path: '/verify-otp',
          builder: (_, __) => _placeholderScreen(
            'Xác minh OTP',
            'Màn hình nhập mã email 6 số (DP3).',
          ),
        ),
        GoRoute(
          path: '/guest-home',
          builder: (_, __) => const BillVaultScreen(),
        ),
        GoRoute(
          path: '/guest-require-login',
          builder: (_, __) => _placeholderScreen(
            'Yêu cầu đăng nhập',
            'Tính năng này chỉ khả dụng khi đăng nhập tài khoản.',
          ),
        ),
        GoRoute(path: '/home', redirect: (_, s) => '/bills'),
        GoRoute(path: '/bills', builder: (_, s) => const BillVaultScreen()),
        GoRoute(path: '/bills/new', builder: (_, s) => const BillEditorScreen()),
        GoRoute(
          path: '/bills/trash',
          builder: (_, s) => _placeholderScreen(
            'Thùng rác',
            'Thùng rác sẽ được tích hợp trong FE8.',
          ),
        ),
        GoRoute(path: '/bills/:id/ocr', builder: (_, s) => const OcrScanScreen()),
        GoRoute(
          path: '/bills/:id/edit',
          builder: (_, s) =>
              BillEditorScreen(draftId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/bills/:id/claims',
          builder: (_, __) => _placeholderScreen(
            'Khai phần',
            'Luồng khai phần nhóm sẽ được tích hợp trong FE3.',
          ),
        ),
        GoRoute(
          path: '/bills/:id/cancel',
          builder: (_, __) => _placeholderScreen(
            'Hủy hóa đơn',
            'Luồng hủy hóa đơn có điều kiện sẽ được tích hợp trong FE8.',
          ),
        ),
        GoRoute(
          path: '/bills/:id',
          builder: (_, s) => BillDetailScreen(billId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/groups',
          builder: (_, __) => _placeholderScreen('Nhóm', 'Danh sách nhóm (FE3).'),
        ),
        GoRoute(
          path: '/groups/new',
          builder: (_, __) => _placeholderScreen('Tạo nhóm', 'Tạo nhóm mới (FE3).'),
        ),
        GoRoute(
          path: '/groups/:id',
          builder: (_, __) =>
              _placeholderScreen('Chi tiết nhóm', 'Chi tiết nhóm (FE3).'),
        ),
        GoRoute(
          path: '/claims/:requestId',
          builder: (_, __) =>
              _placeholderScreen('Đề nghị khai phần', 'Gửi đề nghị (FE3).'),
        ),
        GoRoute(
          path: '/debts',
          builder: (_, __) =>
              _placeholderScreen('Công nợ', 'Tổng hợp công nợ (FE4).'),
        ),
        GoRoute(
          path: '/settlements/new',
          builder: (_, __) =>
              _placeholderScreen('Tạo tất toán', 'Phát hành tất toán (FE4).'),
        ),
        GoRoute(
          path: '/settlements/:id',
          builder: (_, __) =>
              _placeholderScreen('Chi tiết tất toán', 'Theo dõi tất toán (FE4).'),
        ),
        GoRoute(
          path: '/payment-profile',
          builder: (_, __) =>
              _placeholderScreen('Thông tin nhận tiền', 'Cấu hình QR/STK (FE5).'),
        ),
        GoRoute(
          path: '/transfers/:id',
          builder: (_, __) =>
              _placeholderScreen('Khoản chuyển', 'Báo chuyển & xác nhận (FE5).'),
        ),
        GoRoute(
          path: '/transfers/:id/qr',
          builder: (_, __) =>
              _placeholderScreen('Mã QR', 'Hiển thị QR nhận tiền (FE5).'),
        ),
        GoRoute(
          path: '/search',
          builder: (_, __) =>
              _placeholderScreen('Tra cứu', 'Tra cứu mặt hàng (FE7).'),
        ),
        GoRoute(
          path: '/search/history',
          builder: (_, __) =>
              _placeholderScreen('Lịch sử giá', 'Đối chiếu lịch sử giá (FE7).'),
        ),
        GoRoute(
          path: '/stats',
          builder: (_, __) =>
              _placeholderScreen('Thống kê', 'Thống kê chi tiêu (FE7).'),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, __) =>
              _placeholderScreen('Hồ sơ', 'Thông tin tài khoản (DP3).'),
        ),
        GoRoute(
          path: '/notifications',
          builder: (_, __) =>
              _placeholderScreen('Thông báo', 'Danh sách thông báo (DP5).'),
        ),
      ],
    );
