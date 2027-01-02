import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/session/session_state.dart';
import '../../bills/application/bill_providers.dart';
import '../../groups/application/group_providers.dart';
import '../../home/application/home_providers.dart';
import '../../settlement/application/settlement_providers.dart';
import '../data/firebase_push_messaging_gateway.dart';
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

/// Native Android FCM composition matching `aiPlatformOverrides`: binds the
/// `MethodChannel`-backed [FirebasePushMessagingGateway] in real Android app
/// startup while tests, Web, and demo mode stay on [NoopPushMessagingGateway].
List<Override> pushPlatformOverrides({
  TargetPlatform? platform,
  bool? web,
}) {
  final isAndroid = !(web ?? kIsWeb) &&
      (platform ?? defaultTargetPlatform) == TargetPlatform.android;
  if (!isAndroid) {
    return [
      pushMessagingGatewayProvider
          .overrideWithValue(const NoopPushMessagingGateway()),
    ];
  }
  return [
    pushMessagingGatewayProvider.overrideWith((ref) {
      final gateway = FirebasePushMessagingGateway();
      ref.onDispose(gateway.dispose);
      return gateway;
    }),
  ];
}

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
  int _loadOpId = 0;
  int _fcmSyncSeq = 0;
  int _lastGrantedFcmSyncSeq = 0;
  int _clearingFcmCount = 0;
  int? _blockedFcmEpoch;
  String? _latestDesiredFcmToken;
  final Map<String, Future<void>> _inFlightFcmRegistrations =
      <String, Future<void>>{};
  final Set<Future<void>> _allInFlightFcmFutures = <Future<void>>{};
  final Set<String> _knownSessionTokens = <String>{};
  String? _registeredFcmToken;
  String? _registeredUserId;

  NotificationController(this._ref) : super(const NotificationsState());

  NotificationRepository get _repo => _ref.read(notificationRepositoryProvider);
  ApiClient get _client => _ref.read(apiClientProvider);
  PushMessagingGateway get _push => _ref.read(pushMessagingGatewayProvider);

  bool _isSameAuthenticatedSession(String userId, int epochAtStart) {
    if (!mounted) return false;
    try {
      final session = _ref.read(billSessionProvider);
      final currentEpoch = _ref.read(tokenStoreProvider).sessionEpoch;
      return session.isAuthenticated &&
          session.userId == userId &&
          currentEpoch == epochAtStart;
    } catch (_) {
      // Riverpod marks this provider outdated synchronously when
      // billSessionProvider switches before dispose() runs.
      return false;
    }
  }

  bool _canSyncFcmForSession(String userId, int epochAtStart) {
    if (_clearingFcmCount > 0) return false;
    if (_blockedFcmEpoch == epochAtStart) return false;
    return _isSameAuthenticatedSession(userId, epochAtStart);
  }

  void reset() {
    _lastGrantedFcmSyncSeq = ++_fcmSyncSeq;
    _blockedFcmEpoch = null;
    _latestDesiredFcmToken = null;
    _knownSessionTokens.clear();
    _registeredFcmToken = null;
    _registeredUserId = null;
    if (mounted) {
      state = const NotificationsState();
    }
  }

  /// Refreshes notifications silently in the background without toggling
  /// loading indicators or overwriting existing items on network failure.
  Future<void> refreshUnreadSilently() async {
    if (!mounted || state.isLoading || _silentRefreshInFlight) return;
    final session = _ref.read(billSessionProvider);
    final userId = session.userId;
    if (!session.isAuthenticated || userId == null || userId.isEmpty) return;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;
    final filterUnread = state.unreadOnly;
    _silentRefreshInFlight = true;
    try {
      final page = await _repo.listNotifications(unreadOnly: filterUnread);
      if (_isSameAuthenticatedSession(userId, epochAtStart) &&
          state.unreadOnly == filterUnread) {
        final items = filterUnread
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

  /// Invalidates authoritative Riverpod views matching [payload] (or all main
  /// account views on general resume) without treating push as settled truth.
  void refreshRelatedData({
    PushPayload? payload,
    bool includeNotifications = true,
  }) {
    try {
      if (!mounted || !_ref.read(billSessionProvider).isAuthenticated) return;
    } catch (_) {
      return;
    }
    if (includeNotifications) {
      refreshUnreadSilently();
    }

    if (payload == null) {
      _ref.invalidate(myPersonalDebtsProvider);
      _ref.invalidate(debtsSummaryProvider);
      _ref.invalidate(debtCounterpartiesProvider);
      _ref.invalidate(pairDebtProvider);
      _ref.invalidate(groupsListProvider);
      _ref.invalidate(incomingInvitationsProvider);
      _ref.invalidate(billListProvider);
      _ref.invalidate(unfilteredBillListProvider);
      _ref.invalidate(settlementAllBillsProvider);
      _ref.invalidate(transferDetailProvider);
      _ref.invalidate(settlementBatchProvider);
      _ref.invalidate(billDetailProvider);
      _ref.invalidate(groupDetailProvider);
      _ref.invalidate(groupBillsProvider);
      _ref.invalidate(billClaimsContextProvider);
      _ref.invalidate(memberClaimRequestContextProvider);
      return;
    }

    final res = payload.resourceType.trim().toUpperCase();
    final evt = payload.eventType.trim().toUpperCase();
    final id = payload.resourceId.trim();

    if (res == 'TRANSFER' ||
        res == 'SETTLEMENT_BATCH' ||
        res == 'DEBTS' ||
        evt == 'DEBT_REMINDER') {
      _ref.invalidate(myPersonalDebtsProvider);
      _ref.invalidate(debtsSummaryProvider);
      _ref.invalidate(debtCounterpartiesProvider);
      _ref.invalidate(pairDebtProvider);
      _ref.invalidate(settlementAllBillsProvider);
      _ref.invalidate(billListProvider);
      _ref.invalidate(unfilteredBillListProvider);
      if (res == 'TRANSFER' && id.isNotEmpty) {
        _ref.invalidate(transferDetailProvider(id));
      } else if (res == 'SETTLEMENT_BATCH' && id.isNotEmpty) {
        _ref.invalidate(settlementBatchProvider(id));
      }
      return;
    }

    if (res == 'INVITATION' || res == 'GROUP') {
      _ref.invalidate(groupsListProvider);
      _ref.invalidate(incomingInvitationsProvider);
      _ref.invalidate(billListProvider);
      _ref.invalidate(unfilteredBillListProvider);
      if (res == 'GROUP' && id.isNotEmpty) {
        _ref.invalidate(groupDetailProvider(id));
        _ref.invalidate(groupBillsProvider(id));
      }
      return;
    }

    if (res == 'CLAIM_REQUEST' || res == 'BILL') {
      _ref.invalidate(billListProvider);
      _ref.invalidate(unfilteredBillListProvider);
      _ref.invalidate(groupsListProvider);
      _ref.invalidate(pairDebtProvider);
      _ref.invalidate(billClaimsContextProvider);
      _ref.invalidate(memberClaimRequestContextProvider);
      if (res == 'BILL' && id.isNotEmpty) {
        _ref.invalidate(billDetailProvider(id));
      } else {
        _ref.invalidate(billDetailProvider);
      }
      return;
    }

    _ref.invalidate(billListProvider);
    _ref.invalidate(unfilteredBillListProvider);
    _ref.invalidate(myPersonalDebtsProvider);
    _ref.invalidate(debtCounterpartiesProvider);
    _ref.invalidate(pairDebtProvider);
    _ref.invalidate(groupsListProvider);
  }

  /// Verifies that a foreground push payload belongs to [expectedUserId] in
  /// [expectedEpoch] before rendering any title/body in an in-app banner.
  /// Returns `null` (fail-closed) when ownership cannot be confirmed.
  Future<({String title, String body})?> verifyForegroundPushOwnership(
    PushPayload payload, {
    required String expectedUserId,
    required int expectedEpoch,
  }) async {
    if (!_canSyncFcmForSession(expectedUserId, expectedEpoch)) {
      return null;
    }

    final explicitRecipient = payload.recipientUserId?.trim();
    if (explicitRecipient != null &&
        explicitRecipient.isNotEmpty &&
        explicitRecipient != expectedUserId) {
      return null;
    }

    final fallbackTitle = payload.title.trim();
    final fallbackBody = payload.body.trim();
    final notifId = payload.notificationId?.trim();
    if (notifId != null && notifId.isNotEmpty) {
      try {
        final page = await _repo.listNotifications(unreadOnly: false);
        if (!_isSameAuthenticatedSession(expectedUserId, expectedEpoch)) {
          return null;
        }
        if (!state.isLoading) {
          final items = state.unreadOnly
              ? page.items.where((i) => !i.isRead).toList()
              : page.items;
          state = state.copyWith(items: items, clearError: true);
        }
        NotificationItemDto? matched;
        for (final item in page.items) {
          if (item.id == notifId) {
            matched = item;
            break;
          }
        }
        if (matched == null) return null;
        final title = matched.title.trim();
        final body = matched.body.trim();
        return (
          title: title.isNotEmpty ? title : fallbackTitle,
          body: body.isNotEmpty ? body : fallbackBody,
        );
      } catch (_) {
        return null;
      }
    }

    if (explicitRecipient == expectedUserId) {
      return (title: fallbackTitle, body: fallbackBody);
    }

    // Without either notification_id or matching recipientUserId, ownership
    // cannot be proven (shared resources return 200 for both participants).
    return null;
  }

  Future<void> loadNotifications({bool? unreadOnly}) async {
    final filterUnread = unreadOnly ?? state.unreadOnly;
    final opId = ++_loadOpId;
    final session = _ref.read(billSessionProvider);
    final userId = session.userId;
    final startedAuthenticated =
        session.isAuthenticated && userId != null && userId.isNotEmpty;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;
    bool canCommit() =>
        mounted &&
        _loadOpId == opId &&
        (!startedAuthenticated ||
            _isSameAuthenticatedSession(userId, epochAtStart));

    state = state.copyWith(
      isLoading: true,
      unreadOnly: filterUnread,
      clearError: true,
      clearBlocked: true,
    );
    try {
      final page = await _repo.listNotifications(unreadOnly: filterUnread);
      if (!canCommit()) return;
      final items = filterUnread
          ? page.items.where((i) => !i.isRead).toList()
          : page.items;
      state = state.copyWith(isLoading: false, items: items);
    } on ApiError catch (e) {
      if (!canCommit()) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      if (!canCommit()) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Không thể tải danh sách thông báo.',
      );
    }
  }

  /// Marks a single notification read (`is_read = true`); never alters business state.
  Future<void> markAsRead(String notificationId) async {
    final session = _ref.read(billSessionProvider);
    final userId = session.userId;
    final startedAuthenticated =
        session.isAuthenticated && userId != null && userId.isNotEmpty;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;
    try {
      await _repo.markRead(notificationId);
      if (!mounted ||
          (startedAuthenticated &&
              !_isSameAuthenticatedSession(userId, epochAtStart))) {
        return;
      }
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
    final session = _ref.read(billSessionProvider);
    final userId = session.userId;
    final startedAuthenticated =
        session.isAuthenticated && userId != null && userId.isNotEmpty;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;
    bool canCommit() =>
        mounted &&
        (!startedAuthenticated ||
            _isSameAuthenticatedSession(userId, epochAtStart));
    try {
      await _repo.markAllRead();
      if (!canCommit()) return;
      state = state.copyWith(
        items: state.unreadOnly
            ? const []
            : [for (final item in state.items) item.copyWith(isRead: true)],
      );
    } on ApiError catch (e) {
      if (!canCommit()) return;
      state = state.copyWith(errorMessage: e.message);
    } catch (_) {
      if (!canCommit()) return;
      state = state.copyWith(
        errorMessage: 'Không thể đánh dấu đã đọc lúc này. Vui lòng thử lại.',
      );
    }
  }

  /// Marks read, verifies authenticated session & target resource access,
  /// and returns the safe in-app route (or null if blocked/stale).
  Future<String?> resolveAndOpen(NotificationItemDto item) async {
    state = state.copyWith(clearBlocked: true);
    final session = _ref.read(billSessionProvider);
    final userId = session.userId;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;

    if (!session.isAuthenticated || userId == null || userId.isEmpty) {
      state = state.copyWith(
        navigationBlockedMessage:
            'Vui lòng đăng nhập tài khoản để mở chi tiết thông báo.',
      );
      return null;
    }

    if (!item.isRead) {
      await markAsRead(item.id);
      if (!_isSameAuthenticatedSession(userId, epochAtStart)) {
        return null;
      }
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
        if (!_isSameAuthenticatedSession(userId, epochAtStart)) {
          return null;
        }
      } on ApiError catch (e) {
        if (!_isSameAuthenticatedSession(userId, epochAtStart)) {
          return null;
        }
        final msg = (e.statusCode == 403 || e.statusCode == 404)
            ? 'Bạn không còn quyền xem hoặc dữ liệu không còn tồn tại.'
            : e.message;
        state = state.copyWith(navigationBlockedMessage: msg);
        return null;
      } on NetworkUncertainException {
        if (!_isSameAuthenticatedSession(userId, epochAtStart)) {
          return null;
        }
        state = state.copyWith(
          navigationBlockedMessage:
              'Không thể kiểm tra quyền truy cập lúc này. Vui lòng thử lại.',
        );
        return null;
      }
    }

    return target.path;
  }

  /// Resolves an opened FCM [PushPayload], refreshes authoritative server data,
  /// verifies target permissions under the active session epoch, and marks the
  /// corresponding notification read (best-effort) without mutating business state.
  Future<String?> resolveAndOpenPush(PushPayload payload) async {
    if (!mounted) return null;
    state = state.copyWith(clearBlocked: true);

    final session = _ref.read(billSessionProvider);
    final userId = session.userId;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;
    if (!session.isAuthenticated || userId == null || userId.isEmpty) {
      state = state.copyWith(
        navigationBlockedMessage:
            'Vui lòng đăng nhập tài khoản để mở chi tiết thông báo.',
      );
      return null;
    }
    if (_clearingFcmCount > 0 || _blockedFcmEpoch == epochAtStart) {
      return null;
    }

    final explicitRecipient = payload.recipientUserId?.trim();
    if (explicitRecipient != null &&
        explicitRecipient.isNotEmpty &&
        explicitRecipient != userId) {
      state = state.copyWith(
        navigationBlockedMessage:
            'Bạn không còn quyền xem hoặc dữ liệu không còn tồn tại.',
      );
      return null;
    }

    final target = resolveNotificationTargetRoute(
      payload.resourceType,
      payload.resourceId,
      eventType: payload.eventType,
    );
    if (target == null) {
      state = state.copyWith(
        navigationBlockedMessage: 'Không xác định được đích điều hướng.',
      );
      return null;
    }

    refreshRelatedData(payload: payload);

    if (target.verificationEndpoint != null && !_ref.read(demoModeProvider)) {
      try {
        await _client.get(target.verificationEndpoint!);
        if (!_isSameAuthenticatedSession(userId, epochAtStart)) return null;
      } on ApiError catch (e) {
        if (!_isSameAuthenticatedSession(userId, epochAtStart)) return null;
        final msg = (e.statusCode == 403 || e.statusCode == 404)
            ? 'Bạn không còn quyền xem hoặc dữ liệu không còn tồn tại.'
            : e.message;
        state = state.copyWith(navigationBlockedMessage: msg);
        return null;
      } on NetworkUncertainException {
        if (!_isSameAuthenticatedSession(userId, epochAtStart)) return null;
        state = state.copyWith(
          navigationBlockedMessage:
              'Không thể kiểm tra quyền truy cập lúc này. Vui lòng thử lại.',
        );
        return null;
      }
    }

    final notifId = payload.notificationId?.trim();
    if (notifId != null && notifId.isNotEmpty) {
      try {
        await _repo.markRead(notifId);
        if (!_isSameAuthenticatedSession(userId, epochAtStart)) return null;
        state = state.copyWith(
          items: state.unreadOnly
              ? state.items.where((item) => item.id != notifId).toList()
              : [
                  for (final item in state.items)
                    if (item.id == notifId)
                      item.copyWith(isRead: true)
                    else
                      item,
                ],
        );
      } on ApiError catch (e) {
        if (!_isSameAuthenticatedSession(userId, epochAtStart)) return null;
        final msg = (e.statusCode == 403 || e.statusCode == 404)
            ? 'Bạn không còn quyền xem hoặc dữ liệu không còn tồn tại.'
            : (e.message.trim().isNotEmpty
                ? e.message
                : 'Không thể xác minh thông báo lúc này. Vui lòng thử lại.');
        state = state.copyWith(navigationBlockedMessage: msg);
        return null;
      } on NetworkUncertainException {
        if (!_isSameAuthenticatedSession(userId, epochAtStart)) return null;
        state = state.copyWith(
          navigationBlockedMessage:
              'Không thể kiểm tra quyền truy cập lúc này. Vui lòng thử lại.',
        );
        return null;
      } catch (_) {
        if (!_isSameAuthenticatedSession(userId, epochAtStart)) return null;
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
    final userId = session.userId;
    final isDemo = _ref.read(demoModeProvider);
    if (!session.isAuthenticated || userId == null || userId.isEmpty) return;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;

    if (state.items.isEmpty && !state.isLoading) {
      try {
        final page = await _repo.listNotifications(unreadOnly: false);
        if (_isSameAuthenticatedSession(userId, epochAtStart) &&
            state.items.isEmpty) {
          state = state.copyWith(items: page.items, clearError: true);
        }
      } catch (_) {
        // Best-effort background prefetch for unread badge; keep UI silent.
      }
    }

    if (isDemo || !_isSameAuthenticatedSession(userId, epochAtStart)) {
      return;
    }
    try {
      await syncFcmToken();
    } catch (_) {
      // Best-effort FCM registration; NoopPushMessagingGateway is a safe no-op.
    }
  }

  Future<void> syncFcmToken({String? explicitToken}) async {
    if (_ref.read(demoModeProvider)) return;
    final session = _ref.read(billSessionProvider);
    final userId = session.userId;
    if (!session.isAuthenticated || userId == null || userId.isEmpty) return;

    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;
    if (!_canSyncFcmForSession(userId, epochAtStart)) return;
    final syncSeq = ++_fcmSyncSeq;
    final bool granted;
    if (explicitToken != null && _push is FirebasePushMessagingGateway) {
      granted = await (_push as FirebasePushMessagingGateway).hasPermission();
    } else {
      granted = await _push.requestPermission();
    }
    if (!_canSyncFcmForSession(userId, epochAtStart) || !granted) {
      return;
    }
    if (syncSeq < _lastGrantedFcmSyncSeq) {
      return;
    }
    _lastGrantedFcmSyncSeq = syncSeq;
    final String? token;
    if (explicitToken != null) {
      token = explicitToken.trim();
    } else {
      final fetched = await _push.getToken();
      if (!_canSyncFcmForSession(userId, epochAtStart) ||
          _lastGrantedFcmSyncSeq != syncSeq) {
        return;
      }
      token = fetched?.trim();
    }
    if (token == null || token.isEmpty) return;
    _latestDesiredFcmToken = token;
    if (_registeredUserId == userId &&
        _registeredFcmToken == token &&
        !_inFlightFcmRegistrations.containsKey(token)) {
      return;
    }

    _knownSessionTokens.add(token);
    final existingRegister = _inFlightFcmRegistrations[token];
    final Future<void> registerFuture;
    if (existingRegister != null) {
      registerFuture = existingRegister;
    } else {
      final created = _repo.registerFcmToken(fcmToken: token);
      final tracked = created.then<void>((_) {}, onError: (_) {});
      _inFlightFcmRegistrations[token] = created;
      _allInFlightFcmFutures.add(tracked);
      registerFuture = created;
      tracked.whenComplete(() {
        if (identical(_inFlightFcmRegistrations[token], created)) {
          _inFlightFcmRegistrations.remove(token);
        }
        _allInFlightFcmFutures.remove(tracked);
      });
    }
    await registerFuture;
    if (!_canSyncFcmForSession(userId, epochAtStart)) {
      return;
    }
    if (_lastGrantedFcmSyncSeq != syncSeq) {
      if (token != _latestDesiredFcmToken &&
          token != _registeredFcmToken &&
          !_inFlightFcmRegistrations.containsKey(token)) {
        try {
          await _repo.unregisterFcmToken(token);
          if (token != _latestDesiredFcmToken &&
              token != _registeredFcmToken &&
              !_inFlightFcmRegistrations.containsKey(token)) {
            _knownSessionTokens.remove(token);
          }
        } catch (_) {
          // Best-effort cleanup of superseded token.
        }
      }
      return;
    }
    final previousToken =
        (_registeredUserId == userId && _registeredFcmToken != token)
            ? _registeredFcmToken
            : null;
    _registeredUserId = userId;
    _registeredFcmToken = token;

    if (previousToken != null &&
        previousToken.isNotEmpty &&
        previousToken != token &&
        !_inFlightFcmRegistrations.containsKey(previousToken)) {
      try {
        await _repo.unregisterFcmToken(previousToken);
        if (_registeredFcmToken != previousToken &&
            _latestDesiredFcmToken != previousToken &&
            !_inFlightFcmRegistrations.containsKey(previousToken)) {
          _knownSessionTokens.remove(previousToken);
        }
      } catch (_) {
        // Best-effort cleanup of rotated token.
      }
    }
  }

  Future<void> handleTokenRefresh(String token) =>
      syncFcmToken(explicitToken: token);

  Future<void> clearFcmToken() async {
    final isDemo = _ref.read(demoModeProvider);
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;
    final userIdAtStart = _ref.read(billSessionProvider).userId;
    _blockedFcmEpoch = epochAtStart;
    _lastGrantedFcmSyncSeq = ++_fcmSyncSeq;
    _latestDesiredFcmToken = null;
    final registeredBeforeClear = _registeredFcmToken?.trim();
    _registeredFcmToken = null;
    _registeredUserId = null;
    if (isDemo) {
      _knownSessionTokens.clear();
      return;
    }
    _clearingFcmCount++;
    try {
      // Wait for all in-flight registrations (including any joined/deduped calls)
      // before issuing DELETE so no late POST re-attaches a token after DELETE.
      while (_allInFlightFcmFutures.isNotEmpty) {
        final batch = _allInFlightFcmFutures.toList();
        await Future.wait(batch);
      }
      if (!mounted) return;
      try {
        if (_ref.read(tokenStoreProvider).sessionEpoch != epochAtStart ||
            _ref.read(billSessionProvider).userId != userIdAtStart) {
          return;
        }
      } catch (_) {
        return;
      }

      final tokensToUnregister = <String>{
        if (registeredBeforeClear != null && registeredBeforeClear.isNotEmpty)
          registeredBeforeClear,
        for (final t in _knownSessionTokens)
          if (t.trim().isNotEmpty) t.trim(),
        for (final t in _inFlightFcmRegistrations.keys)
          if (t.trim().isNotEmpty) t.trim(),
      };
      if (tokensToUnregister.isEmpty) {
        String? fetched;
        try {
          fetched = (await _push.getToken())?.trim();
        } catch (_) {
          fetched = null;
        }
        if (!mounted) return;
        try {
          if (_ref.read(tokenStoreProvider).sessionEpoch != epochAtStart ||
              _ref.read(billSessionProvider).userId != userIdAtStart) {
            return;
          }
        } catch (_) {
          return;
        }
        if (fetched != null && fetched.isNotEmpty) {
          tokensToUnregister.add(fetched);
        }
      }

      for (final token in tokensToUnregister) {
        if (!mounted) return;
        try {
          if (_ref.read(tokenStoreProvider).sessionEpoch != epochAtStart ||
              _ref.read(billSessionProvider).userId != userIdAtStart) {
            return;
          }
        } catch (_) {
          return;
        }
        try {
          await _repo.unregisterFcmToken(token);
          _knownSessionTokens.remove(token);
        } on ApiError {
          // Best-effort on logout.
        } catch (_) {
          // Best-effort on logout.
        }
      }
    } finally {
      _clearingFcmCount--;
    }
  }
}
