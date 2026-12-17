import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/network/network_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../data/mock_notification_repository.dart';
import '../data/remote_notification_repository.dart';
import '../domain/notification_models.dart';
import '../domain/notification_repository.dart';
import '../domain/push_messaging_gateway.dart';

class NotificationsState {
  final List<NotificationItemDto> items;
  final bool isLoading;
  final bool unreadOnly;
  final String? errorMessage;
  final String? navigationBlockedMessage;

  const NotificationsState({
    this.items = const [],
    this.isLoading = false,
    this.unreadOnly = false,
    this.errorMessage,
    this.navigationBlockedMessage,
  });

  int get unreadCount => items.where((n) => !n.isRead).length;

  NotificationsState copyWith({
    List<NotificationItemDto>? items,
    bool? isLoading,
    bool? unreadOnly,
    String? errorMessage,
    bool clearError = false,
    String? navigationBlockedMessage,
    bool clearBlocked = false,
  }) =>
      NotificationsState(
        items: items ?? this.items,
        isLoading: isLoading ?? this.isLoading,
        unreadOnly: unreadOnly ?? this.unreadOnly,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        navigationBlockedMessage: clearBlocked
            ? null
            : (navigationBlockedMessage ?? this.navigationBlockedMessage),
      );
}

final pushMessagingGatewayProvider = Provider<PushMessagingGateway>(
  (ref) => const NoopPushMessagingGateway(),
);

final _mockNotificationSingletonProvider =
    Provider<MockNotificationRepository>((ref) {
  final repo = MockNotificationRepository();
  final initialUserId = ref.read(billSessionProvider).userId;
  if (initialUserId != null && initialUserId.isNotEmpty) {
    repo.currentUserId = initialUserId;
  }
  ref.listen<SessionState>(billSessionProvider, (_, next) {
    if (next.userId != null && next.userId!.isNotEmpty) {
      repo.currentUserId = next.userId!;
    }
  });
  return repo;
});

final Provider<MockNotificationRepository> mockNotificationSingletonProvider =
    _mockNotificationSingletonProvider;

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return ref.watch(_mockNotificationSingletonProvider);
  }
  return RemoteNotificationRepository(ref.watch(apiClientProvider));
});

final notificationControllerProvider =
    StateNotifierProvider<NotificationController, NotificationsState>(
  (ref) {
    ref.watch(
      billSessionProvider.select((s) => (s.mode, s.scopeNamespace)),
    );
    return NotificationController(ref);
  },
);

final unreadNotificationCountProvider = Provider<int>(
  (ref) => ref.watch(notificationControllerProvider).unreadCount,
);

/// Manages notification list, mark-as-read, FCM token sync, and
/// permission/status-checked deep linking (FR-040, FR-041, DP5).
class NotificationController extends StateNotifier<NotificationsState> {
  final Ref _ref;
  bool _silentRefreshInFlight = false;

  NotificationController(this._ref) : super(const NotificationsState());

  NotificationRepository get _repo => _ref.read(notificationRepositoryProvider);
  ApiClient get _client => _ref.read(apiClientProvider);
  PushMessagingGateway get _push => _ref.read(pushMessagingGatewayProvider);

  void reset() {
    if (mounted) {
      state = const NotificationsState();
    }
  }

  /// Refreshes notifications silently in the background without toggling
  /// loading indicators or overwriting existing items on network failure.
  Future<void> refreshUnreadSilently() async {
    if (!mounted || state.isLoading || _silentRefreshInFlight) return;
    final session = _ref.read(billSessionProvider);
    if (!session.isAuthenticated) return;
    final scope = session.scopeNamespace;
    _silentRefreshInFlight = true;
    try {
      final page = await _repo.listNotifications(unreadOnly: state.unreadOnly);
      if (mounted &&
          _ref.read(billSessionProvider).scopeNamespace == scope) {
        final items = state.unreadOnly
            ? page.items.where((i) => !i.isRead).toList()
            : page.items;
        state = state.copyWith(items: items, clearError: true);
      }
    } catch (_) {
      // Keep existing state intact on transient/offline failures.
    } finally {
      _silentRefreshInFlight = false;
    }
  }

  Future<void> loadNotifications({bool? unreadOnly}) async {
    final filterUnread = unreadOnly ?? state.unreadOnly;
    state = state.copyWith(
      isLoading: true,
      unreadOnly: filterUnread,
      clearError: true,
      clearBlocked: true,
    );
    try {
      final page = await _repo.listNotifications(unreadOnly: filterUnread);
      if (!mounted) return;
      final items = filterUnread
          ? page.items.where((i) => !i.isRead).toList()
          : page.items;
      state = state.copyWith(isLoading: false, items: items);
    } on ApiError catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Không thể tải danh sách thông báo.',
      );
    }
  }

  /// Marks a single notification read (`is_read = true`); never alters business state.
  Future<void> markAsRead(String notificationId) async {
    try {
      await _repo.markRead(notificationId);
      if (!mounted) return;
      state = state.copyWith(
        items: state.unreadOnly
            ? state.items.where((item) => item.id != notificationId).toList()
            : [
                for (final item in state.items)
                  if (item.id == notificationId)
                    item.copyWith(isRead: true)
                  else
                    item,
              ],
      );
    } catch (_) {
      // Non-fatal: keep UI responsive even on timeout/network failure.
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _repo.markAllRead();
      if (!mounted) return;
      state = state.copyWith(
        items: state.unreadOnly
            ? const []
            : [for (final item in state.items) item.copyWith(isRead: true)],
      );
    } on ApiError catch (e) {
      if (!mounted) return;
      state = state.copyWith(errorMessage: e.message);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        errorMessage: 'Không thể đánh dấu đã đọc lúc này. Vui lòng thử lại.',
      );
    }
  }

  /// Marks read, verifies authenticated session & target resource access,
  /// and returns the safe in-app route (or null if blocked/stale).
  Future<String?> resolveAndOpen(NotificationItemDto item) async {
    state = state.copyWith(clearBlocked: true);
    if (!item.isRead) {
      await markAsRead(item.id);
      if (!mounted) return null;
    }

    final session = _ref.read(billSessionProvider);
    if (!session.isAuthenticated) {
      state = state.copyWith(
        navigationBlockedMessage:
            'Vui lòng đăng nhập tài khoản để mở chi tiết thông báo.',
      );
      return null;
    }

    final target = resolveNotificationTargetRoute(
      item.resourceType,
      item.resourceId,
      eventType: item.eventType,
    );
    if (target == null) {
      state = state.copyWith(
        navigationBlockedMessage: 'Không xác định được đích điều hướng.',
      );
      return null;
    }

    if (target.verificationEndpoint != null && !_ref.read(demoModeProvider)) {
      try {
        await _client.get(target.verificationEndpoint!);
        if (!mounted) return null;
      } on ApiError catch (e) {
        if (!mounted) return null;
        final msg = (e.statusCode == 403 || e.statusCode == 404)
            ? 'Bạn không còn quyền xem hoặc dữ liệu không còn tồn tại.'
            : e.message;
        state = state.copyWith(navigationBlockedMessage: msg);
        return null;
      } on NetworkUncertainException {
        if (!mounted) return null;
        state = state.copyWith(
          navigationBlockedMessage:
              'Không thể kiểm tra quyền truy cập lúc này. Vui lòng thử lại.',
        );
        return null;
      }
    }

    return target.path;
  }

  Future<void> bootstrapAuthenticatedSession() async {
    final session = _ref.read(billSessionProvider);
    final isDemo = _ref.read(demoModeProvider);
    if (!session.isAuthenticated) return;
    final scope = session.scopeNamespace;

    if (state.items.isEmpty && !state.isLoading) {
      try {
        final page = await _repo.listNotifications(unreadOnly: false);
        if (mounted &&
            _ref.read(billSessionProvider).scopeNamespace == scope &&
            state.items.isEmpty) {
          state = state.copyWith(items: page.items, clearError: true);
        }
      } catch (_) {
        // Best-effort background prefetch for unread badge; keep UI silent.
      }
    }

    if (!mounted ||
        isDemo ||
        _ref.read(billSessionProvider).scopeNamespace != scope) {
      return;
    }
    try {
      await syncFcmToken();
    } catch (_) {
      // Best-effort FCM registration; NoopPushMessagingGateway is a safe no-op.
    }
  }

  Future<void> syncFcmToken() async {
    final granted = await _push.requestPermission();
    if (!mounted || !granted) return;
    final token = await _push.getToken();
    if (!mounted || token == null || token.isEmpty) return;
    await _repo.registerFcmToken(fcmToken: token);
  }

  Future<void> clearFcmToken() async {
    final token = await _push.getToken();
    if (token == null || token.isEmpty) return;
    try {
      await _repo.unregisterFcmToken(token);
    } on ApiError {
      // Best-effort on logout.
    }
  }
}
