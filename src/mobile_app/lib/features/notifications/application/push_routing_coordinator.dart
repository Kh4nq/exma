import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/session/session_state.dart';
import '../../bills/application/bill_providers.dart';
import '../domain/notification_models.dart';
import '../domain/push_messaging_gateway.dart';
import 'notification_controller.dart';

/// Coordinates FCM token rotations, cold-start initial messages, foreground
/// banners, lock-screen/background taps, and session-switch cancellation across
/// the root [BillsApp] lifecycle (`DP15B`).
///
/// Guarantees:
/// - Never treats a push payload as settled transaction truth; always triggers
///   authoritative server refreshes via [NotificationController.refreshRelatedData].
/// - Never navigates using a stale payload after logout, guest mode, expiry, or
///   an account switch.
class PushRoutingCoordinator {
  final WidgetRef _ref;
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey;

  StreamSubscription<String>? _tokenSub;
  StreamSubscription<PushPayload>? _foregroundSub;
  StreamSubscription<PushPayload>? _openedSub;
  PushPayload? _pendingInitialPayload;
  int _openOpId = 0;
  bool _started = false;
  bool _disposed = false;

  PushRoutingCoordinator({
    required WidgetRef ref,
    required GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey,
  })  : _ref = ref,
        _scaffoldMessengerKey = scaffoldMessengerKey;

  bool _isSameAuthenticatedSession(String userId, int epochAtStart) {
    final session = _ref.read(billSessionProvider);
    final currentEpoch = _ref.read(tokenStoreProvider).sessionEpoch;
    return !_disposed &&
        session.isAuthenticated &&
        session.userId == userId &&
        currentEpoch == epochAtStart;
  }

  void start() {
    if (_started || _disposed) return;
    _started = true;

    final gateway = _ref.read(pushMessagingGatewayProvider);
    _tokenSub = gateway.onTokenRefresh.listen((token) {
      if (_disposed) return;
      unawaited(
        _ref
            .read(notificationControllerProvider.notifier)
            .handleTokenRefresh(token)
            .catchError((_) {}),
      );
    });
    _foregroundSub = gateway.onForegroundMessage.listen(_handleForegroundMessage);
    _openedSub = gateway.onNotificationOpened.listen(_handleOpenedNotification);
    unawaited(_consumeInitialMessage(gateway));
  }

  Future<void> _consumeInitialMessage(PushMessagingGateway gateway) async {
    PushPayload? initial;
    try {
      initial = await gateway.getInitialMessage();
    } catch (_) {
      return;
    }
    if (_disposed || initial == null || initial.isEmpty) return;

    final session = _ref.read(billSessionProvider);
    if (session.isAuthenticated) {
      await openPushPayload(initial);
    } else if (session.mode == AppMode.unauthenticated &&
        !session.sessionExpired) {
      _pendingInitialPayload = initial;
    }
  }

  void onSessionChanged(SessionState? prev, SessionState next) {
    if (_disposed) return;

    final boundaryChanged = prev?.mode != next.mode ||
        prev?.userId != next.userId ||
        next.sessionExpired;
    if (boundaryChanged) {
      ++_openOpId;
      _scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
    }

    final shouldClearPending = next.isGuest ||
        next.sessionExpired ||
        ((prev?.isAuthenticated ?? false) && !next.isAuthenticated) ||
        ((prev?.isAuthenticated ?? false) &&
            next.isAuthenticated &&
            prev?.userId != next.userId);
    if (shouldClearPending) {
      _pendingInitialPayload = null;
    }

    if (next.isAuthenticated &&
        !(prev?.isAuthenticated ?? false) &&
        _pendingInitialPayload != null) {
      final pending = _pendingInitialPayload!;
      _pendingInitialPayload = null;
      Future.microtask(() => openPushPayload(pending));
    }
  }

  void _handleForegroundMessage(PushPayload payload) {
    if (_disposed || payload.isEmpty || _ref.read(demoModeProvider)) return;
    if (!_ref.read(billSessionProvider).isAuthenticated) return;

    _ref
        .read(notificationControllerProvider.notifier)
        .refreshRelatedData(payload: payload);

    final target = resolveNotificationTargetRoute(
      payload.resourceType,
      payload.resourceId,
      eventType: payload.eventType,
    );
    final messenger = _scaffoldMessengerKey.currentState;
    if (messenger == null) return;

    final title = payload.title.trim();
    final body = payload.body.trim();
    final displayText = title.isNotEmpty && body.isNotEmpty
        ? '$title — $body'
        : (title.isNotEmpty
            ? title
            : (body.isNotEmpty ? body : 'Bạn có thông báo mới.'));

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: const Key('push-foreground-banner'),
          content: Text(
            displayText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          action: target == null
              ? null
              : SnackBarAction(
                  label: 'Xem',
                  onPressed: () => unawaited(openPushPayload(payload)),
                ),
        ),
      );
  }

  void _handleOpenedNotification(PushPayload payload) {
    if (_disposed || payload.isEmpty) return;

    final session = _ref.read(billSessionProvider);
    if (session.mode == AppMode.unauthenticated && !session.sessionExpired) {
      _pendingInitialPayload = payload;
      return;
    }
    unawaited(openPushPayload(payload));
  }

  Future<void> openPushPayload(PushPayload payload) async {
    if (_disposed || payload.isEmpty) return;

    final opId = ++_openOpId;
    final session = _ref.read(billSessionProvider);
    final userId = session.userId;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;

    final route = await _ref
        .read(notificationControllerProvider.notifier)
        .resolveAndOpenPush(payload);
    if (_disposed || _openOpId != opId) return;
    if (userId != null &&
        userId.isNotEmpty &&
        !_isSameAuthenticatedSession(userId, epochAtStart)) {
      return;
    }

    if (route != null) {
      final router = _ref.read(billRouterProvider);
      final currentUri = router.routerDelegate.currentConfiguration.uri.toString();
      if (currentUri != route) {
        router.push(route);
      }
      return;
    }

    final blocked =
        _ref.read(notificationControllerProvider).navigationBlockedMessage;
    if (blocked != null && blocked.isNotEmpty) {
      _scaffoldMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            key: const Key('push-blocked-snackbar'),
            content: Text(blocked),
          ),
        );
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    ++_openOpId;
    _pendingInitialPayload = null;
    _tokenSub?.cancel();
    _foregroundSub?.cancel();
    _openedSub?.cancel();
  }
}
