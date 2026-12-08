import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// Abstract storage for the current user's JWT access token.
abstract class TokenStore {
  Future<String?> readAccessToken();
  Future<void> writeAccessToken(String token);
  Future<void> clearAccessToken();
}

/// Default in-memory token store; DP3 replaces with flutter_secure_storage.
class InMemoryTokenStore implements TokenStore {
  String? _token;

  @override
  Future<String?> readAccessToken() async => _token;

  @override
  Future<void> writeAccessToken(String token) async {
    _token = token;
  }

  @override
  Future<void> clearAccessToken() async {
    _token = null;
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
  }) async {
    await _tokenStore.writeAccessToken(accessToken);
    state = SessionState(
      mode: AppMode.authenticated,
      userId: userId,
      displayName: displayName,
      email: email,
      isNetworkOffline: state.isNetworkOffline,
    );
  }

  void setNetworkOffline(bool isOffline) {
    state = state.copyWith(isNetworkOffline: isOffline);
  }

  /// Clears JWT and resets to unauthenticated without touching guest_* SQLite.
  Future<void> logout() async {
    await _tokenStore.clearAccessToken();
    state = SessionState(
      mode: AppMode.unauthenticated,
      isNetworkOffline: state.isNetworkOffline,
      sessionExpired: false,
    );
  }

  /// Marks the active session as expired due to 401 and clears the stored JWT.
  Future<void> expireSession() async {
    await _tokenStore.clearAccessToken();
    state = SessionState(
      mode: AppMode.unauthenticated,
      isNetworkOffline: state.isNetworkOffline,
      sessionExpired: true,
    );
  }
}

final tokenStoreProvider =
    Provider<TokenStore>((ref) => const SecureTokenStore());

final sessionProvider =
    StateNotifierProvider<SessionNotifier, SessionState>((ref) {
  return SessionNotifier(ref.watch(tokenStoreProvider));
});
