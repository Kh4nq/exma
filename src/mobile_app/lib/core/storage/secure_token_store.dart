import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import '../session/session_state.dart';

/// Secure JWT, refresh token, persistent device ID & cached user identity
/// storage backed by Keystore / Keychain (HD02 §1 & §3, DP15A).
class SecureTokenStore implements TokenStore {
  static const _accessTokenKey = 'exma_access_token';
  static const _refreshTokenKey = 'exma_refresh_token';
  static const _deviceIdKey = 'exma_device_id';
  static const _cachedUserKey = 'exma_cached_session_user';

  final FlutterSecureStorage _storage;
  final Uuid _uuid;
  int _sessionEpoch = 0;
  String? _cachedDeviceId;
  Future<void> _opQueue = Future<void>.value();

  SecureTokenStore({
    FlutterSecureStorage storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
    Uuid uuid = const Uuid(),
  })  : _storage = storage,
        _uuid = uuid;

  /// Serializes mutating secure storage operations so writes/deletes never interleave.
  Future<T> _serialized<T>(Future<T> Function() action) {
    final next = _opQueue.then((_) => action());
    _opQueue = next.then((_) {}, onError: (_) {});
    return next;
  }

  @override
  int get sessionEpoch => _sessionEpoch;

  @override
  int invalidateSessionEpoch() => ++_sessionEpoch;

  @override
  Future<String?> readAccessToken() =>
      _opQueue.then((_) => _storage.read(key: _accessTokenKey));

  @override
  Future<void> writeAccessToken(String token) =>
      _serialized(() => _storage.write(key: _accessTokenKey, value: token));

  @override
  Future<String?> readRefreshToken() =>
      _opQueue.then((_) => _storage.read(key: _refreshTokenKey));

  @override
  Future<void> writeRefreshToken(String token) =>
      _serialized(() => _storage.write(key: _refreshTokenKey, value: token));

  @override
  Future<bool> writeTokenPair({
    required String accessToken,
    String? refreshToken,
    int? expectedEpoch,
    bool advanceEpoch = false,
  }) {
    final int targetEpoch;
    if (expectedEpoch != null) {
      if (_sessionEpoch != expectedEpoch) return Future.value(false);
      targetEpoch = advanceEpoch ? ++_sessionEpoch : expectedEpoch;
    } else {
      targetEpoch = ++_sessionEpoch;
    }

    return _serialized(() async {
      if (_sessionEpoch != targetEpoch) return false;
      await _storage.write(key: _accessTokenKey, value: accessToken);
      if (_sessionEpoch != targetEpoch) return false;
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _storage.write(key: _refreshTokenKey, value: refreshToken);
      } else {
        await _storage.delete(key: _refreshTokenKey);
      }
      return _sessionEpoch == targetEpoch;
    });
  }

  @override
  Future<String> readOrCreateDeviceId() async {
    final cached = _cachedDeviceId;
    if (cached != null && cached.isNotEmpty) return cached;

    try {
      final stored = await _storage.read(key: _deviceIdKey);
      if (stored != null && stored.trim().isNotEmpty) {
        _cachedDeviceId = stored.trim();
        return _cachedDeviceId!;
      }
    } on MissingPluginException {
      // Fallback to in-memory generated UUID in environments without platform plugin.
    } on PlatformException {
      // Fallback to in-memory generated UUID when keystore read fails.
    }

    final generated = _uuid.v4();
    _cachedDeviceId = generated;
    try {
      await _storage.write(key: _deviceIdKey, value: generated);
    } on MissingPluginException {
      // Safe fallback in tests without platform channel.
    } on PlatformException {
      // Safe fallback if keystore write fails.
    }
    return generated;
  }

  @override
  Future<bool> clearAccessToken({int? expectedEpoch}) {
    if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
      return Future.value(false);
    }
    // Advance epoch synchronously so any in-flight refresh cannot restore tokens.
    final clearEpoch = ++_sessionEpoch;
    return _serialized(() async {
      if (_sessionEpoch != clearEpoch) return false;
      await _storage.delete(key: _accessTokenKey);
      if (_sessionEpoch != clearEpoch) return false;
      await _storage.delete(key: _refreshTokenKey);
      if (_sessionEpoch != clearEpoch) return false;
      await _storage.delete(key: _cachedUserKey);
      return _sessionEpoch == clearEpoch;
    });
  }

  @override
  Future<CachedSessionUser?> readCachedUser() async {
    final raw = await _opQueue.then((_) => _storage.read(key: _cachedUserKey));
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return CachedSessionUser.tryFromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> writeCachedUser(
    CachedSessionUser user, {
    int? expectedEpoch,
  }) {
    if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
      return Future.value(false);
    }
    return _serialized(() async {
      if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
        return false;
      }
      await _storage.write(
        key: _cachedUserKey,
        value: jsonEncode(user.toJson()),
      );
      return expectedEpoch == null || _sessionEpoch == expectedEpoch;
    });
  }

  @override
  Future<bool> clearCachedUser({int? expectedEpoch}) {
    if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
      return Future.value(false);
    }
    return _serialized(() async {
      if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
        return false;
      }
      await _storage.delete(key: _cachedUserKey);
      return expectedEpoch == null || _sessionEpoch == expectedEpoch;
    });
  }
}
