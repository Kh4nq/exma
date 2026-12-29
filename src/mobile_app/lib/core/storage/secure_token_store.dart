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

  SecureTokenStore({
    FlutterSecureStorage storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
    Uuid uuid = const Uuid(),
  })  : _storage = storage,
        _uuid = uuid;

  @override
  int get sessionEpoch => _sessionEpoch;

  @override
  Future<String?> readAccessToken() => _storage.read(key: _accessTokenKey);

  @override
  Future<void> writeAccessToken(String token) =>
      _storage.write(key: _accessTokenKey, value: token);

  @override
  Future<String?> readRefreshToken() => _storage.read(key: _refreshTokenKey);

  @override
  Future<void> writeRefreshToken(String token) =>
      _storage.write(key: _refreshTokenKey, value: token);

  @override
  Future<bool> writeTokenPair({
    required String accessToken,
    required String refreshToken,
    int? expectedEpoch,
  }) async {
    final int targetEpoch;
    if (expectedEpoch != null) {
      if (_sessionEpoch != expectedEpoch) return false;
      targetEpoch = expectedEpoch;
    } else {
      _sessionEpoch++;
      targetEpoch = _sessionEpoch;
    }

    await _storage.write(key: _accessTokenKey, value: accessToken);
    if (_sessionEpoch != targetEpoch) {
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _refreshTokenKey);
      return false;
    }
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
    if (_sessionEpoch != targetEpoch) {
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _refreshTokenKey);
      return false;
    }
    return true;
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
  Future<void> clearAccessToken() async {
    // Advance epoch synchronously so any in-flight refresh cannot restore tokens.
    _sessionEpoch++;
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _cachedUserKey);
  }

  @override
  Future<CachedSessionUser?> readCachedUser() async {
    final raw = await _storage.read(key: _cachedUserKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return CachedSessionUser.tryFromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeCachedUser(CachedSessionUser user) => _storage.write(
        key: _cachedUserKey,
        value: jsonEncode(user.toJson()),
      );

  @override
  Future<void> clearCachedUser() => _storage.delete(key: _cachedUserKey);
}
