import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../session/session_state.dart';

/// Secure JWT storage backed by Android Keystore / iOS Keychain (HD02 §1 & §3).
class SecureTokenStore implements TokenStore {
  static const _accessTokenKey = 'exma_access_token';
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
  Future<void> clearAccessToken() => _storage.delete(key: _accessTokenKey);
}
