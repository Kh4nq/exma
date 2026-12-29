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
  void invalidateSessionEpoch();

  Future<String?> readAccessToken();
  Future<void> writeAccessToken(String token);
  Future<String?> readRefreshToken();
  Future<void> writeRefreshToken(String token);

  /// Atomically stores a new access/refresh pair.
  ///
  /// When [expectedEpoch] is provided (token refresh), the write is skipped and
  /// returns `false` if the active session changed while the refresh was in flight.
  Future<bool> writeTokenPair({
    required String accessToken,
    required String refreshToken,
    int? expectedEpoch,
  });

  /// Returns a persistent device UUID preserved across logout/session expiry.
  Future<String> readOrCreateDeviceId();

  Future<void> clearAccessToken();
  Future<CachedSessionUser?> readCachedUser();
  Future<void> writeCachedUser(CachedSessionUser user);
  Future<void> clearCachedUser();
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
  void invalidateSessionEpoch() {
    _sessionEpoch++;
  }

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
    required String refreshToken,
    int? expectedEpoch,
  }) async {
    if (expectedEpoch != null) {
      if (_sessionEpoch != expectedEpoch) return false;
      _token = accessToken;
      _refreshToken = refreshToken;
      return true;
    }
    _sessionEpoch++;
    _token = accessToken;
    _refreshToken = refreshToken;
    return true;
  }

  @override
  Future<String> readOrCreateDeviceId() async => _deviceId ??= _uuid.v4();

  @override
  Future<void> clearAccessToken() async {
    _sessionEpoch++;
    _token = null;
    _refreshToken = null;
    _cachedUser = null;
  }

  @override
  Future<CachedSessionUser?> readCachedUser() async => _cachedUser;

  @override
  Future<void> writeCachedUser(CachedSessionUser user) async {
    _cachedUser = user;
  }

  @override
  Future<void> clearCachedUser() async {
    _cachedUser = null;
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

  Future<void> setAuthenticated({
    required String userId,
    required String displayName,
    required String email,
    required String accessToken,
    String? refreshToken,
    bool? isNetworkOffline,
  }) async {
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _tokenStore.writeTokenPair(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    } else {
      await _tokenStore.writeAccessToken(accessToken);
    }
    await _tokenStore.writeCachedUser(
      CachedSessionUser(
        userId: userId,
        displayName: displayName,
        email: email,
      ),
    );
    state = SessionState(
      mode: AppMode.authenticated,
      userId: userId,
      displayName: displayName,
      email: email,
      isNetworkOffline: isNetworkOffline ?? false,
    );
  }

  void setNetworkOffline(bool isOffline) {
    state = state.copyWith(isNetworkOffline: isOffline);
  }

  /// Clears JWT and resets to unauthenticated without touching guest_* SQLite.
  Future<void> logout() async {
    await _tokenStore.clearAccessToken();
    await _tokenStore.clearCachedUser();
    state = SessionState(
      mode: AppMode.unauthenticated,
      isNetworkOffline: state.isNetworkOffline,
      sessionExpired: false,
    );
  }

  /// Marks the active session as expired due to 401 and clears the stored JWT.
  Future<void> expireSession() async {
    await _tokenStore.clearAccessToken();
    await _tokenStore.clearCachedUser();
    state = SessionState(
      mode: AppMode.unauthenticated,
      isNetworkOffline: state.isNetworkOffline,
      sessionExpired: true,
    );
  }
}

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

final sessionProvider =
    StateNotifierProvider<SessionNotifier, SessionState>((ref) {
  return SessionNotifier(ref.watch(tokenStoreProvider));
});
