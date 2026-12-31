import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import '../session/session_state.dart';

/// Secure JWT, refresh token, persistent device ID & cached user identity
/// storage backed by Keystore / Keychain (HD02 §1 & §3, DP15A).
///
/// Persists `(access_token, refresh_token, user)` under a single JSON key
/// (`_sessionKey`) so credential and identity updates are atomic and rollback
/// cleanly if interrupted by a concurrent session transition.
class SecureTokenStore implements TokenStore {
  static const _sessionKey = 'exma_session_v1';
  static const _clearedSessionTombstone = '{}';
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

  Map<String, dynamic>? _decodeSessionMap(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return Map<String, dynamic>.from(decoded);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  String? _encodeSessionMap(Map<String, dynamic> map) {
    final access = map['access_token'];
    final refresh = map['refresh_token'];
    final user = map['user'];
    final hasAccess = access is String && access.isNotEmpty;
    final hasRefresh = refresh is String && refresh.isNotEmpty;
    final hasUser = user is Map && user.isNotEmpty;
    if (!hasAccess && !hasRefresh && !hasUser) return null;
    return jsonEncode({
      if (hasAccess) 'access_token': access,
      if (hasRefresh) 'refresh_token': refresh,
      if (hasUser) 'user': user,
    });
  }

  Future<Map<String, dynamic>?> _readSessionMapInternal() async {
    final raw = await _storage.read(key: _sessionKey);
    // Once _sessionKey exists (including '{}' tombstone after logout),
    // never fall back to legacy keys.
    if (raw != null) {
      final decoded = _decodeSessionMap(raw);
      return (decoded == null || decoded.isEmpty) ? null : decoded;
    }

    // Legacy fallback for sessions written prior to single-key storage.
    final access = await _storage.read(key: _accessTokenKey);
    final refresh = await _storage.read(key: _refreshTokenKey);
    final cachedUserRaw = await _storage.read(key: _cachedUserKey);
    final userMap = _decodeSessionMap(cachedUserRaw);
    final map = <String, dynamic>{
      if (access != null && access.isNotEmpty) 'access_token': access,
      if (refresh != null && refresh.isNotEmpty) 'refresh_token': refresh,
      if (userMap != null) 'user': userMap,
    };
    return map.isEmpty ? null : map;
  }

  Future<void> _restoreSessionRawInternal(String? previousRaw) async {
    try {
      if (previousRaw != null && previousRaw.isNotEmpty) {
        await _storage.write(key: _sessionKey, value: previousRaw);
      } else {
        await _storage.delete(key: _sessionKey);
      }
    } catch (_) {
      try {
        await _storage.write(key: _sessionKey, value: _clearedSessionTombstone);
      } catch (_) {}
    }
  }

  Future<void> _deleteLegacyKeysInternal() async {
    Object? firstError;
    StackTrace? firstStackTrace;
    for (final key in const [
      _accessTokenKey,
      _refreshTokenKey,
      _cachedUserKey,
    ]) {
      try {
        await _storage.delete(key: key);
      } catch (e, st) {
        firstError ??= e;
        firstStackTrace ??= st;
      }
    }
    if (firstError != null) {
      Error.throwWithStackTrace(firstError, firstStackTrace!);
    }
  }

  Future<bool> _hasAnyLegacyKeyInternal() async {
    for (final key in const [
      _accessTokenKey,
      _refreshTokenKey,
      _cachedUserKey,
    ]) {
      final value = await _storage.read(key: key);
      if (value != null && value.isNotEmpty) return true;
    }
    return false;
  }

  Future<bool> _commitSessionSnapshotInternal({
    required Map<String, dynamic> nextMap,
    required int expectedEpoch,
    String? previousRawOverride,
    bool advanceEpochOnCommit = false,
    bool cleanLegacyKeysAfterCommit = false,
    void Function()? onCommitted,
  }) async {
    if (_sessionEpoch != expectedEpoch) return false;
    final previousRaw = previousRawOverride ?? await _storage.read(key: _sessionKey);
    if (_sessionEpoch != expectedEpoch) return false;

    final encoded = _encodeSessionMap(nextMap);
    await _storage.write(
      key: _sessionKey,
      value: encoded ?? _clearedSessionTombstone,
    );

    if (_sessionEpoch != expectedEpoch) {
      await _restoreSessionRawInternal(previousRaw);
      return false;
    }

    if (advanceEpochOnCommit) {
      _sessionEpoch++;
    }
    onCommitted?.call();
    if (cleanLegacyKeysAfterCommit) {
      try {
        await _deleteLegacyKeysInternal();
      } catch (_) {
        // Non-fatal: _sessionKey already shadows legacy keys.
      }
    }
    return true;
  }

  @override
  int get sessionEpoch => _sessionEpoch;

  @override
  int invalidateSessionEpoch() => ++_sessionEpoch;

  @override
  Future<String?> readAccessToken() => _opQueue.then((_) async {
        final map = await _readSessionMapInternal();
        final value = map?['access_token'];
        return value is String && value.isNotEmpty ? value : null;
      });

  @override
  Future<void> writeAccessToken(String token) => _serialized(() async {
        final current = await _readSessionMapInternal() ?? <String, dynamic>{};
        current['access_token'] = token;
        final encoded = _encodeSessionMap(current);
        await _storage.write(
          key: _sessionKey,
          value: encoded ?? _clearedSessionTombstone,
        );
      });

  @override
  Future<String?> readRefreshToken() => _opQueue.then((_) async {
        final map = await _readSessionMapInternal();
        final value = map?['refresh_token'];
        return value is String && value.isNotEmpty ? value : null;
      });

  @override
  Future<void> writeRefreshToken(String token) => _serialized(() async {
        final current = await _readSessionMapInternal() ?? <String, dynamic>{};
        if (token.isNotEmpty) {
          current['refresh_token'] = token;
        } else {
          current.remove('refresh_token');
        }
        final encoded = _encodeSessionMap(current);
        await _storage.write(
          key: _sessionKey,
          value: encoded ?? _clearedSessionTombstone,
        );
      });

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
      final previousRaw = await _storage.read(key: _sessionKey);
      if (_sessionEpoch != targetEpoch) return false;
      final current = previousRaw != null
          ? (_decodeSessionMap(previousRaw) ?? <String, dynamic>{})
          : (await _readSessionMapInternal() ?? <String, dynamic>{});
      if (_sessionEpoch != targetEpoch) return false;
      current['access_token'] = accessToken;
      if (refreshToken != null && refreshToken.isNotEmpty) {
        current['refresh_token'] = refreshToken;
      } else {
        current.remove('refresh_token');
      }
      return _commitSessionSnapshotInternal(
        nextMap: current,
        expectedEpoch: targetEpoch,
        previousRawOverride: previousRaw,
      );
    });
  }

  @override
  Future<bool> writeSession({
    required String accessToken,
    String? refreshToken,
    required CachedSessionUser user,
    int? expectedEpoch,
    void Function()? onCommitted,
  }) {
    if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
      return Future.value(false);
    }
    final writeEpoch = ++_sessionEpoch;
    final nextMap = <String, dynamic>{
      'access_token': accessToken,
      if (refreshToken != null && refreshToken.isNotEmpty)
        'refresh_token': refreshToken,
      'user': user.toJson(),
    };
    return _serialized(() async {
      if (_sessionEpoch != writeEpoch) return false;
      return _commitSessionSnapshotInternal(
        nextMap: nextMap,
        expectedEpoch: writeEpoch,
        advanceEpochOnCommit: true,
        cleanLegacyKeysAfterCommit: true,
        onCommitted: onCommitted,
      );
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
  Future<bool> clearAccessToken({
    int? expectedEpoch,
    void Function()? onCleared,
  }) {
    if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
      return Future.value(false);
    }
    // Advance epoch synchronously so any in-flight refresh cannot restore tokens.
    final clearEpoch = ++_sessionEpoch;
    return _serialized(() async {
      if (_sessionEpoch != clearEpoch) return false;
      final previousRaw = await _storage.read(key: _sessionKey);
      final previousMap = previousRaw != null
          ? _decodeSessionMap(previousRaw)
          : await _readSessionMapInternal();
      if (_sessionEpoch != clearEpoch) return false;
      final rollbackRaw = previousRaw ??
          (previousMap != null ? _encodeSessionMap(previousMap) : null);

      // Write an explicit '{}' tombstone FIRST so an interrupted logout or
      // failed legacy-key delete can never fall back to legacy keys.
      var tombstoneWritten = false;
      try {
        await _storage.write(
          key: _sessionKey,
          value: _clearedSessionTombstone,
        );
        tombstoneWritten = true;
      } catch (_) {
        // If writing the tombstone fails (e.g. keystore write error), only
        // delete _sessionKey when legacy keys are confirmed cleared or absent;
        // otherwise keep _sessionKey intact rather than resurrecting legacy keys.
        var legacyDeleted = false;
        try {
          await _deleteLegacyKeysInternal();
          legacyDeleted = true;
        } catch (_) {}
        if (!legacyDeleted && await _hasAnyLegacyKeyInternal()) {
          rethrow;
        }
        await _storage.delete(key: _sessionKey);
      }
      if (_sessionEpoch != clearEpoch) {
        await _restoreSessionRawInternal(rollbackRaw);
        return false;
      }
      if (tombstoneWritten) {
        try {
          await _deleteLegacyKeysInternal();
        } catch (_) {
          // Non-fatal: tombstone already prevents legacy key resurrection.
        }
      }
      if (_sessionEpoch != clearEpoch) {
        await _restoreSessionRawInternal(rollbackRaw);
        return false;
      }
      onCleared?.call();
      return true;
    });
  }

  @override
  Future<CachedSessionUser?> readCachedUser() => _opQueue.then((_) async {
        final map = await _readSessionMapInternal();
        return CachedSessionUser.tryFromJson(map?['user']);
      });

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
      final previousRaw = await _storage.read(key: _sessionKey);
      if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
        return false;
      }
      final current = previousRaw != null
          ? (_decodeSessionMap(previousRaw) ?? <String, dynamic>{})
          : (await _readSessionMapInternal() ?? <String, dynamic>{});
      if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
        return false;
      }
      current['user'] = user.toJson();
      final encoded = _encodeSessionMap(current);
      await _storage.write(
        key: _sessionKey,
        value: encoded ?? _clearedSessionTombstone,
      );
      if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
        await _restoreSessionRawInternal(previousRaw);
        return false;
      }
      return true;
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
      final previousRaw = await _storage.read(key: _sessionKey);
      if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
        return false;
      }
      final current = previousRaw != null
          ? (_decodeSessionMap(previousRaw) ?? <String, dynamic>{})
          : (await _readSessionMapInternal() ?? <String, dynamic>{});
      if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
        return false;
      }
      current.remove('user');
      final encoded = _encodeSessionMap(current);
      await _storage.write(
        key: _sessionKey,
        value: encoded ?? _clearedSessionTombstone,
      );
      if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
        await _restoreSessionRawInternal(previousRaw);
        return false;
      }
      return true;
    });
  }
}
