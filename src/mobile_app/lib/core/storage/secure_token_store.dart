import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../session/session_state.dart';

/// Secure JWT & cached user identity storage backed by Keystore / Keychain (HD02 §1 & §3).
class SecureTokenStore implements TokenStore {
  static const _accessTokenKey = 'exma_access_token';
  static const _cachedUserKey = 'exma_cached_session_user';
  final FlutterSecureStorage _storage;

  const SecureTokenStore({
    FlutterSecureStorage storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
  }) : _storage = storage;

  @override
  Future<String?> readAccessToken() => _storage.read(key: _accessTokenKey);

  @override
  Future<void> writeAccessToken(String token) =>
      _storage.write(key: _accessTokenKey, value: token);

  @override
  Future<void> clearAccessToken() async {
    await _storage.delete(key: _accessTokenKey);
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
