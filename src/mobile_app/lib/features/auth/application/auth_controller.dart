import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/session/session_state.dart';
import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../groups/application/group_providers.dart';
import '../../notifications/application/notification_controller.dart';
import '../../search_stats/application/search_stats_providers.dart';
import '../../settlement/application/settlement_providers.dart';
import '../data/mock_auth_repository.dart';
import '../data/remote_auth_repository.dart';
import '../domain/auth_models.dart';
import '../domain/auth_repository.dart';

/// UI state for authentication, OTP verification, and session expiry notices.
class AuthState {
  final bool isLoading;
  final OtpChallengeDto? pendingChallenge;
  final String? errorMessage;
  final String? errorCode;
  final Map<String, String> fieldErrors;
  final bool sessionExpiredNotice;

  const AuthState({
    this.isLoading = false,
    this.pendingChallenge,
    this.errorMessage,
    this.errorCode,
    this.fieldErrors = const {},
    this.sessionExpiredNotice = false,
  });

  AuthState copyWith({
    bool? isLoading,
    OtpChallengeDto? pendingChallenge,
    bool clearChallenge = false,
    String? errorMessage,
    bool clearError = false,
    String? errorCode,
    Map<String, String>? fieldErrors,
    bool? sessionExpiredNotice,
  }) =>
      AuthState(
        isLoading: isLoading ?? this.isLoading,
        pendingChallenge:
            clearChallenge ? null : (pendingChallenge ?? this.pendingChallenge),
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        errorCode: clearError ? null : (errorCode ?? this.errorCode),
        fieldErrors: clearError ? const {} : (fieldErrors ?? this.fieldErrors),
        sessionExpiredNotice:
            sessionExpiredNotice ?? this.sessionExpiredNotice,
      );
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return MockAuthRepository();
  }
  return RemoteAuthRepository(ref.watch(apiClientProvider));
});

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) => AuthController(ref));

/// Orchestrates registration, login, 6-digit OTP verification, session restore,
/// guest mode entry, and isolated logout (HD04 §1 & HD02 §3).
class AuthController extends StateNotifier<AuthState> {
  final Ref _ref;
  int _authOpId = 0;
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _otpPattern = RegExp(r'^\d{6}$');

  AuthController(this._ref) : super(const AuthState()) {
    if (_ref.read(sessionProvider).sessionExpired) {
      state = state.copyWith(
        sessionExpiredNotice: true,
        errorCode: 'UNAUTHORIZED',
        errorMessage: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
      );
    }
    _ref.listen<SessionState>(sessionProvider, (prev, next) {
      if (next.sessionExpired && !(prev?.sessionExpired ?? false)) {
        ++_authOpId;
        _resetAccountUiState();
        state = state.copyWith(
          isLoading: false,
          clearChallenge: true,
          sessionExpiredNotice: true,
          errorCode: 'UNAUTHORIZED',
          errorMessage: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      }
    });
  }

  void _resetAccountUiState() {
    _ref.read(notificationControllerProvider.notifier).reset();
    _ref.read(addedParticipantsProvider.notifier).clear();
    _invalidateAccountState();
  }

  void _invalidateAccountState() {
    _ref.invalidate(billFilterProvider);
    _ref.invalidate(itemSearchQueryProvider);
    _ref.invalidate(selectedStatsMonthProvider);
    _ref.invalidate(searchStatsVaultBillsProvider);
    _ref.invalidate(monthlyStatsProvider);
    _ref.invalidate(billListProvider);
    _ref.invalidate(unfilteredBillListProvider);
    _ref.invalidate(billTrashListProvider);
    _ref.invalidate(billDetailProvider);
    _ref.invalidate(groupsListProvider);
    _ref.invalidate(incomingInvitationsProvider);
    _ref.invalidate(myPersonalDebtsProvider);
    _ref.invalidate(debtsSummaryProvider);
    _ref.invalidate(settlementAllBillsProvider);
    _ref.invalidate(myPaymentProfileProvider);
  }

  AuthRepository get _repo => _ref.read(authRepositoryProvider);
  SessionNotifier get _session => _ref.read(sessionProvider.notifier);

  Future<String> _resolveDeviceId() =>
      _ref.read(tokenStoreProvider).readOrCreateDeviceId();

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  /// Registers a new account and opens a 6-digit email OTP challenge.
  Future<bool> register({
    required String displayName,
    required String email,
    required String password,
    String? confirmPassword,
  }) async {
    final trimmedName = displayName.trim();
    final trimmedEmail = email.trim();
    if (trimmedName.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Vui lòng nhập tên hiển thị.',
        errorCode: 'VALIDATION_ERROR',
      );
      return false;
    }
    if (!_emailPattern.hasMatch(trimmedEmail)) {
      state = state.copyWith(
        errorMessage: 'Email không hợp lệ.',
        errorCode: 'VALIDATION_ERROR',
      );
      return false;
    }
    if (password.length < 8) {
      state = state.copyWith(
        errorMessage: 'Mật khẩu phải có ít nhất 8 ký tự.',
        errorCode: 'VALIDATION_ERROR',
      );
      return false;
    }
    if (confirmPassword != null && confirmPassword != password) {
      state = state.copyWith(
        errorMessage: 'Mật khẩu xác nhận không khớp.',
        errorCode: 'VALIDATION_ERROR',
      );
      return false;
    }

    final tokenStore = _ref.read(tokenStoreProvider);
    final opId = ++_authOpId;
    final epochAtStart = tokenStore.sessionEpoch;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      sessionExpiredNotice: false,
    );
    try {
      final challenge = await _repo.register(
        displayName: trimmedName,
        email: trimmedEmail,
        password: password,
      );
      if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
        return false;
      }
      state = state.copyWith(isLoading: false, pendingChallenge: challenge);
      return true;
    } catch (e) {
      if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
        return false;
      }
      _setError(e);
      return false;
    } finally {
      if (_authOpId == opId && state.isLoading) {
        state = state.copyWith(isLoading: false);
      }
    }
  }

  Future<bool> _commitAuthenticatedSession({
    required AuthSessionDto session,
    required int opId,
    required int pendingEpoch,
  }) async {
    final prevWasAuthenticated = _ref.read(sessionProvider).isAuthenticated;
    final bool ok;
    try {
      ok = await _session.setAuthenticated(
        userId: session.user.id,
        displayName: session.user.displayName,
        email: session.user.email,
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
        expectedEpoch: pendingEpoch,
      );
    } catch (e) {
      if (_authOpId != opId) return false;
      if (prevWasAuthenticated && !_ref.read(sessionProvider).isAuthenticated) {
        _resetAccountUiState();
      }
      _setError(e);
      return false;
    }
    if (!ok || _authOpId != opId) return false;
    _resetAccountUiState();
    state = state.copyWith(
      isLoading: false,
      clearChallenge: true,
      clearError: true,
    );
    return true;
  }

  /// Starts login with persistent `device_id`.
  /// - Trusted device (`otpRequired == false`): enters authenticated session directly.
  /// - New/revoked device (`otpRequired == true`): opens a 6-digit email OTP challenge.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (!_emailPattern.hasMatch(trimmedEmail) || password.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Vui lòng nhập email và mật khẩu hợp lệ.',
        errorCode: 'VALIDATION_ERROR',
      );
      return false;
    }

    final tokenStore = _ref.read(tokenStoreProvider);
    final opId = ++_authOpId;
    final pendingEpoch = tokenStore.invalidateSessionEpoch();
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      sessionExpiredNotice: false,
    );
    try {
      final deviceId = await _resolveDeviceId();
      if (_authOpId != opId || tokenStore.sessionEpoch != pendingEpoch) {
        return false;
      }
      final result = await _repo.login(
        email: trimmedEmail,
        password: password,
        deviceId: deviceId,
      );
      if (_authOpId != opId || tokenStore.sessionEpoch != pendingEpoch) {
        return false;
      }
      if (!result.otpRequired && result.session != null) {
        return await _commitAuthenticatedSession(
          session: result.session!,
          opId: opId,
          pendingEpoch: pendingEpoch,
        );
      }
      if (result.challenge != null) {
        tokenStore.invalidateSessionEpoch();
        state = state.copyWith(
          isLoading: false,
          pendingChallenge: result.challenge,
        );
        return true;
      }
      state = state.copyWith(
        isLoading: false,
        errorCode: 'INVALID_RESPONSE',
        errorMessage: 'Phản hồi đăng nhập từ máy chủ không hợp lệ.',
      );
      return false;
    } catch (e) {
      if (_authOpId != opId || tokenStore.sessionEpoch != pendingEpoch) {
        return false;
      }
      _setError(e);
      return false;
    } finally {
      if (_authOpId == opId && state.isLoading) {
        state = state.copyWith(isLoading: false);
      }
    }
  }

  /// Verifies the 6-digit OTP code; only grants authenticated session on success.
  Future<bool> verifyOtp(String code) async {
    final challenge = state.pendingChallenge;
    if (challenge == null) {
      state = state.copyWith(
        errorMessage: 'Không tìm thấy phiên xác minh OTP. Vui lòng thử lại.',
        errorCode: 'OTP_EXPIRED',
      );
      return false;
    }
    final trimmedCode = code.trim();
    if (!_otpPattern.hasMatch(trimmedCode)) {
      state = state.copyWith(
        errorMessage: 'Mã xác minh phải gồm đúng 6 chữ số.',
        errorCode: 'OTP_INVALID',
      );
      return false;
    }

    final tokenStore = _ref.read(tokenStoreProvider);
    final opId = ++_authOpId;
    final pendingEpoch = tokenStore.invalidateSessionEpoch();
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final deviceId = await _resolveDeviceId();
      if (_authOpId != opId || tokenStore.sessionEpoch != pendingEpoch) {
        return false;
      }
      final session = await _repo.verifyOtp(
        challengeId: challenge.challengeId,
        purpose: challenge.purpose,
        code: trimmedCode,
        deviceId: deviceId,
      );
      if (_authOpId != opId || tokenStore.sessionEpoch != pendingEpoch) {
        return false;
      }
      return await _commitAuthenticatedSession(
        session: session,
        opId: opId,
        pendingEpoch: pendingEpoch,
      );
    } catch (e) {
      if (_authOpId != opId || tokenStore.sessionEpoch != pendingEpoch) {
        return false;
      }
      _setError(e);
      return false;
    } finally {
      if (_authOpId == opId && state.isLoading) {
        state = state.copyWith(isLoading: false);
      }
    }
  }

  /// Requests a fresh OTP challenge and invalidates the previous code.
  Future<bool> resendOtp() async {
    final challenge = state.pendingChallenge;
    if (challenge == null) return false;

    final tokenStore = _ref.read(tokenStoreProvider);
    final opId = ++_authOpId;
    final epochAtStart = tokenStore.sessionEpoch;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final refreshed = await _repo.resendOtp(challengeId: challenge.challengeId);
      if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
        return false;
      }
      state = state.copyWith(isLoading: false, pendingChallenge: refreshed);
      return true;
    } catch (e) {
      if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
        return false;
      }
      _setError(e);
      return false;
    } finally {
      if (_authOpId == opId && state.isLoading) {
        state = state.copyWith(isLoading: false);
      }
    }
  }

  /// Restores an existing JWT session on startup; falls back to cached user
  /// identity in offline mode (HT-02) while clearing expired 401 tokens.
  Future<bool> restoreSession() async {
    final tokenStore = _ref.read(tokenStoreProvider);
    final opId = ++_authOpId;
    final epochAtStart = tokenStore.sessionEpoch;
    final String? token;
    try {
      token = await tokenStore.readAccessToken();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
    if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
      return false;
    }
    if (token == null || token.isEmpty) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.getCurrentUser();
      if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
        return false;
      }
      // Verify a valid access token is still present without rewriting rotated tokens.
      final latestAccess = await tokenStore.readAccessToken();
      if (_authOpId != opId ||
          tokenStore.sessionEpoch != epochAtStart ||
          latestAccess == null ||
          latestAccess.isEmpty) {
        return false;
      }
      final ok = await _session.restoreAuthenticatedSession(
        userId: user.id,
        displayName: user.displayName,
        email: user.email,
        expectedEpoch: epochAtStart,
      );
      if (!ok || _authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
        return false;
      }
      state = state.copyWith(isLoading: false, sessionExpiredNotice: false);
      return true;
    } on ApiError catch (e) {
      if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
        return false;
      }
      if (e.statusCode == 401 ||
          e.code == 'TOKEN_EXPIRED' ||
          e.code == 'UNAUTHORIZED') {
        int? clearEpoch;
        try {
          final logoutFuture = _session.logout(expectedEpoch: epochAtStart);
          clearEpoch = tokenStore.sessionEpoch;
          final loggedOut = await logoutFuture;
          if (!loggedOut ||
              _authOpId != opId ||
              tokenStore.sessionEpoch != clearEpoch) {
            return false;
          }
        } catch (_) {
          final expectedAfterCatch = clearEpoch ?? epochAtStart;
          if (_authOpId != opId ||
              tokenStore.sessionEpoch != expectedAfterCatch) {
            return false;
          }
        }
        state = state.copyWith(
          isLoading: false,
          sessionExpiredNotice: true,
          errorCode: e.code,
          errorMessage: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
        return false;
      }
      if (e.code == 'NETWORK_ERROR' || e.code == 'OFFLINE') {
        try {
          final restoredOffline = await _tryRestoreOfflineCachedSession(
            tokenStore: tokenStore,
            epochAtStart: epochAtStart,
            opId: opId,
          );
          if (restoredOffline) return true;
        } catch (_) {}
        if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
          return false;
        }
      }
      _setError(e);
      return false;
    } on NetworkUncertainException catch (e) {
      if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
        return false;
      }
      try {
        final restoredOffline = await _tryRestoreOfflineCachedSession(
          tokenStore: tokenStore,
          epochAtStart: epochAtStart,
          opId: opId,
        );
        if (restoredOffline) return true;
      } catch (_) {}
      if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
        return false;
      }
      _setError(e);
      return false;
    } catch (e) {
      if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
        return false;
      }
      _setError(e);
      return false;
    } finally {
      if (_authOpId == opId && state.isLoading) {
        state = state.copyWith(isLoading: false);
      }
    }
  }

  Future<bool> _tryRestoreOfflineCachedSession({
    required TokenStore tokenStore,
    required int epochAtStart,
    required int opId,
  }) async {
    if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
      return false;
    }
    CachedSessionUser? cachedUser;
    try {
      cachedUser = await tokenStore.readCachedUser();
    } on MissingPluginException {
      cachedUser = null;
    } on PlatformException {
      cachedUser = null;
    }
    if (_authOpId != opId || tokenStore.sessionEpoch != epochAtStart) {
      return false;
    }
    if (cachedUser == null || cachedUser.userId.isEmpty) return false;
    // Keep whatever latest rotated token pair is already in TokenStore.
    final applied = _session.setOfflineCachedSession(
      userId: cachedUser.userId,
      displayName: cachedUser.displayName,
      email: cachedUser.email,
      expectedEpoch: epochAtStart,
    );
    if (!applied) return false;
    state = state.copyWith(
      isLoading: false,
      clearError: true,
      sessionExpiredNotice: false,
    );
    return true;
  }

  /// Switches the active demo member (`An`, `Bình`, `Chi`, `Mai`) in
  /// `EXMA_DEMO_MOCK=true` mode while invalidating cached account projections.
  Future<void> switchDemoUser({
    required String userId,
    required String displayName,
    required String email,
  }) async {
    if (!_ref.read(demoModeProvider)) return;
    final opId = ++_authOpId;
    _resetAccountUiState();
    await _session.setAuthenticated(
      userId: userId,
      displayName: displayName,
      email: email,
      accessToken: 'demo-token-$userId',
    );
    if (_authOpId != opId) return;
    state = const AuthState();
    await _ref.read(notificationControllerProvider.notifier).loadNotifications();
  }

  /// Enters offline Guest mode (`guest:local`) without touching server state.
  void continueAsGuest() {
    ++_authOpId;
    _ref.read(tokenStoreProvider).invalidateSessionEpoch();
    state = const AuthState();
    _resetAccountUiState();
    _session.enterGuestMode();
  }

  /// Logs out of the account, clears JWT, and invalidates account providers
  /// without touching `guest_*` local data (HD02 §3 & HD04 §1.2).
  Future<void> logout() async {
    final tokenStore = _ref.read(tokenStoreProvider);
    final prevUserId = _ref.read(sessionProvider).userId;
    final opId = ++_authOpId;
    // Invalidate any in-flight refresh immediately while keeping tokens readable for /auth/logout.
    final logoutEpoch = tokenStore.invalidateSessionEpoch();
    int? postLogoutEpoch;
    var loggedOutThisSession = false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      if (_authOpId == opId && tokenStore.sessionEpoch == logoutEpoch) {
        try {
          await _ref
              .read(notificationControllerProvider.notifier)
              .clearFcmToken();
        } catch (_) {
          // Best-effort FCM unregister before clearing JWT.
        }
      }
      if (_authOpId == opId && tokenStore.sessionEpoch == logoutEpoch) {
        String? currentRefreshToken;
        try {
          currentRefreshToken = await tokenStore.readRefreshToken();
        } catch (_) {
          currentRefreshToken = null;
        }
        if (_authOpId == opId && tokenStore.sessionEpoch == logoutEpoch) {
          try {
            await _repo.logout(refreshToken: currentRefreshToken);
          } catch (_) {
            // Always clear local session even if token store or network throws.
          }
        }
      }
      if (_authOpId == opId && tokenStore.sessionEpoch == logoutEpoch) {
        try {
          final logoutFuture = _session.logout(expectedEpoch: logoutEpoch);
          postLogoutEpoch = tokenStore.sessionEpoch;
          loggedOutThisSession = await logoutFuture;
        } catch (_) {}
      }
      if (loggedOutThisSession &&
          _authOpId == opId &&
          postLogoutEpoch != null &&
          tokenStore.sessionEpoch == postLogoutEpoch) {
        _resetAccountUiState();
      }
      if (loggedOutThisSession &&
          prevUserId != null &&
          prevUserId.isNotEmpty &&
          _ref.read(sessionProvider).userId != prevUserId) {
        try {
          await _ref.read(accountReadCacheProvider).clearForUser(prevUserId);
        } catch (_) {
          // Non-fatal if local SQLite is unavailable (e.g. widget tests without sqflite).
        }
      }
    } finally {
      if (loggedOutThisSession) {
        if (_authOpId == opId &&
            postLogoutEpoch != null &&
            tokenStore.sessionEpoch == postLogoutEpoch) {
          state = const AuthState();
        }
      } else if (_authOpId == opId && state.isLoading) {
        state = state.copyWith(isLoading: false);
      }
    }
  }

  void _setError(Object error) {
    if (error is ApiError) {
      state = state.copyWith(
        isLoading: false,
        errorCode: error.code,
        errorMessage: _friendlyErrorMessage(error),
        fieldErrors: error.fieldErrors,
      );
      return;
    }
    if (error is NetworkUncertainException) {
      state = state.copyWith(
        isLoading: false,
        errorCode: 'NETWORK_UNCERTAIN',
        errorMessage: error.message,
      );
      return;
    }
    state = state.copyWith(
      isLoading: false,
      errorCode: 'UNKNOWN_ERROR',
      errorMessage: 'Đã xảy ra lỗi không xác định. Vui lòng thử lại.',
    );
  }

  String _friendlyErrorMessage(ApiError error) {
    switch (error.code) {
      case 'OTP_INVALID':
        return 'Mã xác minh 6 số không đúng. Vui lòng kiểm tra lại.';
      case 'OTP_EXPIRED':
        return 'Mã xác minh đã hết hạn. Vui lòng gửi lại mã mới.';
      case 'OTP_MAX_ATTEMPTS':
        return 'Bạn đã nhập sai quá số lần cho phép. Vui lòng yêu cầu mã mới.';
      case 'RATE_LIMITED':
        return 'Vui lòng chờ hết thời gian đếm ngược trước khi gửi lại mã.';
      case 'EMAIL_DELIVERY_FAILED':
        return 'Không thể gửi mã xác minh qua email lúc này. Bạn có thể bấm gửi lại ngay.';
      case 'INVALID_CREDENTIALS':
        return 'Email hoặc mật khẩu không đúng.';
      case 'EMAIL_ALREADY_EXISTS':
        return 'Email này đã được đăng ký.';
      case 'NETWORK_ERROR':
      case 'OFFLINE':
        return 'Không kết nối được tới máy chủ. Hãy kiểm tra mạng hoặc bật máy chủ Backend (cổng 8000) rồi thử lại, hoặc dùng Chế độ Khách ở màn Đăng nhập.';
      default:
        return error.message;
    }
  }
}
