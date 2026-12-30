import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../storage/secure_token_store.dart';

/// Authentication / offline operating mode of the app (HD02 §3).
enum AppMode { unauthenticated, guestOffline, authenticated }

/// Immutable session state separating Guest Offline and Authenticated namespaces.
class SessionState {
  final AppMode mode;
  final String? userId;
  final String? displayName;
  final String? email;
  final bool isNetworkOffline;
  final bool sessionExpired;

  const SessionState({
    required this.mode,
    this.userId,
    this.displayName,
    this.email,
    this.isNetworkOffline = false,
    this.sessionExpired = false,
  });

  String get scopeNamespace =>
      mode == AppMode.authenticated ? 'user:$userId' : 'guest:local';

  bool get isAuthenticated => mode == AppMode.authenticated;
  bool get isGuest => mode == AppMode.guestOffline;
  bool get isOffline => isNetworkOffline;

  SessionState copyWith({
    AppMode? mode,
    String? userId,
    String? displayName,
    String? email,
    bool? isNetworkOffline,
    bool? sessionExpired,
  }) =>
      SessionState(
        mode: mode ?? this.mode,
        userId: userId ?? this.userId,
        displayName: displayName ?? this.displayName,
        email: email ?? this.email,
        isNetworkOffline: isNetworkOffline ?? this.isNetworkOffline,
        sessionExpired: sessionExpired ?? this.sessionExpired,
      );
}

/// Persisted minimal user identity for cold-start offline read cache (HT-02).
class CachedSessionUser {
  final String userId;
  final String displayName;
  final String email;

  const CachedSessionUser({
    required this.userId,
    required this.displayName,
    required this.email,
  });

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'display_name': displayName,
        'email': email,
      };

  static CachedSessionUser? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final userId = raw['user_id'];
    if (userId is! String || userId.trim().isEmpty) return null;
    final displayName = raw['display_name'];
    final email = raw['email'];
    return CachedSessionUser(
      userId: userId,
      displayName: displayName is String ? displayName : '',
      email: email is String ? email : '',
    );
  }
}

/// Abstract storage for the current user's JWT tokens, persistent device ID,
/// cached identity, and session epoch guard against stale async refreshes.
abstract class TokenStore {
  /// Monotonically increases whenever the active session changes (login/logout/expire).
  int get sessionEpoch;

  /// Synchronously advances [sessionEpoch] without deleting stored tokens yet,
  /// so in-flight refreshes are invalidated the instant logout begins.
  int invalidateSessionEpoch();

  Future<String?> readAccessToken();
  Future<void> writeAccessToken(String token);
  Future<String?> readRefreshToken();
  Future<void> writeRefreshToken(String token);

  /// Atomically stores a new access token and optional refresh token.
  ///
  /// When [expectedEpoch] is provided (e.g. token refresh or login completion),
  /// the write is skipped and returns `false` if the active session changed.
  /// Set [advanceEpoch] to `true` when committing a new credential (login / OTP
  /// verification / account switch) so any request or refresh started while
  /// login was pending is invalidated immediately. Leave it `false` for
  /// same-session token refresh rotation.
  /// When [refreshToken] is null or empty, any previously stored refresh token
  /// is cleared so a new session never inherits another account's refresh token.
  Future<bool> writeTokenPair({
    required String accessToken,
    String? refreshToken,
    int? expectedEpoch,
    bool advanceEpoch = false,
  });

  /// Atomically persists access token, optional refresh token, and cached user
  /// identity as a single snapshot.
  ///
  /// When [expectedEpoch] is provided, the write is skipped and returns `false`
  /// if the active session changed before or during the write (rolling back
  /// any partial/interrupted write). When the snapshot is committed,
  /// [onCommitted] is invoked synchronously in the same turn right after
  /// advancing [sessionEpoch] so in-memory session state and persisted
  /// credentials switch together.
  Future<bool> writeSession({
    required String accessToken,
    String? refreshToken,
    required CachedSessionUser user,
    int? expectedEpoch,
    void Function()? onCommitted,
  });

  /// Returns a persistent device UUID preserved across logout/session expiry.
  Future<String> readOrCreateDeviceId();

  /// Clears stored tokens and cached user when [expectedEpoch] matches (or is null).
  /// When [onCleared] is provided, it is invoked synchronously once storage has
  /// been cleared under the matching epoch.
  /// Returns `true` if cleared, `false` if skipped due to a newer session.
  Future<bool> clearAccessToken({
    int? expectedEpoch,
    void Function()? onCleared,
  });

  Future<CachedSessionUser?> readCachedUser();

  /// Persists cached user identity when [expectedEpoch] matches (or is null).
  Future<bool> writeCachedUser(CachedSessionUser user, {int? expectedEpoch});

  /// Clears cached user identity when [expectedEpoch] matches (or is null).
  Future<bool> clearCachedUser({int? expectedEpoch});
}

/// Default in-memory token store for tests and demo mode.
class InMemoryTokenStore implements TokenStore {
  final Uuid _uuid;
  int _sessionEpoch = 0;
  String? _token;
  String? _refreshToken;
  String? _deviceId;
  CachedSessionUser? _cachedUser;

  InMemoryTokenStore({
    Uuid uuid = const Uuid(),
    String? initialDeviceId,
  })  : _uuid = uuid,
        _deviceId = initialDeviceId;

  @override
  int get sessionEpoch => _sessionEpoch;

  @override
  int invalidateSessionEpoch() => ++_sessionEpoch;

  @override
  Future<String?> readAccessToken() async => _token;

  @override
  Future<void> writeAccessToken(String token) async {
    _token = token;
  }

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<void> writeRefreshToken(String token) async {
    _refreshToken = token;
  }

  @override
  Future<bool> writeTokenPair({
    required String accessToken,
    String? refreshToken,
    int? expectedEpoch,
    bool advanceEpoch = false,
  }) async {
    if (expectedEpoch != null) {
      if (_sessionEpoch != expectedEpoch) return false;
      if (advanceEpoch) _sessionEpoch++;
    } else {
      _sessionEpoch++;
    }
    _token = accessToken;
    _refreshToken =
        (refreshToken != null && refreshToken.isNotEmpty) ? refreshToken : null;
    return true;
  }

  @override
  Future<bool> writeSession({
    required String accessToken,
    String? refreshToken,
    required CachedSessionUser user,
    int? expectedEpoch,
    void Function()? onCommitted,
  }) async {
    if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
      return false;
    }
    _sessionEpoch++;
    _token = accessToken;
    _refreshToken =
        (refreshToken != null && refreshToken.isNotEmpty) ? refreshToken : null;
    _cachedUser = user;
    _sessionEpoch++;
    onCommitted?.call();
    return true;
  }

  @override
  Future<String> readOrCreateDeviceId() async => _deviceId ??= _uuid.v4();

  @override
  Future<bool> clearAccessToken({
    int? expectedEpoch,
    void Function()? onCleared,
  }) async {
    if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
      return false;
    }
    _sessionEpoch++;
    _token = null;
    _refreshToken = null;
    _cachedUser = null;
    onCleared?.call();
    return true;
  }

  @override
  Future<CachedSessionUser?> readCachedUser() async => _cachedUser;

  @override
  Future<bool> writeCachedUser(
    CachedSessionUser user, {
    int? expectedEpoch,
  }) async {
    if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
      return false;
    }
    _cachedUser = user;
    return true;
  }

  @override
  Future<bool> clearCachedUser({int? expectedEpoch}) async {
    if (expectedEpoch != null && _sessionEpoch != expectedEpoch) {
      return false;
    }
    _cachedUser = null;
    return true;
  }
}

/// Manages transitions between unauthenticated, guestOffline, and authenticated.
class SessionNotifier extends StateNotifier<SessionState> {
  final TokenStore _tokenStore;

  SessionNotifier(this._tokenStore, {SessionState? initialState})
      : super(initialState ?? const SessionState(mode: AppMode.unauthenticated));

  void enterGuestMode() {
    state = SessionState(
      mode: AppMode.guestOffline,
      userId: 'guest_0001',
      displayName: 'Khách',
      isNetworkOffline: state.isNetworkOffline,
    );
  }

  Future<bool> _cleanupFailedCommit(int committedEpoch) async {
    if (_tokenStore.sessionEpoch != committedEpoch) return false;
    int? clearEpoch;
    try {
      final clearFuture = _tokenStore.clearAccessToken(
        expectedEpoch: committedEpoch,
      );
      clearEpoch = _tokenStore.sessionEpoch;
      final cleared = await clearFuture;
      if (!cleared && _tokenStore.sessionEpoch != committedEpoch) {
        return false;
      }
    } catch (_) {
      if (_tokenStore.sessionEpoch == committedEpoch) {
        clearEpoch = _tokenStore.invalidateSessionEpoch();
      }
    }
    final expectedPostCleanupEpoch = clearEpoch ?? committedEpoch;
    if (_tokenStore.sessionEpoch != expectedPostCleanupEpoch) return false;
    if (state.mode == AppMode.authenticated) {
      state = SessionState(
        mode: AppMode.unauthenticated,
        isNetworkOffline: state.isNetworkOffline,
        sessionExpired: false,
      );
    }
    return true;
  }

  Future<bool> setAuthenticated({
    required String userId,
    required String displayName,
    required String email,
    required String accessToken,
    String? refreshToken,
    bool? isNetworkOffline,
    int? expectedEpoch,
  }) async {
    if (expectedEpoch != null && _tokenStore.sessionEpoch != expectedEpoch) {
      return false;
    }
    final targetEpoch = expectedEpoch ?? _tokenStore.invalidateSessionEpoch();
    final nextState = SessionState(
      mode: AppMode.authenticated,
      userId: userId,
      displayName: displayName,
      email: email,
      isNetworkOffline: isNetworkOffline ?? false,
    );
    int? writeEpoch;
    var enteringWrite = false;
    var committed = false;
    try {
      enteringWrite = true;
      final writeFuture = _tokenStore.writeSession(
        accessToken: accessToken,
        refreshToken: refreshToken,
        user: CachedSessionUser(
          userId: userId,
          displayName: displayName,
          email: email,
        ),
        expectedEpoch: targetEpoch,
        onCommitted: () {
          committed = true;
          state = nextState;
        },
      );
      writeEpoch = _tokenStore.sessionEpoch;
      enteringWrite = false;
      final saved = await writeFuture;
      if (!saved) {
        if (!committed &&
            _tokenStore.sessionEpoch == writeEpoch &&
            writeEpoch != targetEpoch) {
          await _cleanupFailedCommit(writeEpoch);
        }
        return false;
      }
      if (!committed) {
        state = nextState;
      }
      return true;
    } catch (_) {
      if (committed) rethrow;
      final expectedCleanupEpoch = enteringWrite
          ? _tokenStore.sessionEpoch
          : (writeEpoch ?? targetEpoch);
      if (_tokenStore.sessionEpoch != expectedCleanupEpoch) {
        return false;
      }
      final cleaned = await _cleanupFailedCommit(expectedCleanupEpoch);
      if (!cleaned) return false;
      rethrow;
    }
  }

  /// Restores an authenticated online session WITHOUT rewriting stored tokens
  /// or advancing [TokenStore.sessionEpoch] (so in-flight same-session refreshes
  /// remain valid).
  Future<bool> restoreAuthenticatedSession({
    required String userId,
    required String displayName,
    required String email,
    required int expectedEpoch,
  }) async {
    if (_tokenStore.sessionEpoch != expectedEpoch) {
      return false;
    }
    final userSaved = await _tokenStore.writeCachedUser(
      CachedSessionUser(
        userId: userId,
        displayName: displayName,
        email: email,
      ),
      expectedEpoch: expectedEpoch,
    );
    if (!userSaved || _tokenStore.sessionEpoch != expectedEpoch) {
      return false;
    }
    state = SessionState(
      mode: AppMode.authenticated,
      userId: userId,
      displayName: displayName,
      email: email,
      isNetworkOffline: false,
      sessionExpired: false,
    );
    return true;
  }

  /// Restores an authenticated offline session from cached identity WITHOUT
  /// overwriting stored tokens (preserving any token pair rotated before going offline).
  bool setOfflineCachedSession({
    required String userId,
    required String displayName,
    required String email,
    required int expectedEpoch,
  }) {
    if (_tokenStore.sessionEpoch != expectedEpoch) {
      return false;
    }
    state = SessionState(
      mode: AppMode.authenticated,
      userId: userId,
      displayName: displayName,
      email: email,
      isNetworkOffline: true,
      sessionExpired: false,
    );
    return true;
  }

  void setNetworkOffline(bool isOffline) {
    state = state.copyWith(isNetworkOffline: isOffline);
  }

  /// Clears JWT and resets to unauthenticated without touching guest_* SQLite.
  /// Returns `false` and makes no change if [expectedEpoch] no longer matches.
  Future<bool> logout({int? expectedEpoch}) async {
    if (expectedEpoch != null && _tokenStore.sessionEpoch != expectedEpoch) {
      return false;
    }
    var clearedCallbackRan = false;
    final clearFuture = _tokenStore.clearAccessToken(
      expectedEpoch: expectedEpoch,
      onCleared: () {
        clearedCallbackRan = true;
        state = SessionState(
          mode: AppMode.unauthenticated,
          isNetworkOffline: state.isNetworkOffline,
          sessionExpired: false,
        );
      },
    );
    final clearEpoch = _tokenStore.sessionEpoch;
    final cleared = await clearFuture;
    if (!cleared) return false;
    if (!clearedCallbackRan) {
      if (_tokenStore.sessionEpoch != clearEpoch) return false;
      state = SessionState(
        mode: AppMode.unauthenticated,
        isNetworkOffline: state.isNetworkOffline,
        sessionExpired: false,
      );
    }
    return true;
  }

  /// Marks the active session as expired due to 401 and clears the stored JWT.
  /// Returns `false` and makes no change if [expectedEpoch] no longer matches.
  Future<bool> expireSession({int? expectedEpoch}) async {
    if (expectedEpoch != null && _tokenStore.sessionEpoch != expectedEpoch) {
      return false;
    }
    var clearedCallbackRan = false;
    final clearFuture = _tokenStore.clearAccessToken(
      expectedEpoch: expectedEpoch,
      onCleared: () {
        clearedCallbackRan = true;
        state = SessionState(
          mode: AppMode.unauthenticated,
          isNetworkOffline: state.isNetworkOffline,
          sessionExpired: true,
        );
      },
    );
    final clearEpoch = _tokenStore.sessionEpoch;
    final cleared = await clearFuture;
    if (!cleared) return false;
    if (!clearedCallbackRan) {
      if (_tokenStore.sessionEpoch != clearEpoch) return false;
      state = SessionState(
        mode: AppMode.unauthenticated,
        isNetworkOffline: state.isNetworkOffline,
        sessionExpired: true,
      );
    }
    return true;
  }
}

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

final sessionProvider =
    StateNotifierProvider<SessionNotifier, SessionState>((ref) {
  return SessionNotifier(ref.watch(tokenStoreProvider));
});
