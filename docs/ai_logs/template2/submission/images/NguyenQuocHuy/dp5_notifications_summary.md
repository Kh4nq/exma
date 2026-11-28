# Minh chứng 4 — DP5 Thông báo, FCM & Sửa lỗi rà soát chéo

- **Nhánh / Commits:** `feature/24120063-dp5-notifications` (`7f71ce5`, `f69b111`, `c447315`, `169d7e2`, `c2333dc`); `fix/24120063-logout-cache-cancel-preview` (`faa1a2e`).
- **Nội dung chính:**
  - `DP5`: `notification_models.dart` (`NotificationItemDto`, `PushPayload`, `resolveNotificationTargetRoute`), `notification_repository.dart`, `push_messaging_gateway.dart`, `remote_notification_repository.dart` (URL-encode `fcm_token`), `notification_controller.dart` (re-check quyền `403`/`404` trước khi điều hướng, cập nhật `unreadOnly`), `notifications_screen.dart` nối `/notifications` trong `router.dart`.
  - Sửa lỗi rà soát chéo: `AuthController.logout()` xóa `account_read_cache` theo `prevUserId` và invalidate `billTrashListProvider`; `GuestBillRepository.getCancelPreview()` tính `ownerStatsReductionVnd` theo phần tiêu dùng của chủ hóa đơn.
- **Kiểm chứng:** `flutter analyze` (0 lỗi DP5) và `flutter test test/features/notifications/notifications_test.dart` (**4/4 tests passed**).
