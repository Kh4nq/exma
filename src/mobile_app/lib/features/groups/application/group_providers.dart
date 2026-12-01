import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/data/remote_bill_repository.dart';
import '../../bills/domain/bill_repository.dart';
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

final remoteGroupRepositoryProvider = Provider<RemoteGroupRepository>((ref) {
  final session = ref.watch(billSessionProvider);
  return RemoteGroupRepository(
    ref.watch(apiClientProvider),
    cacheStore: ref.watch(accountReadCacheProvider),
    userId: session.userId,
  );
});

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  final demo = ref.watch(demoModeProvider);
  final session = ref.watch(billSessionProvider);
  if (demo) {
    return MockGroupRepository(
      currentUserId: session.userId ?? '01930000-0000-7000-8000-000000000001',
      currentDisplayName: session.displayName ?? 'An',
    );
  }
  if (session.mode == AppMode.authenticated) {
    final billRepo = ref.watch(billRepositoryProvider);
    if (billRepo is! RemoteBillRepository) {
      return MockGroupRepository(
        currentUserId: session.userId ?? '01930000-0000-7000-8000-000000000001',
        currentDisplayName: session.displayName ?? 'An',
      );
    }
    return ref.watch(remoteGroupRepositoryProvider);
  }
  return MockGroupRepository(
    initialGroups: const [],
    currentUserId: session.userId ?? 'guest_0001',
    currentDisplayName: session.displayName ?? 'Khách',
  );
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

final groupDetailProvider = FutureProvider.autoDispose
    .family<DataEnvelope<GroupDetailDto>, String>((ref, groupId) async {
  return ref.watch(groupRepositoryProvider).getGroup(groupId);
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

  final listEnv = await billRepo.listBills(
    const BillFilterQuery(view: 'VAULT', scope: 'GROUP', limit: 100),
  );

  // Prioritize DRAFT bills currently collecting claims, then any other GROUP bills.
  final candidates = [
    ...listEnv.data.where(
      (b) => b.status == BillStatus.draft && b.claimStatus == 'COLLECTING',
    ),
    ...listEnv.data.where(
      (b) => !(b.status == BillStatus.draft && b.claimStatus == 'COLLECTING'),
    ),
  ];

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
    } catch (_) {
      continue;
    }
  }

  throw const ApiError(
    statusCode: 404,
    code: 'NOT_FOUND',
    message: 'Không tìm thấy yêu cầu chọn món hoặc bạn không còn quyền truy cập.',
  );
});
