import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/session/session_state.dart';
import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../search_stats/application/search_stats_providers.dart';
import '../data/guest_sync_store.dart';
import '../domain/guest_sync_models.dart';
import 'guest_sync_service.dart';

final guestSyncStoreProvider = Provider<GuestSyncStore>((ref) {
  if (kIsWeb) {
    return InMemoryGuestSyncStore();
  }
  return SqliteGuestSyncStore(ref.watch(exmaLocalDbProvider));
});

final guestSyncServiceProvider = Provider<GuestSyncService>((ref) {
  final guestRepo = kIsWeb
      ? ref.watch(webGuestBillRepositoryProvider)
      : ref.watch(guestBillRepositoryProvider);
  return GuestSyncService(
    guestBillRepository: guestRepo,
    syncStore: ref.watch(guestSyncStoreProvider),
  );
});

class GuestSyncUiState {
  final bool isChecking;
  final bool isSyncing;
  final bool promptVisible;
  final int processedCount;
  final int totalCount;
  final GuestSyncPlan? plan;
  final GuestSyncResult? lastResult;
  final String? errorMessage;

  const GuestSyncUiState({
    this.isChecking = false,
    this.isSyncing = false,
    this.promptVisible = false,
    this.processedCount = 0,
    this.totalCount = 0,
    this.plan,
    this.lastResult,
    this.errorMessage,
  });

  GuestSyncUiState copyWith({
    bool? isChecking,
    bool? isSyncing,
    bool? promptVisible,
    int? processedCount,
    int? totalCount,
    GuestSyncPlan? plan,
    bool clearPlan = false,
    GuestSyncResult? lastResult,
    bool clearResult = false,
    String? errorMessage,
    bool clearError = false,
  }) =>
      GuestSyncUiState(
        isChecking: isChecking ?? this.isChecking,
        isSyncing: isSyncing ?? this.isSyncing,
        promptVisible: promptVisible ?? this.promptVisible,
        processedCount: processedCount ?? this.processedCount,
        totalCount: totalCount ?? this.totalCount,
        plan: clearPlan ? null : (plan ?? this.plan),
        lastResult: clearResult ? null : (lastResult ?? this.lastResult),
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

final guestSyncControllerProvider =
    StateNotifierProvider<GuestSyncController, GuestSyncUiState>(
  (ref) => GuestSyncController(ref),
);

/// Coordinates the one-time post-login guest `PERSONAL` sync prompt and runs
/// resumable exports guarded by session epoch and target user ID (`DP15C`).
class GuestSyncController extends StateNotifier<GuestSyncUiState> {
  final Ref _ref;
  int _opId = 0;

  GuestSyncController(this._ref) : super(const GuestSyncUiState()) {
    _ref.listen<SessionState>(sessionProvider, (prev, next) {
      if (prev?.mode != next.mode || prev?.userId != next.userId) {
        ++_opId;
        state = const GuestSyncUiState();
      }
    });
  }

  bool _isSameAuthenticatedSession(String userId, int epochAtStart) {
    final session = _ref.read(sessionProvider);
    final currentEpoch = _ref.read(tokenStoreProvider).sessionEpoch;
    return session.isAuthenticated &&
        session.userId == userId &&
        currentEpoch == epochAtStart;
  }

  void _invalidateAccountBillViews() {
    _ref.invalidate(billListProvider);
    _ref.invalidate(unfilteredBillListProvider);
    _ref.invalidate(searchStatsVaultBillsProvider);
    _ref.invalidate(monthlyStatsProvider);
    _ref.invalidate(itemSearchResultsProvider);
    _ref.invalidate(priceHistoryProvider);
  }

  Future<GuestSyncPlan?> checkForPostLoginPrompt({
    bool forcePrompt = false,
  }) async {
    if (state.isSyncing ||
        (!forcePrompt && (state.isChecking || state.promptVisible))) {
      return state.plan;
    }
    final demo = _ref.read(demoModeProvider);
    final session = _ref.read(sessionProvider);
    final userId = session.userId;
    if (demo ||
        !session.isAuthenticated ||
        userId == null ||
        userId.isEmpty ||
        (!forcePrompt && session.isNetworkOffline)) {
      return null;
    }

    final opId = ++_opId;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;
    state = state.copyWith(isChecking: true, clearError: true);
    try {
      final plan =
          await _ref.read(guestSyncServiceProvider).inspectForUser(userId);
      if (!mounted ||
          _opId != opId ||
          !_isSameAuthenticatedSession(userId, epochAtStart)) {
        return null;
      }
      state = state.copyWith(
        isChecking: false,
        plan: plan,
        promptVisible:
            plan.shouldAutoPrompt || (forcePrompt && plan.hasPendingPersonal),
      );
      return plan;
    } catch (_) {
      if (!mounted ||
          _opId != opId ||
          !_isSameAuthenticatedSession(userId, epochAtStart)) {
        return null;
      }
      state = state.copyWith(
        isChecking: false,
        errorMessage: 'Không thể kiểm tra hóa đơn khách trên thiết bị.',
      );
      return null;
    }
  }

  Future<GuestSyncResult?> syncNow() async {
    if (state.isSyncing) return null;
    final demo = _ref.read(demoModeProvider);
    final session = _ref.read(sessionProvider);
    final userId = session.userId;
    if (demo || !session.isAuthenticated || userId == null || userId.isEmpty) {
      return null;
    }

    final opId = ++_opId;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;
    final remoteRepo = _ref.read(remoteBillRepositoryProvider);
    final service = _ref.read(guestSyncServiceProvider);
    final initialTotal = state.plan?.pendingPersonalBills.length ?? 0;

    state = state.copyWith(
      isChecking: false,
      isSyncing: true,
      promptVisible: true,
      processedCount: 0,
      totalCount: initialTotal,
      clearError: true,
      clearResult: true,
    );

    try {
      final result = await service.syncPendingPersonalBills(
        targetUserId: userId,
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () =>
            mounted && _isSameAuthenticatedSession(userId, epochAtStart),
        onProgress: (processed, total) {
          if (!mounted ||
              _opId != opId ||
              !_isSameAuthenticatedSession(userId, epochAtStart)) {
            return;
          }
          state = state.copyWith(
            processedCount: processed,
            totalCount: total,
          );
        },
      );

      if (!mounted ||
          _opId != opId ||
          !_isSameAuthenticatedSession(userId, epochAtStart)) {
        return result;
      }

      if (result.syncedCount > 0) {
        _invalidateAccountBillViews();
      }

      final refreshedPlan = await service.inspectForUser(userId);
      if (!mounted ||
          _opId != opId ||
          !_isSameAuthenticatedSession(userId, epochAtStart)) {
        return result;
      }

      state = state.copyWith(
        isSyncing: false,
        plan: refreshedPlan,
        lastResult: result,
        errorMessage: result.errorMessage,
        clearError: result.errorMessage == null,
      );
      return result;
    } catch (_) {
      if (!mounted ||
          _opId != opId ||
          !_isSameAuthenticatedSession(userId, epochAtStart)) {
        return null;
      }
      state = state.copyWith(
        isSyncing: false,
        errorMessage: 'Không thể đồng bộ hóa đơn khách lúc này. Vui lòng thử lại.',
      );
      return null;
    } finally {
      if (mounted && _opId == opId && state.isSyncing) {
        state = state.copyWith(isSyncing: false);
      }
    }
  }

  Future<void> declinePrompt() async {
    if (state.isSyncing) return;
    final session = _ref.read(sessionProvider);
    final userId = session.userId;
    if (!session.isAuthenticated || userId == null || userId.isEmpty) {
      state = state.copyWith(promptVisible: false);
      return;
    }
    final opId = ++_opId;
    final epochAtStart = _ref.read(tokenStoreProvider).sessionEpoch;
    await _ref.read(guestSyncServiceProvider).declineForUser(userId);
    if (!mounted ||
        _opId != opId ||
        !_isSameAuthenticatedSession(userId, epochAtStart)) {
      return;
    }
    final currentPlan = state.plan;
    state = state.copyWith(
      isChecking: false,
      promptVisible: false,
      plan: currentPlan == null
          ? null
          : GuestSyncPlan(
              targetUserId: currentPlan.targetUserId,
              pendingPersonalBills: currentPlan.pendingPersonalBills,
              alreadySyncedPersonalCount:
                  currentPlan.alreadySyncedPersonalCount,
              localDirectBillCount: currentPlan.localDirectBillCount,
              promptDecision: GuestSyncPromptDecision.declined,
            ),
    );
  }

  void dismissPrompt() {
    if (state.isSyncing) return;
    state = state.copyWith(promptVisible: false);
  }
}
