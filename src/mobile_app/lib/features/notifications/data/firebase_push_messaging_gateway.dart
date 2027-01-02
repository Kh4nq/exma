import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/notification_models.dart';
import '../domain/push_messaging_gateway.dart';

/// Android FCM gateway backed by the native `vn.exma/push_messaging`
/// [MethodChannel] (`ExmaPushPlugin.kt`). Falls back safely to no-op results
/// when Firebase (`google-services.json`) or the platform channel is absent.
class FirebasePushMessagingGateway implements PushMessagingGateway {
  static const channelName = 'vn.exma/push_messaging';

  final MethodChannel _channel;
  final _tokenRefreshController = StreamController<String>.broadcast();
  final _foregroundController = StreamController<PushPayload>.broadcast();
  final _openedController = StreamController<PushPayload>.broadcast();
  bool _channelMissing = false;
  bool _disposed = false;

  FirebasePushMessagingGateway({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(channelName) {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (_disposed) return;
    switch (call.method) {
      case 'onTokenRefresh':
        final raw = call.arguments;
        final token = raw is String ? raw.trim() : '';
        if (token.isNotEmpty) {
          _tokenRefreshController.add(token);
        }
        break;
      case 'onForegroundMessage':
        final raw = call.arguments;
        if (raw is Map) {
          final payload = PushPayload.fromMap(raw);
          if (!payload.isEmpty) {
            _foregroundController.add(payload);
          }
        }
        break;
      case 'onNotificationOpened':
        final raw = call.arguments;
        if (raw is Map) {
          final payload = PushPayload.fromMap(raw);
          if (!payload.isEmpty) {
            _openedController.add(payload);
          }
        }
        break;
      default:
        break;
    }
  }

  Future<bool> isConfigured() async {
    if (_disposed || _channelMissing) return false;
    try {
      return (await _channel.invokeMethod<bool>('isConfigured')) ?? false;
    } on MissingPluginException {
      _channelMissing = true;
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> hasPermission() async {
    if (_disposed || _channelMissing || !await isConfigured()) return false;
    try {
      return (await _channel.invokeMethod<bool>('hasPermission')) ?? false;
    } on MissingPluginException {
      _channelMissing = true;
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (_disposed || _channelMissing || !await isConfigured()) return false;
    try {
      return (await _channel.invokeMethod<bool>('requestPermission')) ?? false;
    } on MissingPluginException {
      _channelMissing = true;
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<String?> getToken() async {
    if (_disposed || _channelMissing || !await isConfigured()) return null;
    try {
      final token = (await _channel.invokeMethod<String>('getToken'))?.trim();
      return (token == null || token.isEmpty) ? null : token;
    } on MissingPluginException {
      _channelMissing = true;
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<PushPayload?> getInitialMessage() async {
    if (_disposed || _channelMissing) return null;
    try {
      final raw =
          await _channel.invokeMethod<Map<Object?, Object?>>('getInitialMessage');
      if (raw == null) return null;
      final payload = PushPayload.fromMap(raw);
      return payload.isEmpty ? null : payload;
    } on MissingPluginException {
      _channelMissing = true;
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Stream<String> get onTokenRefresh => _tokenRefreshController.stream;

  @override
  Stream<PushPayload> get onForegroundMessage => _foregroundController.stream;

  @override
  Stream<PushPayload> get onNotificationOpened => _openedController.stream;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _channel.setMethodCallHandler(null);
    _tokenRefreshController.close();
    _foregroundController.close();
    _openedController.close();
  }
}
