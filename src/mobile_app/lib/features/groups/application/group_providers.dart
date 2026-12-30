import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/session/session_state.dart';
import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/data/mock_bill_repository.dart';
import '../../bills/data/remote_bill_repository.dart';
import '../../bills/domain/bill_repository.dart';
import '../../notifications/application/notification_controller.dart';
import '../../settlement/application/settlement_providers.dart';
import '../data/mock_group_repository.dart';
import '../data/remote_group_repository.dart';
import '../domain/group_models.dart';
import '../domain/group_repository.dart';

class BillClaimsViewData {
  final BillDetail bill;
  final GroupDetailDto? group;
  final ClaimRequestDto? claimRequest;
  final bool isFromStaleCache;

  const BillClaimsViewData({
    required this.bill,
    this.group,
    this.claimRequest,
    this.isFromStaleCache = false,
  });
}

class MemberClaimViewData {
  final BillDetail bill;
  final GroupDetailDto? group;
  final ClaimRequestDto claimRequest;

  const MemberClaimViewData({
    required this.bill,
    this.group,
    required this.claimRequest,
  });
}

final _mockGroupSingletonProvider = Provider<MockGroupRepository>((ref) {
  final session = ref.read(billSessionProvider);
  final repo = MockGroupRepository(
    currentUserId: session.userId ?? '01930000-0000-7000-8000-000000000001',
    currentDisplayName: session.displayName ?? 'An',
  );

  BillRepository? maybeBillRepo;
  try {
    maybeBillRepo = ref.read(billRepositoryProvider);
  } catch (_) {
    maybeBillRepo = null;
  }

  if (maybeBillRepo is MockBillRepository) {
    final billRepo = maybeBillRepo;
    if (ref.read(demoModeProvider) &&
        session.userId != null &&
        session.userId!.isNotEmpty) {
      billRepo.ownerId = session.userId!;
      if (session.displayName != null &&
          session.displayName!.trim().isNotEmpty) {
        billRepo.knownUserNames[session.userId!] = session.displayName!.trim();
      }
    }
    for (final g in repo.currentGroups) {
      billRepo.knownGroupNames[g.id] = g.name;
      for (final m in g.members) {
        if (m.displayName.trim().isNotEmpty) {
          billRepo.knownUserNames[m.userId] = m.displayName.trim();
        }
      }
    }
    billRepo.resolveGroupMemberIds ??= repo.peekGroupMemberIds;
    billRepo.hasPendingClaimSubmissions ??= repo.hasPendingSubmissionsForBill;
    repo.onGroupChanged = (g) {
      billRepo.knownGroupNames[g.id] = g.name;
      for (final m in g.members) {
        if (m.displayName.trim().isNotEmpty) {
          billRepo.knownUserNames[m.userId] = m.displayName.trim();
        }
      }
    };
    repo.readBillDetail = billRepo.peekBill;
    repo.onBillSynced = (updated) {
      billRepo.putSyncedBill(updated);
      ref.invalidate(unfilteredBillListProvider);
      ref.invalidate(billListProvider);
      ref.invalidate(billDetailProvider(updated.id));
      if (updated.groupId != null && updated.groupId!.isNotEmpty) {
        ref.invalidate(groupBillsProvider(updated.groupId!));
      }
    };
    void billListener(BillDetail b) => repo.syncFromBillMutation(b);
    billRepo.addBillChangedListener(billListener);
    ref.onDispose(() => billRepo.removeBillChangedListener(billListener));
  }

  ref.listen<SessionState>(billSessionProvider, (_, next) {
    BillRepository? currentBillRepo;
    try {
      currentBillRepo = ref.read(billRepositoryProvider);
    } catch (_) {
      currentBillRepo = null;
    }
    final activeMockBillRepo = currentBillRepo is MockBillRepository
        ? currentBillRepo
        : (maybeBillRepo is MockBillRepository ? maybeBillRepo : null);
    if (next.userId != null && next.userId!.isNotEmpty) {
      repo.currentUserId = next.userId!;
      if (ref.read(demoModeProvider) && activeMockBillRepo != null) {
        activeMockBillRepo.ownerId = next.userId!;
      }
    }
    if (next.displayName != null && next.displayName!.trim().isNotEmpty) {
      repo.currentDisplayName = next.displayName!.trim();
      if (next.userId != null &&
          next.userId!.isNotEmpty &&
          activeMockBillRepo != null) {
        activeMockBillRepo.knownUserNames[next.userId!] =
            next.displayName!.trim();
      }
    }
  });
  if (ref.read(demoModeProvider)) {
    repo.onNotification =
        ref.read(mockNotificationSingletonProvider).pushNotification;
  }
  return repo;
});

/// Public handle to the singleton [MockGroupRepository] for cross-feature demo sync.
Provider<MockGroupRepository> get mockGroupSingletonProvider =>
    _mockGroupSingletonProvider;

class _GroupSessionLifetime {
  final int generation;
  final SessionState session;

  const _GroupSessionLifetime(this.generation, this.session);
}

bool _isSameSessionIdentity(SessionState a, SessionState b) =>
    a.mode == b.mode &&
    a.userId == b.userId &&
    a.scopeNamespace == b.scopeNamespace &&
    a.sessionExpired == b.sessionExpired;

class _GroupSessionLifetimeNotifier
    extends StateNotifier<_GroupSessionLifetime> {
  _GroupSessionLifetimeNotifier(SessionState initial)
      : super(_GroupSessionLifetime(0, initial));

  _GroupSessionLifetime get current => state;

  void update(SessionState next) {
    if (_isSameSessionIdentity(state.session, next)) {
      state = _GroupSessionLifetime(state.generation, next);
      return;
    }
    state = _GroupSessionLifetime(state.generation + 1, next);
  }
}

final _groupSessionLifetimeProvider =
    StateNotifierProvider<_GroupSessionLifetimeNotifier, _GroupSessionLifetime>(
  (ref) {
    final notifier =
        _GroupSessionLifetimeNotifier(ref.read(billSessionProvider));
    ref.listen<SessionState>(
      sessionProvider,
      (_, next) => notifier.update(next),
    );
    ref.listen<SessionState>(
      billSessionProvider,
      (_, next) => notifier.update(next),
    );
    return notifier;
  },
);

final remoteGroupRepositoryProvider = Provider<RemoteGroupRepository>((ref) {
  final expectedGen =
      ref.watch(_groupSessionLifetimeProvider.select((l) => l.generation));
  final session = ref.read(billSessionProvider);
  final validAtCreation = session.isAuthenticated &&
      !session.sessionExpired &&
      session.userId != null &&
      session.userId!.isNotEmpty;
  var disposed = false;
  ref.onDispose(() => disposed = true);

  bool checkActive() {
    if (disposed || !validAtCreation) return false;
    final currentGen = ref.read(_groupSessionLifetimeProvider).generation;
    if (currentGen != expectedGen) return false;
    return _isSameActiveSession(session, ref.read(billSessionProvider));
  }

  return RemoteGroupRepository(
    ref.watch(apiClientProvider),
    cacheStore: ref.watch(accountReadCacheProvider),
    userId: session.userId,
    activeUserId: () {
      if (!checkActive()) return null;
      return session.userId;
    },
    isSessionActive: checkActive,
  );
});

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  final demo = ref.watch(demoModeProvider);
  final session = ref.watch(billSessionProvider);
  if (!demo && session.mode == AppMode.authenticated) {
    final billRepo = ref.watch(billRepositoryProvider);
    if (billRepo is RemoteBillRepository) {
      return ref.watch(remoteGroupRepositoryProvider);
    }
  }
  if (!demo && session.mode != AppMode.authenticated) {
    return MockGroupRepository(
      initialGroups: const [],
      currentUserId: session.userId ?? 'guest_0001',
      currentDisplayName: session.displayName ?? 'Khách',
    );
  }
  final mock = ref.watch(_mockGroupSingletonProvider);
  if (session.userId != null) {
    mock.currentUserId = session.userId!;
  }
  if (session.displayName != null && session.displayName!.isNotEmpty) {
    mock.currentDisplayName = session.displayName!;
  }
  return mock;
});

final groupsListProvider =
    FutureProvider<DataEnvelope<List<GroupDetailDto>>>((ref) async {
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (!demo && session.mode != AppMode.authenticated) {
    return DataEnvelope(
      data: const <GroupDetailDto>[],
      fetchedAt: DateTime.now().toUtc(),
    );
  }
  return ref.watch(groupRepositoryProvider).listGroups();
});

final incomingInvitationsProvider = FutureProvider.autoDispose<
    DataEnvelope<List<GroupInvitationDto>>>((ref) async {
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (!demo && session.mode != AppMode.authenticated) {
    return DataEnvelope(
      data: const <GroupInvitationDto>[],
      fetchedAt: DateTime.now().toUtc(),
    );
  }
  return ref.watch(groupRepositoryProvider).listIncomingInvitations();
});

void _invalidateAfterMembershipRevocation(
  Ref ref,
  String groupId, {
  bool invalidateGroupBills = true,
}) {
  ref.invalidate(groupsListProvider);
  if (invalidateGroupBills) {
    ref.invalidate(groupBillsProvider(groupId));
  }
  ref.invalidate(billListProvider);
  ref.invalidate(unfilteredBillListProvider);
  ref.invalidate(debtsSummaryProvider);
  ref.invalidate(myPersonalDebtsProvider);
}

bool _isSameActiveSession(SessionState initial, SessionState current) =>
    current.isAuthenticated &&
    !current.sessionExpired &&
    current.mode == initial.mode &&
    current.userId == initial.userId &&
    current.scopeNamespace == initial.scopeNamespace;

final groupDetailProvider = FutureProvider.autoDispose
    .family<DataEnvelope<GroupDetailDto>, String>((ref, groupId) async {
  final lifetime = ref.read(_groupSessionLifetimeProvider.notifier);
  final initialLifetimeGen = lifetime.current.generation;
  final initialSession = ref.read(billSessionProvider);
  try {
    return await ref.watch(groupRepositoryProvider).getGroup(groupId);
  } on ApiError catch (e) {
    if ((e.statusCode == 403 || e.statusCode == 404) &&
        lifetime.mounted &&
        lifetime.current.generation == initialLifetimeGen &&
        _isSameActiveSession(initialSession, lifetime.current.session)) {
      _invalidateAfterMembershipRevocation(ref, groupId);
    }
    rethrow;
  }
});

final groupBillsProvider = FutureProvider.autoDispose
    .family<DataEnvelope<List<BillSummaryDto>>, String>((ref, groupId) async {
  final lifetime = ref.read(_groupSessionLifetimeProvider.notifier);
  final initialLifetimeGen = lifetime.current.generation;
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (!demo && session.mode != AppMode.authenticated) {
    return DataEnvelope(
      data: const <BillSummaryDto>[],
      fetchedAt: DateTime.now().toUtc(),
    );
  }
  try {
    final result = await ref.watch(billRepositoryProvider).listBills(
          BillFilterQuery(
            view: 'VAULT',
            scope: 'GROUP',
            groupId: groupId,
            limit: 100,
          ),
        );
    if (!demo &&
        (!lifetime.mounted ||
            lifetime.current.generation != initialLifetimeGen ||
            !_isSameActiveSession(session, lifetime.current.session))) {
      throw const ApiError(
        statusCode: 401,
        code: 'SESSION_CHANGED',
        message: 'Phiên đăng nhập đã thay đổi. Vui lòng thử lại.',
      );
    }
    return result;
  } on ApiError catch (e) {
    if ((e.statusCode == 403 || e.statusCode == 404) &&
        lifetime.mounted &&
        lifetime.current.generation == initialLifetimeGen &&
        _isSameActiveSession(session, lifetime.current.session)) {
      _invalidateAfterMembershipRevocation(
        ref,
        groupId,
        invalidateGroupBills: false,
      );
    }
    rethrow;
  }
});

final billClaimsContextProvider = FutureProvider.autoDispose
    .family<BillClaimsViewData, String>((ref, billId) async {
  final billEnv = await ref.watch(billRepositoryProvider).getBillDetail(billId);
  final bill = billEnv.data;
  GroupDetailDto? group;
  if (bill.groupId != null && bill.groupId!.isNotEmpty) {
    try {
      final gEnv =
          await ref.watch(groupRepositoryProvider).getGroup(bill.groupId!);
      group = gEnv.data;
    } catch (_) {
      // Fallback to bill participantSummaries if group lookup fails offline.
    }
  }
  ClaimRequestDto? claimRequest;
  if (!billEnv.isFromStaleCache) {
    claimRequest =
        await ref.watch(groupRepositoryProvider).getBillClaims(billId);
  }
  return BillClaimsViewData(
    bill: bill,
    group: group,
    claimRequest: claimRequest,
    isFromStaleCache: billEnv.isFromStaleCache,
  );
});

/// Resolves `/claims/:requestId` (deep-linked from `CLAIM_REQUEST` notifications)
/// by scanning accessible `GROUP` bills for the matching [ClaimRequestDto].
final memberClaimRequestContextProvider = FutureProvider.autoDispose
    .family<MemberClaimViewData, String>((ref, requestId) async {
  final billRepo = ref.watch(billRepositoryProvider);
  final groupRepo = ref.watch(groupRepositoryProvider);

  Future<MemberClaimViewData?> tryDirectLookup() async {
    try {
      final directCr = await groupRepo.getClaimRequestById(requestId);
      if (directCr == null) return null;
      final detail = await billRepo.getBillDetail(directCr.billId);
      if (detail.isFromStaleCache) {
        throw const ApiError(
          code: 'OFFLINE',
          message:
              'Đang ngoại tuyến — cần kết nối mạng để tải và gửi phần chọn món.',
        );
      }
      GroupDetailDto? group;
      if (detail.data.groupId != null) {
        try {
          group = (await groupRepo.getGroup(detail.data.groupId!)).data;
        } catch (_) {}
      }
      return MemberClaimViewData(
        bill: detail.data,
        group: group,
        claimRequest: directCr,
      );
    } on ApiError catch (e) {
      if (e.code == 'NETWORK_ERROR' || e.code == 'OFFLINE') {
        throw const ApiError(
          code: 'OFFLINE',
          message:
              'Không có kết nối mạng — không thể tải yêu cầu chọn món lúc này.',
        );
      }
      if (e.statusCode == 404 || e.code == 'NOT_FOUND') {
        return null;
      }
      rethrow;
    } on SocketException {
      throw const ApiError(
        code: 'OFFLINE',
        message:
            'Không có kết nối mạng — không thể tải yêu cầu chọn món lúc này.',
      );
    }
  }

  final directHit = await tryDirectLookup();
  if (directHit != null) return directHit;

  final listEnv = await billRepo.listBills(
    const BillFilterQuery(view: 'VAULT', scope: 'GROUP', limit: 100),
  );
  if (listEnv.isFromStaleCache) {
    throw const ApiError(
      code: 'OFFLINE',
      message:
          'Đang ngoại tuyến — cần kết nối mạng để tải và gửi phần chọn món.',
    );
  }

  // Prioritize DRAFT bills currently collecting claims, then other DRAFT GROUP bills,
  // capped to avoid unbounded sequential network fan-out.
  final candidates = [
    ...listEnv.data.where(
      (b) =>
          b.status == BillStatus.draft &&
          b.claimStatus == BillClaimStatus.collecting,
    ),
    ...listEnv.data.where(
      (b) =>
          b.status == BillStatus.draft &&
          b.claimStatus != BillClaimStatus.collecting,
    ),
  ].take(20);

  Object? transientError;
  for (final candidate in candidates) {
    try {
      final cr = await groupRepo.getBillClaims(candidate.id);
      if (cr != null && cr.id == requestId) {
        final detail = await billRepo.getBillDetail(candidate.id);
        GroupDetailDto? group;
        if (detail.data.groupId != null) {
          try {
            group = (await groupRepo.getGroup(detail.data.groupId!)).data;
          } catch (_) {}
        }
        return MemberClaimViewData(
          bill: detail.data,
          group: group,
          claimRequest: cr,
        );
      }
    } on ApiError catch (e) {
      if (e.code == 'NETWORK_ERROR' || e.code == 'OFFLINE') {
        throw const ApiError(
          code: 'OFFLINE',
          message:
              'Không có kết nối mạng — không thể tải yêu cầu chọn món lúc này.',
        );
      }
      if (e.statusCode == 403 || e.statusCode == 404) {
        continue;
      }
      transientError ??= e;
    } on SocketException {
      throw const ApiError(
        code: 'OFFLINE',
        message:
            'Không có kết nối mạng — không thể tải yêu cầu chọn món lúc này.',
      );
    } on NetworkUncertainException {
      rethrow;
    } catch (e) {
      transientError ??= e;
    }
  }

  if (transientError != null) {
    if (transientError is ApiError) throw transientError;
    throw const ApiError(
      statusCode: 503,
      code: 'SERVICE_UNAVAILABLE',
      message: 'Không thể tải yêu cầu chọn món lúc này. Vui lòng thử lại.',
    );
  }

  throw const ApiError(
    statusCode: 404,
    code: 'NOT_FOUND',
    message: 'Không tìm thấy yêu cầu chọn món hoặc bạn không còn quyền truy cập.',
  );
});
