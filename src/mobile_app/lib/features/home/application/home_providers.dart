import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/storage/exma_local_db.dart';
import '../../../core/storage/storage_providers.dart';
import '../../../shared/data_envelope.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/data/remote_bill_repository.dart';
import '../../bills/domain/bill_models.dart';
import '../../settlement/application/settlement_providers.dart';
import '../../settlement/domain/settlement_models.dart';
import '../domain/counterparty_debt.dart';
import '../domain/pair_debt.dart';

// Order concurrent reads by dispatch time. Only server responses establish
// access or revoke it. An offline retry cannot overrule a pending denial.
class _PairReads {
  int active = 0;
  int issued = 0;
  int resolved = 0;
  int revokedAt = 0;
  ApiError? denial;

  void ensureNotRevoked(int sequence) {
    if (sequence < revokedAt) throw denial!;
  }
}

/// Remote repository for `GET /api/v1/debts/counterparties` (`BE13` / `DP13`),
/// backed by user-isolated [AccountReadCacheStore] offline reads.
class RemoteCounterpartyDebtRepository {
  static const _cacheEntityType = 'DEBT_COUNTERPARTIES';
  static const _cacheEntityId = 'ALL';

  final ApiClient _client;
  final AccountReadCacheStore? _cacheStore;
  final String? _userId;

  const RemoteCounterpartyDebtRepository(
    this._client, {
    AccountReadCacheStore? cacheStore,
    String? userId,
  })  : _cacheStore = cacheStore,
        _userId = userId;

  bool get _canUseCache =>
      _cacheStore != null && _userId != null && _userId.isNotEmpty;

  bool _isOfflineError(Object error) {
    if (error is SocketException) return true;
    if (error is NetworkUncertainException) return true;
    if (error is ApiError) {
      return error.code == 'NETWORK_ERROR' || error.code == 'OFFLINE';
    }
    return false;
  }

  // Repository instances can change while a refresh is pending. Share the
  // in-flight reads for each ledger across instances using the same store.
  static final _pairRequests = Expando<Map<(String, String), _PairReads>>();

  // Cache only the first page, so a refresh never mixes different snapshots.
  Future<DataEnvelope<PairDebt>> pair(String peer, {int offset = 0}) async {
    const type = 'PAIR_DEBT';
    final requests = _pairRequests[_cacheStore ?? this] ??= {};
    final key = (_userId ?? '', peer);
    final reads = requests.putIfAbsent(key, _PairReads.new);
    final sequence = ++reads.issued;
    reads.active++;
    bool current() => sequence > reads.resolved;

    PairDebt decode(Map<String, dynamic> json) {
      final result = PairDebt.fromJson(json);
      if (result.userId != peer ||
          result.offset != offset ||
          (result.hasMore && result.bills.isEmpty)) {
        throw const FormatException('Invalid pair debt page');
      }
      return result;
    }

    try {
      final response = await _client.get(
          '/debts/counterparties/${Uri.encodeComponent(peer)}',
          queryParameters: {'limit': 20, 'offset': offset});
      reads.ensureNotRevoked(sequence);
      final page = decode(response.data);
      if (current() && offset == 0) {
        reads.resolved = sequence;
        if (!_canUseCache)
          return DataEnvelope(data: page, fetchedAt: response.serverTime);
        try {
          await _cacheStore!.put(
              userId: _userId!,
              entityType: type,
              entityId: peer,
              payload: response.data,
              version: 1,
              fetchedAt: response.serverTime);
        } catch (_) {}
      }
      // A newer denial may arrive while SQLite is writing the page.
      reads.ensureNotRevoked(sequence);
      return DataEnvelope(data: page, fetchedAt: response.serverTime);
    } catch (e) {
      if (current()) {
        if (e is ApiError && (e.statusCode == 403 || e.statusCode == 404)) {
          reads.resolved = sequence;
          reads.revokedAt = sequence;
          reads.denial = e;
          if (!_canUseCache) rethrow;
          try {
            await _cacheStore!
                .delete(userId: _userId!, entityType: type, entityId: peer);
          } catch (_) {}
        } else if (_canUseCache && offset == 0 && _isOfflineError(e)) {
          try {
            final row = await _cacheStore!
                .get(userId: _userId!, entityType: type, entityId: peer);
            if (current() && row != null)
              return DataEnvelope(
                  data: decode(row['payload'] as Map<String, dynamic>),
                  isFromStaleCache: true,
                  fetchedAt: row['fetched_at'] as DateTime?);
          } catch (_) {}
        }
      }
      rethrow;
    } finally {
      if (--reads.active == 0) requests.remove(key);
    }
  }

  Future<DataEnvelope<List<CounterpartyDebtDto>>> listCounterparties() async {
    try {
      final res = await _client.get('/debts/counterparties');
      final rawItems = (res.data['items'] as List?) ?? const [];
      final items = rawItems
          .whereType<Map>()
          .map(
            (item) => CounterpartyDebtDto.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((item) => item.userId.isNotEmpty)
          .toList();

      if (_canUseCache) {
        try {
          await _cacheStore!.put(
            userId: _userId!,
            entityType: _cacheEntityType,
            entityId: _cacheEntityId,
            payload: {
              'items': [for (final item in items) item.toJson()]
            },
            version: 1,
            fetchedAt: res.serverTime,
          );
        } catch (_) {}
      }
      return DataEnvelope(data: items, fetchedAt: res.serverTime);
    } on ApiError catch (e) {
      if (_canUseCache && (e.statusCode == 403 || e.statusCode == 404)) {
        try {
          await _cacheStore!.delete(
            userId: _userId!,
            entityType: _cacheEntityType,
            entityId: _cacheEntityId,
          );
        } catch (_) {}
      }
      if (_canUseCache && _isOfflineError(e)) {
        final cached = await _readCached();
        if (cached != null) return cached;
      }
      rethrow;
    } catch (error) {
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCached();
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<DataEnvelope<List<CounterpartyDebtDto>>?> _readCached() async {
    try {
      final cached = await _cacheStore!.get(
        userId: _userId!,
        entityType: _cacheEntityType,
        entityId: _cacheEntityId,
      );
      if (cached == null) return null;
      final payload = cached['payload'] as Map<String, dynamic>?;
      final rawItems = (payload?['items'] as List?) ?? const [];
      final items = rawItems
          .whereType<Map>()
          .map(
            (item) => CounterpartyDebtDto.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((item) => item.userId.isNotEmpty)
          .toList();
      return DataEnvelope(
        data: items,
        isFromStaleCache: true,
        fetchedAt: cached['fetched_at'] as DateTime?,
      );
    } catch (_) {
      return null;
    }
  }
}

final remoteCounterpartyDebtRepositoryProvider =
    Provider<RemoteCounterpartyDebtRepository>((ref) {
  final session = ref.watch(billSessionProvider);
  return RemoteCounterpartyDebtRepository(
    ref.watch(apiClientProvider),
    cacheStore: ref.watch(accountReadCacheProvider),
    userId: session.userId,
  );
});

final pairDebtProvider = FutureProvider.autoDispose
    .family<DataEnvelope<PairDebt>, String>((ref, peer) {
  final session = ref.watch(billSessionProvider);
  if (!session.isAuthenticated ||
      session.userId == null ||
      ref.watch(demoModeProvider)) {
    throw StateError('Account required');
  }
  return ref.watch(remoteCounterpartyDebtRepositoryProvider).pair(peer);
});

bool _isNetworkFallbackError(Object error) {
  if (error is SocketException || error is NetworkUncertainException) {
    return true;
  }
  if (error is ApiError) {
    return error.code == 'NETWORK_ERROR' || error.code == 'OFFLINE';
  }
  return false;
}

/// Pairwise friend/acquaintance net balances for `HomeScreen` (`DP13` / `BE13`).
///
/// Uses `GET /debts/counterparties` with SQLite stale-cache support for live
/// remote sessions, falling back gracefully to local ledger derivation in
/// demo/test mode or if a legacy server does not yet expose the endpoint (`404`).
final debtCounterpartiesProvider =
    FutureProvider.autoDispose<DataEnvelope<List<CounterpartyDebtDto>>>(
  (ref) async {
    final demo = ref.watch(demoModeProvider);
    final session = ref.watch(billSessionProvider);
    if (!demo && session.mode != AppMode.authenticated) {
      return DataEnvelope(
        data: const <CounterpartyDebtDto>[],
        fetchedAt: DateTime.now().toUtc(),
      );
    }

    final billRepo = ref.watch(billRepositoryProvider);
    if (!demo &&
        session.mode == AppMode.authenticated &&
        billRepo is RemoteBillRepository) {
      try {
        return await ref
            .watch(remoteCounterpartyDebtRepositoryProvider)
            .listCounterparties();
      } on ApiError catch (e) {
        if (e.statusCode != 404 && !_isNetworkFallbackError(e)) rethrow;
      } catch (e) {
        if (!_isNetworkFallbackError(e)) rethrow;
      }
    }

    DebtsSummaryDto? debts;
    var isStale = false;
    try {
      final debtsEnv = await ref.watch(myPersonalDebtsProvider.future);
      debts = debtsEnv.data;
      isStale = debtsEnv.isFromStaleCache;
    } catch (_) {
      debts = ref.watch(myPersonalDebtsProvider).valueOrNull?.data;
    }

    final vaultBills =
        ref.watch(unfilteredBillListProvider).valueOrNull?.data ??
            const <BillSummaryDto>[];
    final participants = ref.watch(billParticipantsProvider);

    return DataEnvelope(
      data: _deriveLocalCounterparties(
        selfId: session.userId,
        debts: debts,
        vaultBills: vaultBills,
        participants: participants,
      ),
      isFromStaleCache: isStale,
      fetchedAt: DateTime.now().toUtc(),
    );
  },
);

List<CounterpartyDebtDto> _deriveLocalCounterparties({
  required String? selfId,
  required DebtsSummaryDto? debts,
  required List<BillSummaryDto> vaultBills,
  required List<BillParticipant> participants,
}) {
  final namesById = <String, String>{};
  void rememberName(String id, String? rawName) {
    final clean = rawName?.trim();
    if (id.isNotEmpty && clean != null && clean.isNotEmpty) {
      namesById.putIfAbsent(id, () => clean);
    }
  }

  for (final p in participants) {
    rememberName(p.id, p.name);
  }

  final netByPeer = <String, int>{};
  final openBillsByPeer = <String, Set<String>>{};
  if (debts != null) {
    for (final mb in debts.memberBalances) {
      rememberName(mb.userId, mb.displayName);
      if (mb.userId.isEmpty || mb.userId == selfId) continue;
      // In PERSONAL scope all obligations involve selfId, so a member's net
      // position has the opposite sign from self's pairwise balance with them.
      netByPeer[mb.userId] = -mb.netBalanceVnd;
    }
    for (final src in debts.openSources) {
      final String? peerId;
      final int delta;
      if (selfId != null &&
          src.creditorId == selfId &&
          src.debtorId != selfId) {
        peerId = src.debtorId;
        delta = src.remainingAmountVnd;
      } else if (selfId != null &&
          src.debtorId == selfId &&
          src.creditorId != selfId) {
        peerId = src.creditorId;
        delta = -src.remainingAmountVnd;
      } else {
        peerId = null;
        delta = 0;
      }
      if (peerId != null && peerId.isNotEmpty) {
        openBillsByPeer.putIfAbsent(peerId, () => <String>{}).add(src.billId);
        if (debts.memberBalances.isEmpty) {
          netByPeer[peerId] = (netByPeer[peerId] ?? 0) + delta;
        }
      }
    }
  }

  final sharedBillsByPeer = <String, Set<String>>{};
  for (final bill in vaultBills) {
    final involved = <String>{
      bill.payerId,
      for (final p in bill.participantSummaries) p.userId,
      for (final item in bill.items)
        for (final a in item.allocations) a.beneficiaryId,
    };
    for (final p in bill.participantSummaries) {
      rememberName(p.userId, p.displayName);
    }
    for (final uid in involved) {
      if (uid.isNotEmpty && uid != selfId) {
        sharedBillsByPeer.putIfAbsent(uid, () => <String>{}).add(bill.id);
      }
    }
  }

  final peerIds = <String>{
    ...netByPeer.keys,
    ...sharedBillsByPeer.keys,
    for (final p in participants)
      if (p.id.isNotEmpty && p.id != selfId) p.id,
  };

  final items = [
    for (final uid in peerIds)
      CounterpartyDebtDto(
        userId: uid,
        displayName: namesById[uid] ?? uid,
        netBalanceVnd: netByPeer[uid] ?? 0,
        sharedBillCount: sharedBillsByPeer[uid]?.length ?? 0,
        openBillCount: openBillsByPeer[uid]?.length ?? 0,
      ),
  ];

  items.sort((a, b) {
    final absCmp = b.netBalanceVnd.abs().compareTo(a.netBalanceVnd.abs());
    if (absCmp != 0) return absCmp;
    final openCmp = b.openBillCount.compareTo(a.openBillCount);
    if (openCmp != 0) return openCmp;
    final sharedCmp = b.sharedBillCount.compareTo(a.sharedBillCount);
    if (sharedCmp != 0) return sharedCmp;
    final nameCmp = a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        );
    return nameCmp != 0 ? nameCmp : a.userId.compareTo(b.userId);
  });

  return items;
}
