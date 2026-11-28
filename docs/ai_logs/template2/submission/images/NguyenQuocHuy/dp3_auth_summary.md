# Minh chứng 2 — DP3 Auth & OTP 6 số

- **Nhánh / Commit:** `feature/24120063-dp3-auth` (`25d9653`).
- **Nội dung chính:**
  - `SecureTokenStore` (`flutter_secure_storage` với `encryptedSharedPreferences: true`), gắn làm mặc định cho `tokenStoreProvider`.
  - `auth_models.dart`, `auth_repository.dart`, `remote_auth_repository.dart`, `auth_controller.dart` (đăng ký, đăng nhập, OTP 6 số, gửi lại, `restoreSession`, `continueAsGuest`, `logout` invalidate `billListProvider` + `billDetailProvider`).
  - 5 màn hình: `login_screen.dart`, `register_screen.dart`, `verify_otp_screen.dart` (đếm ngược theo `DateTime.now()`), `profile_screen.dart`, `guest_require_login_screen.dart`.
- **Kiểm chứng:** `flutter pub get`, `flutter analyze` (0 error/warning), `flutter test` (**99/99 tests passed**, gồm `auth_flow_test.dart`).
