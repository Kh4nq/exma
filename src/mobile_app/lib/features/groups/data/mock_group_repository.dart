import 'dart:async';
import '../../../core/domain/bill_splitter.dart';
import '../../../core/network/api_error.dart';
import '../../../shared/data_envelope.dart';
import '../../bills/data/bill_fixtures.dart';
import '../../bills/domain/bill_models.dart';
import '../domain/group_models.dart';
import '../domain/group_repository.dart';

/// In-memory [GroupRepository] for `--dart-define=EXMA_DEMO_MOCK=true` & widget tests.
class MockGroupRepository implements GroupRepository {
  static const maiId = '01930000-0000-7000-8000-000000000004';
  static const defaultClaimRequestId = '01930000-0000-7000-8340-000000000001';

  final Map<String, GroupDetailDto> _groups = {};
  final Map<String, GroupInvitationDto> _invitations = {};
  final Map<String, ClaimRequestDto> _claimsByBillId = {};
  final Map<String, ({String code, DateTime expiresAt, String groupId})>
      _inviteCodesByGroupId = {};
  int _seq = 10;

  static const _inviteAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  String currentUserId;
  String currentDisplayName;

  /// Optional hooks for keeping an in-memory [BillRepository] synchronized in
  /// interactive demo mode without altering standalone constructor behavior.
  FutureOr<BillDetail?> Function(String billId)? readBillDetail;
  BillDetail Function(BillDetail bill, int version)? buildConfirmedBill;
  void Function(BillDetail updatedBill)? onBillSynced;
  void Function(GroupDetailDto group)? onGroupChanged;
  bool Function(String groupId, String userId)? hasBlockingMemberDebt;
  void Function({
    required String userId,
    required String eventType,
    required String resourceType,
    required String resourceId,
    required String title,
    required String body,
  })? onNotification;

  MockGroupRepository({
    this.currentUserId = BillFixtures.an,
    this.currentDisplayName = 'An',
    List<GroupDetailDto>? initialGroups,
    List<GroupInvitationDto>? initialInvitations,
    Map<String, ClaimRequestDto>? initialClaimsByBillId,
    this.readBillDetail,
    this.onBillSynced,
  }) {
    final seedGroups = initialGroups ??
        [
          const GroupDetailDto(
            id: BillFixtures.groupId,
            name: 'Nhà chung',
            description: 'Chi tiêu sinh hoạt chung của căn hộ',
            ownerId: BillFixtures.chi,
            version: 1,
            createdAt: '2026-11-01T08:00:00Z',
            members: [
              GroupMemberDto(
                userId: BillFixtures.chi,
                displayName: 'Chi',
                email: 'chi@example.com',
                role: 'OWNER',
                joinedAt: '2026-11-01T08:00:00Z',
              ),
              GroupMemberDto(
                userId: BillFixtures.an,
                displayName: 'An',
                email: 'an@example.com',
                role: 'MEMBER',
                joinedAt: '2026-11-01T08:05:00Z',
              ),
              GroupMemberDto(
                userId: BillFixtures.binh,
                displayName: 'Bình',
                email: 'binh@example.com',
                role: 'MEMBER',
                joinedAt: '2026-11-01T08:10:00Z',
              ),
            ],
          ),
        ];
    for (final g in seedGroups) {
      _groups[g.id] = g;
    }
    for (final inv in initialInvitations ?? const <GroupInvitationDto>[]) {
      _invitations[inv.id] = inv;
    }
    if (initialClaimsByBillId != null) {
      _claimsByBillId.addAll(initialClaimsByBillId);
    }
  }

  static const _knownUsersByEmail = <String, (String id, String name)>{
    'an@example.com': (BillFixtures.an, 'An'),
    'binh@example.com': (BillFixtures.binh, 'Bình'),
    'chi@example.com': (BillFixtures.chi, 'Chi'),
    'mai@example.com': (maiId, 'Mai'),
  };

  List<GroupDetailDto> get currentGroups => List.unmodifiable(_groups.values);

  Set<String>? peekGroupMemberIds(String groupId) {
    final g = _groups[groupId];
    if (g == null) return null;
    return g.members.map((m) => m.userId).toSet();
  }

  String? peekGroupOwnerId(String groupId) => _groups[groupId]?.ownerId;

  @override
  Future<DataEnvelope<List<GroupDetailDto>>> listGroups() async {
    final items = _groups.values
        .where((g) =>
            !g.isArchived && g.members.any((m) => m.userId == currentUserId))
        .toList();
    return DataEnvelope(data: items, fetchedAt: DateTime.now().toUtc());
  }

  @override
  Future<DataEnvelope<GroupDetailDto>> getGroup(String groupId) async {
    final g = _groups[groupId];
    if (g == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy nhóm.',
      );
    }
    if (!g.members.any((m) => m.userId == currentUserId)) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Bạn không phải thành viên của nhóm này.',
      );
    }
    final pending = g.ownerId == currentUserId
        ? _invitations.values
            .where((i) => i.groupId == groupId && i.status == 'PENDING')
            .toList()
        : const <GroupInvitationDto>[];
    return DataEnvelope(
      data: GroupDetailDto(
        id: g.id,
        name: g.name,
        description: g.description,
        ownerId: g.ownerId,
        isArchived: g.isArchived,
        version: g.version,
        createdAt: g.createdAt,
        members: g.members,
        pendingInvitations: pending,
      ),
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<GroupDetailDto> createGroup({
    required String name,
    String? description,
    required String idempotencyKey,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ApiError(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Tên nhóm không được để trống.',
      );
    }
    final id = '01930000-0000-7000-8100-${(++_seq).toString().padLeft(12, '0')}';
    final now = DateTime.now().toUtc().toIso8601String();
    final emailEntry = _knownUsersByEmail.entries
        .where((e) => e.value.$1 == currentUserId)
        .firstOrNull;
    final resolvedName = currentDisplayName.trim().isNotEmpty
        ? currentDisplayName.trim()
        : (emailEntry?.value.$2 ?? 'Chủ nhóm');
    final created = GroupDetailDto(
      id: id,
      name: trimmed,
      description: description?.trim().isEmpty == true ? null : description?.trim(),
      ownerId: currentUserId,
      version: 1,
      createdAt: now,
      members: [
        GroupMemberDto(
          userId: currentUserId,
          displayName: resolvedName,
          email: emailEntry?.key ?? '',
          role: 'OWNER',
          joinedAt: now,
        ),
      ],
    );
    _groups[id] = created;
    onGroupChanged?.call(created);
    return created;
  }

  @override
  Future<GroupDetailDto> updateGroup(
    String groupId, {
    required int expectedVersion,
    String? name,
    String? description,
    required String idempotencyKey,
  }) async {
    final g = _groups[groupId];
    if (g == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy nhóm.',
      );
    }
    if (g.ownerId != currentUserId) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Chỉ chủ nhóm mới có quyền chỉnh sửa thông tin nhóm.',
      );
    }
    if (g.version != expectedVersion) {
      throw const ApiError(
        statusCode: 409,
        code: 'VERSION_CONFLICT',
        message: 'Thông tin nhóm đã thay đổi. Vui lòng tải lại.',
      );
    }
    final updated = GroupDetailDto(
      id: g.id,
      name: name?.trim().isNotEmpty == true ? name!.trim() : g.name,
      description: description?.trim().isEmpty == true ? null : (description?.trim() ?? g.description),
      ownerId: g.ownerId,
      isArchived: g.isArchived,
      version: g.version + 1,
      createdAt: g.createdAt,
      members: g.members,
      pendingInvitations: g.pendingInvitations,
    );
    _groups[groupId] = updated;
    onGroupChanged?.call(updated);
    return updated;
  }

  @override
  Future<GroupInvitationDto> inviteMember(
    String groupId, {
    required String email,
    required String idempotencyKey,
  }) async {
    final g = _groups[groupId];
    if (g == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy nhóm.',
      );
    }
    if (g.ownerId != currentUserId) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Chỉ chủ nhóm mới có quyền mời thành viên.',
      );
    }
    final normalizedEmail = email.trim().toLowerCase();
    final target = _knownUsersByEmail[normalizedEmail];
    if (target == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Chưa tìm thấy tài khoản đã xác minh với email này.',
      );
    }
    if (g.members.any((m) => m.userId == target.$1)) {
      throw const ApiError(
        statusCode: 409,
        code: 'ALREADY_MEMBER',
        message: 'Người dùng này đã là thành viên của nhóm.',
      );
    }
    for (final existing in _invitations.values) {
      if (existing.groupId == groupId &&
          existing.inviteeUserId == target.$1 &&
          existing.status == 'PENDING') {
        return existing;
      }
    }
    final inv = GroupInvitationDto(
      id: '01930000-0000-7000-8310-${(++_seq).toString().padLeft(12, '0')}',
      groupId: groupId,
      groupName: g.name,
      inviterId: currentUserId,
      inviterName: currentDisplayName,
      inviteeUserId: target.$1,
      inviteeEmail: normalizedEmail,
      inviteeDisplayName: target.$2,
      status: 'PENDING',
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    _invitations[inv.id] = inv;
    onNotification?.call(
      userId: inv.inviteeUserId,
      eventType: 'GROUP_INVITE',
      resourceType: 'INVITATION',
      resourceId: inv.id,
      title: '$currentDisplayName đã mời bạn vào nhóm',
      body: g.name,
    );
    return inv;
  }

  @override
  Future<DataEnvelope<List<GroupInvitationDto>>> listIncomingInvitations() async {
    final list = _invitations.values
        .where((i) => i.inviteeUserId == currentUserId && i.status == 'PENDING')
        .toList();
    return DataEnvelope(data: list, fetchedAt: DateTime.now().toUtc());
  }

  @override
  Future<GroupInvitationDto> respondInvitation(
    String invitationId, {
    required String action,
    required String idempotencyKey,
  }) async {
    final inv = _invitations[invitationId];
    if (inv == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy lời mời.',
      );
    }
    if (inv.inviteeUserId != currentUserId) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Bạn không phải người nhận lời mời này.',
      );
    }
    final normalized = action.toUpperCase();
    final now = DateTime.now().toUtc().toIso8601String();
    final nextStatus = normalized == 'ACCEPT' ? 'ACCEPTED' : 'DECLINED';
    final updatedInv = GroupInvitationDto(
      id: inv.id,
      groupId: inv.groupId,
      groupName: inv.groupName,
      inviterId: inv.inviterId,
      inviterName: inv.inviterName,
      inviteeUserId: inv.inviteeUserId,
      inviteeEmail: inv.inviteeEmail,
      inviteeDisplayName: inv.inviteeDisplayName,
      status: nextStatus,
      createdAt: inv.createdAt,
      respondedAt: now,
    );
    _invitations[invitationId] = updatedInv;

    if (normalized == 'ACCEPT') {
      final g = _groups[inv.groupId];
      if (g != null && !g.members.any((m) => m.userId == currentUserId)) {
        final emailEntry = _knownUsersByEmail.entries
            .where((e) => e.value.$1 == currentUserId)
            .firstOrNull;
        final updatedGroup = GroupDetailDto(
          id: g.id,
          name: g.name,
          description: g.description,
          ownerId: g.ownerId,
          isArchived: g.isArchived,
          version: g.version + 1,
          createdAt: g.createdAt,
          members: [
            ...g.members,
            GroupMemberDto(
              userId: currentUserId,
              displayName: emailEntry?.value.$2 ?? currentDisplayName,
              email: emailEntry?.key ?? inv.inviteeEmail ?? '',
              role: 'MEMBER',
              joinedAt: now,
            ),
          ],
        );
        _groups[inv.groupId] = updatedGroup;
        onGroupChanged?.call(updatedGroup);
      }
    }
    return updatedInv;
  }

  String _resolveDisplayName(String userId, {BillDetail? bill, String? fallback}) {
    if (bill != null) {
      for (final p in bill.participantSummaries) {
        if (p.userId == userId && p.displayName.isNotEmpty) return p.displayName;
      }
      for (final item in bill.items) {
        for (final a in item.allocations) {
          if (a.beneficiaryId == userId && a.displayName.isNotEmpty) {
            return a.displayName;
          }
        }
      }
      if (bill.groupId != null) {
        final g = _groups[bill.groupId!];
        if (g != null) {
          for (final m in g.members) {
            if (m.userId == userId && m.displayName.isNotEmpty) {
              return m.displayName;
            }
          }
        }
      }
    }
    for (final entry in _knownUsersByEmail.values) {
      if (entry.$1 == userId) return entry.$2;
    }
    if (fallback != null && fallback.isNotEmpty) return fallback;
    return 'Thành viên';
  }

  /// Pure BR-02 helper applying a claim status change or an `APPROVED` proposal
  /// onto [bill] without changing `contentVersion` or creating premature obligations.
  BillDetail applyClaimStateToBill(
    BillDetail bill, {
    String? claimStatus,
    int? nextVersion,
    ClaimSubmissionDto? approvedSubmission,
  }) {
    final j = bill.toJson();
    if (claimStatus != null) {
      j['claim_status'] = claimStatus;
    }
    if (nextVersion != null) {
      j['version'] = nextVersion;
    }
    if (approvedSubmission != null) {
      final memberId = approvedSubmission.memberId;
      final selectedSet = approvedSubmission.notUsed
          ? const <String>{}
          : approvedSubmission.selectedItemIds.toSet();
      final updatedItems = <Map<String, dynamic>>[];
      final consumedByUser = <String, int>{bill.payerId: 0};

      for (final item in bill.items) {
        final alreadySelected =
            item.allocations.any((a) => a.beneficiaryId == memberId);
        if (alreadySelected == selectedSet.contains(item.id)) {
          // Preserve existing ratio splits when membership did not change.
          updatedItems.add(item.toJson());
          for (final a in item.allocations) {
            consumedByUser.update(
              a.beneficiaryId,
              (amount) => amount + a.shareAmountVnd,
              ifAbsent: () => a.shareAmountVnd,
            );
          }
          continue;
        }
        final beneficiaries = <String>[
          for (final a in item.allocations)
            if (a.beneficiaryId != memberId) a.beneficiaryId,
          if (selectedSet.contains(item.id)) memberId,
        ];
        final shares = beneficiaries.isEmpty
            ? const <String, int>{}
            : splitAmountVnd(
                lineTotalVnd: item.lineTotalVnd,
                beneficiaryIds: beneficiaries,
              );
        for (final e in shares.entries) {
          consumedByUser.update(e.key, (v) => v + e.value, ifAbsent: () => e.value);
        }
        updatedItems.add({
          ...item.toJson(),
          'split_mode': 'EQUAL',
          'allocations': [
            for (final e in shares.entries)
              {
                'beneficiary_id': e.key,
                'display_name': _resolveDisplayName(
                  e.key,
                  bill: bill,
                  fallback:
                      e.key == memberId ? approvedSubmission.memberName : null,
                ),
                'share_amount_vnd': e.value,
              },
          ],
        });
      }

      if (bill.groupId != null && _groups[bill.groupId!] != null) {
        for (final m in _groups[bill.groupId!]!.members) {
          consumedByUser.putIfAbsent(m.userId, () => 0);
        }
      }

      j['items'] = updatedItems;
      j['participant_summaries'] = [
        for (final e in consumedByUser.entries)
          {
            'user_id': e.key,
            'display_name': _resolveDisplayName(
              e.key,
              bill: bill,
              fallback: e.key == memberId ? approvedSubmission.memberName : null,
            ),
            'consumed_vnd': e.value,
            'paid_advance_vnd':
                e.key == bill.payerId ? bill.totalAmountVnd : 0,
            'net_obligation_vnd':
                (e.key == bill.payerId ? bill.totalAmountVnd : 0) - e.value,
          },
      ];
    }
    return BillDetail.fromJson(j);
  }

  /// Synchronizes `_claimsByBillId` when a bill's items/status are mutated externally.
  void syncFromBillMutation(BillDetail bill) {
    final existing = _claimsByBillId[bill.id];
    if (existing == null) return;
    final contentChanged = bill.contentVersion != existing.billContentVersion;
    final invalidated =
        bill.status == BillStatus.trashed || contentChanged;
    final shouldClose = invalidated ||
        bill.status != BillStatus.draft ||
        bill.claimStatus != BillClaimStatus.collecting;
    final updatedSubs = invalidated
        ? [
            for (final s in existing.submissions)
              if (s.status == 'PENDING')
                ClaimSubmissionDto(
                  id: s.id,
                  claimRequestId: s.claimRequestId,
                  billId: s.billId,
                  memberId: s.memberId,
                  memberName: s.memberName,
                  billContentVersion: s.billContentVersion,
                  selectedItemIds: s.selectedItemIds,
                  notUsed: s.notUsed,
                  status: 'SUPERSEDED',
                  rejectReason: s.rejectReason,
                  submittedAt: s.submittedAt,
                  reviewedAt: s.reviewedAt,
                  reviewedBy: s.reviewedBy,
                )
              else
                s,
          ]
        : existing.submissions;
    _claimsByBillId[bill.id] = ClaimRequestDto(
      id: existing.id,
      billId: existing.billId,
      billVersion: bill.version,
      billContentVersion: existing.billContentVersion,
      status: shouldClose ? 'CLOSED' : 'OPEN',
      createdAt: existing.createdAt,
      closedAt: shouldClose
          ? (existing.closedAt ?? DateTime.now().toUtc().toIso8601String())
          : existing.closedAt,
      submissions: updatedSubs,
    );
  }

  /// Returns `true` when [billId] still has any unreviewed `PENDING` submission
  /// matching the bill's active claim history.
  bool hasPendingSubmissionsForBill(String billId) {
    final existing = _claimsByBillId[billId];
    if (existing == null) return false;
    return existing.submissions.any((s) => s.status == 'PENDING');
  }

  Future<void> _notifyBillSync(
    String billId, {
    String? claimStatus,
    int? nextVersion,
    ClaimSubmissionDto? approvedSubmission,
  }) async {
    final reader = readBillDetail;
    final writer = onBillSynced;
    if (reader == null || writer == null) return;
    final current = await reader(billId);
    if (current == null || current.status != BillStatus.draft) return;
    final updated = applyClaimStateToBill(
      current,
      claimStatus: claimStatus,
      nextVersion: nextVersion,
      approvedSubmission: approvedSubmission,
    );
    writer(updated);
  }

  @override
  Future<ClaimRequestDto> openClaimRequest(
    String billId, {
    int? expectedVersion,
    required String idempotencyKey,
  }) async {
    final existing = _claimsByBillId[billId];
    if (existing != null && existing.isOpen) return existing;
    final baseVersion = expectedVersion != null &&
            (existing == null || expectedVersion > existing.billVersion)
        ? expectedVersion
        : (existing?.billVersion ?? 1);
    final useDefaultId = existing == null &&
        !_claimsByBillId.values.any((c) => c.id == defaultClaimRequestId);
    final created = ClaimRequestDto(
      id: useDefaultId
          ? defaultClaimRequestId
          : '01930000-0000-7000-8340-${(++_seq).toString().padLeft(12, '0')}',
      billId: billId,
      billVersion: baseVersion + 1,
      billContentVersion: existing?.billContentVersion ?? 1,
      status: 'OPEN',
      createdAt: DateTime.now().toUtc().toIso8601String(),
      submissions: existing?.submissions ?? const [],
    );
    _claimsByBillId[billId] = created;
    await _notifyBillSync(
      billId,
      claimStatus: 'COLLECTING',
      nextVersion: created.billVersion,
    );
    final bill = await readBillDetail?.call(billId);
    if (bill != null && onNotification != null) {
      final targetIds = <String>{
        ...bill.participantSummaries.map((p) => p.userId),
        if (bill.groupId != null)
          ...?_groups[bill.groupId]?.members.map((m) => m.userId),
      }..remove(currentUserId);
      for (final uid in targetIds) {
        onNotification!(
          userId: uid,
          eventType: 'CLAIM_OPEN',
          resourceType: 'BILL',
          resourceId: billId,
          title: '$currentDisplayName đã mở chốt món',
          body: '${bill.title} · Chọn món của bạn ngay',
        );
      }
    }
    return created;
  }

  @override
  Future<void> approveAllClaims(
    String billId, {
    required int expectedVersion,
    required int expectedContentVersion,
    required List<String> expectedPendingIds,
    required bool finalize,
    required String idempotencyKey,
  }) async {
    final bill = await readBillDetail?.call(billId);
    final cr = _claimsByBillId[billId];
    if (bill != null && bill.ownerId != currentUserId) {
      throw const ApiError(
          statusCode: 403,
          code: 'FORBIDDEN',
          message: 'Chỉ chủ hóa đơn được duyệt.');
    }
    if (cr == null ||
        (bill?.version ?? cr.billVersion) != expectedVersion ||
        (bill?.contentVersion ?? cr.billContentVersion) !=
            expectedContentVersion ||
        (bill != null && bill.status != BillStatus.draft)) {
      throw const ApiError(
          statusCode: 409,
          code: 'VERSION_CONFLICT',
          message: 'Hóa đơn đã thay đổi.');
    }
    final now = DateTime.now().toUtc().toIso8601String();
    final pendingIds = cr.submissions
        .where((s) => s.status == 'PENDING' &&
            s.billContentVersion == expectedContentVersion)
        .map((s) => s.id)
        .toSet();
    if (pendingIds.length != expectedPendingIds.length ||
        !pendingIds.containsAll(expectedPendingIds)) {
      throw const ApiError(statusCode: 409, code: 'VERSION_CONFLICT',
          message: 'Danh sách khai phần đã thay đổi.');
    }
    final next = expectedVersion + 1;
    var updated = bill;
    final subs = <ClaimSubmissionDto>[];
    for (final s in cr.submissions) {
      if (s.status != 'PENDING' ||
          s.billContentVersion != expectedContentVersion) {
        subs.add(s);
        continue;
      }
      subs.add(ClaimSubmissionDto.fromJson({
        ...s.toJson(),
        'status': 'APPROVED',
        'reviewed_at': now,
        'reviewed_by': currentUserId
      }));
      if (updated != null) {
        updated = applyClaimStateToBill(updated, approvedSubmission: s);
      }
    }
    if (finalize &&
        updated != null &&
        updated.items.any((i) => i.allocations.isEmpty)) {
      throw const ApiError(
          statusCode: 422,
          code: 'VALIDATION_ERROR',
          message: 'Còn món chưa chia.');
    }
    if (updated != null) {
      updated = applyClaimStateToBill(updated,
          nextVersion: next, claimStatus: finalize ? 'CLOSED' : null);
      if (finalize) {
        updated = buildConfirmedBill?.call(updated, next) ??
            BillDetail.fromJson({
              ...updated.toJson(),
              'status': 'CONFIRMED',
              'confirmed_at': now,
            });
      }
    }
    _claimsByBillId[billId] = ClaimRequestDto.fromJson({
      ...cr.toJson(),
      'bill_version': next,
      if (finalize) 'status': 'CLOSED',
      if (finalize) 'closed_at': now,
      'submissions': subs.map((s) => s.toJson()).toList(),
    });
    if (updated != null) onBillSynced?.call(updated);
  }

  @override
  Future<ClaimRequestDto> closeClaimRequest(
    String billId, {
    int? expectedVersion,
    required String idempotencyKey,
  }) async {
    final existing = _claimsByBillId[billId];
    if (existing == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Chưa mở yêu cầu khai phần.',
      );
    }
    final baseVersion =
        expectedVersion != null && expectedVersion > existing.billVersion
            ? expectedVersion
            : existing.billVersion;
    final closed = ClaimRequestDto(
      id: existing.id,
      billId: existing.billId,
      billVersion: baseVersion + 1,
      billContentVersion: existing.billContentVersion,
      status: 'CLOSED',
      createdAt: existing.createdAt,
      closedAt: DateTime.now().toUtc().toIso8601String(),
      submissions: existing.submissions,
    );
    _claimsByBillId[billId] = closed;
    await _notifyBillSync(
      billId,
      claimStatus: 'CLOSED',
      nextVersion: closed.billVersion,
    );
    return closed;
  }

  @override
  Future<ClaimRequestDto?> getBillClaims(String billId) async =>
      _claimsByBillId[billId];

  @override
  Future<ClaimRequestDto?> getClaimRequestById(String requestId) async =>
      _claimsByBillId.values.where((cr) => cr.id == requestId).firstOrNull;

  @override
  Future<ClaimRequestDto> submitClaimByRequestId(
    String claimRequestId, {
    required int expectedContentVersion,
    required List<String> selectedItemIds,
    bool notUsed = false,
    required String idempotencyKey,
  }) async {
    final entry = _claimsByBillId.entries
        .where((e) => e.value.id == claimRequestId)
        .firstOrNull;
    if (entry == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy yêu cầu khai phần.',
      );
    }
    final cr = entry.value;
    if (!cr.isOpen) {
      throw const ApiError(
        statusCode: 409,
        code: 'INVALID_STATE_TRANSITION',
        message: 'Đợt khai phần đã đóng.',
      );
    }
    if (cr.billContentVersion != expectedContentVersion) {
      throw const ApiError(
        statusCode: 409,
        code: 'CONTENT_VERSION_CONFLICT',
        message: 'Nội dung hóa đơn đã thay đổi. Vui lòng tải lại.',
      );
    }
    final cleanIds = notUsed ? const <String>[] : selectedItemIds;
    final sub = ClaimSubmissionDto(
      id: '01930000-0000-7000-8350-${(++_seq).toString().padLeft(12, '0')}',
      claimRequestId: cr.id,
      billId: cr.billId,
      memberId: currentUserId,
      memberName: currentDisplayName,
      billContentVersion: expectedContentVersion,
      selectedItemIds: cleanIds,
      notUsed: notUsed || cleanIds.isEmpty,
      status: 'PENDING',
      submittedAt: DateTime.now().toUtc().toIso8601String(),
    );
    final updatedSubs = [
      sub,
      for (final s in cr.submissions)
        if (s.memberId == currentUserId && s.status == 'PENDING')
          ClaimSubmissionDto(
            id: s.id,
            claimRequestId: s.claimRequestId,
            billId: s.billId,
            memberId: s.memberId,
            memberName: s.memberName,
            billContentVersion: s.billContentVersion,
            selectedItemIds: s.selectedItemIds,
            notUsed: s.notUsed,
            status: 'SUPERSEDED',
            submittedAt: s.submittedAt,
          )
        else
          s,
    ];
    final updatedCr = ClaimRequestDto(
      id: cr.id,
      billId: cr.billId,
      billVersion: cr.billVersion,
      billContentVersion: cr.billContentVersion,
      status: cr.status,
      createdAt: cr.createdAt,
      closedAt: cr.closedAt,
      submissions: updatedSubs,
    );
    _claimsByBillId[entry.key] = updatedCr;
    final bill = await readBillDetail?.call(cr.billId);
    if (bill != null && bill.ownerId != currentUserId) {
      onNotification?.call(
        userId: bill.ownerId,
        eventType: 'CLAIM_SUBMITTED',
        resourceType: 'BILL',
        resourceId: cr.billId,
        title: '$currentDisplayName đã gửi lựa chọn món',
        body: '${bill.title} · Nhấn để duyệt và chia bill',
      );
    }
    return updatedCr;
  }

  @override
  Future<ProposalReviewResultDto> reviewProposal(
    String proposalId, {
    required String action,
    int? expectedVersion,
    int? expectedContentVersion,
    String? rejectReason,
    required String idempotencyKey,
  }) async {
    for (final entry in _claimsByBillId.entries) {
      final cr = entry.value;
      final idx = cr.submissions.indexWhere((s) => s.id == proposalId);
      if (idx == -1) continue;
      final target = cr.submissions[idx];
      final syncedBill = await readBillDetail?.call(cr.billId);
      if (syncedBill != null && syncedBill.ownerId != currentUserId) {
        throw const ApiError(
          statusCode: 403,
          code: 'FORBIDDEN',
          message:
              'Chỉ chủ hóa đơn mới có quyền duyệt hoặc từ chối đề nghị khai phần.',
        );
      }
      if (target.status != 'PENDING') {
        throw const ApiError(
          statusCode: 409,
          code: 'INVALID_STATE_TRANSITION',
          message: 'Chỉ có thể xử lý đề nghị đang ở trạng thái PENDING.',
        );
      }
      if (expectedContentVersion != null &&
          target.billContentVersion != expectedContentVersion) {
        throw const ApiError(
          statusCode: 409,
          code: 'CONTENT_VERSION_CONFLICT',
          message: 'Đề nghị này thuộc phiên bản nội dung cũ của hóa đơn.',
        );
      }
      if (syncedBill != null &&
          expectedVersion != null &&
          syncedBill.version != expectedVersion) {
        throw ApiError(
          statusCode: 409,
          code: 'VERSION_CONFLICT',
          message: 'Hóa đơn đã được cập nhật từ thiết bị khác. Vui lòng tải lại.',
          details: {'current_version': syncedBill.version},
        );
      }
      final act = action.toUpperCase();
      if (act == 'REJECT' && (rejectReason == null || rejectReason.trim().isEmpty)) {
        throw const ApiError(
          statusCode: 422,
          code: 'VALIDATION_ERROR',
          message: 'Lý do từ chối không được để trống.',
        );
      }
      final nextStatus = act == 'APPROVE' ? 'APPROVED' : 'REJECTED';
      final baseVersion =
          expectedVersion != null && expectedVersion > cr.billVersion
              ? expectedVersion
              : cr.billVersion;
      final nextBillVersion = baseVersion + 1;
      final updatedSub = ClaimSubmissionDto(
        id: target.id,
        claimRequestId: target.claimRequestId,
        billId: target.billId,
        memberId: target.memberId,
        memberName: target.memberName,
        billContentVersion: target.billContentVersion,
        selectedItemIds: target.selectedItemIds,
        notUsed: target.notUsed,
        status: nextStatus,
        rejectReason: act == 'REJECT' ? rejectReason?.trim() : null,
        submittedAt: target.submittedAt,
        reviewedAt: DateTime.now().toUtc().toIso8601String(),
        reviewedBy: currentUserId,
      );
      final updatedSubs = [...cr.submissions]..[idx] = updatedSub;
      _claimsByBillId[entry.key] = ClaimRequestDto(
        id: cr.id,
        billId: cr.billId,
        billVersion: nextBillVersion,
        billContentVersion: cr.billContentVersion,
        status: cr.status,
        createdAt: cr.createdAt,
        closedAt: cr.closedAt,
        submissions: updatedSubs,
      );
      if (act == 'APPROVE') {
        await _notifyBillSync(
          cr.billId,
          nextVersion: nextBillVersion,
          approvedSubmission: updatedSub,
        );
      }
      return ProposalReviewResultDto(
        proposalId: proposalId,
        billId: cr.billId,
        status: nextStatus,
        rejectReason: updatedSub.rejectReason,
        billVersion: nextBillVersion,
        billContentVersion: cr.billContentVersion,
      );
    }
    throw const ApiError(
      statusCode: 404,
      code: 'NOT_FOUND',
      message: 'Không tìm thấy đề nghị khai phần.',
    );
  }

  @override
  Future<void> leaveGroup(
    String groupId, {
    required String idempotencyKey,
  }) async {
    final g = _groups[groupId];
    if (g == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy nhóm.',
      );
    }
    if (!g.members.any((m) => m.userId == currentUserId)) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Bạn không còn là thành viên của nhóm này.',
      );
    }
    if (g.ownerId == currentUserId && g.members.length > 1) {
      throw const ApiError(
        statusCode: 409,
        code: 'OWNER_CANNOT_LEAVE',
        message: 'Chủ nhóm không thể rời nhóm khi vẫn còn thành viên khác.',
      );
    }
    if (hasBlockingMemberDebt?.call(groupId, currentUserId) == true) {
      throw const ApiError(
        statusCode: 409,
        code: 'MEMBER_HAS_OPEN_DEBT',
        message: 'Không thể rời nhóm khi bạn vẫn còn công nợ chưa tất toán.',
      );
    }
    if (g.ownerId == currentUserId) {
      _groups[groupId] = GroupDetailDto(
        id: g.id,
        name: g.name,
        description: g.description,
        ownerId: g.ownerId,
        isArchived: true,
        version: g.version + 1,
        createdAt: g.createdAt,
        members: g.members,
        pendingInvitations: g.pendingInvitations,
      );
      return;
    }
    final updated = GroupDetailDto(
      id: g.id,
      name: g.name,
      description: g.description,
      ownerId: g.ownerId,
      isArchived: g.isArchived,
      version: g.version + 1,
      createdAt: g.createdAt,
      members: g.members.where((m) => m.userId != currentUserId).toList(),
      pendingInvitations: g.pendingInvitations,
    );
    _groups[groupId] = updated;
    onGroupChanged?.call(updated);
  }

  @override
  Future<void> removeMember(
    String groupId,
    String memberUserId, {
    required String idempotencyKey,
  }) async {
    final g = _groups[groupId];
    if (g == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy nhóm.',
      );
    }
    if (g.ownerId != currentUserId) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Chỉ chủ nhóm mới có quyền gỡ thành viên.',
      );
    }
    if (memberUserId == g.ownerId) {
      throw const ApiError(
        statusCode: 409,
        code: 'CANNOT_REMOVE_OWNER',
        message: 'Không thể gỡ chủ nhóm khỏi nhóm.',
      );
    }
    if (!g.members.any((m) => m.userId == memberUserId)) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy thành viên trong nhóm.',
      );
    }
    if (hasBlockingMemberDebt?.call(groupId, memberUserId) == true) {
      throw const ApiError(
        statusCode: 409,
        code: 'MEMBER_HAS_OPEN_DEBT',
        message:
            'Không thể gỡ thành viên khi họ vẫn còn công nợ chưa tất toán.',
      );
    }
    final updated = GroupDetailDto(
      id: g.id,
      name: g.name,
      description: g.description,
      ownerId: g.ownerId,
      isArchived: g.isArchived,
      version: g.version + 1,
      createdAt: g.createdAt,
      members: g.members.where((m) => m.userId != memberUserId).toList(),
      pendingInvitations: g.pendingInvitations,
    );
    _groups[groupId] = updated;
    onGroupChanged?.call(updated);
    onNotification?.call(
      userId: memberUserId,
      eventType: 'GROUP_MEMBER_REMOVED',
      resourceType: 'GROUP',
      resourceId: groupId,
      title: 'Bạn đã được gỡ khỏi nhóm',
      body: g.name,
    );
  }

  /// Test helper to seed an active or expired invite code for [groupId].
  void seedInviteCode(
    String groupId, {
    required String code,
    DateTime? expiresAt,
  }) {
    _inviteCodesByGroupId[groupId] = (
      code: normalizeGroupInviteCode(code),
      expiresAt:
          (expiresAt ?? DateTime.now().toUtc().add(const Duration(days: 7)))
              .toUtc(),
      groupId: groupId,
    );
  }

  String _mintInviteCode() {
    var seed = (++_seq * 2654435761) ^ DateTime.now().microsecondsSinceEpoch;
    final buf = StringBuffer();
    for (var i = 0; i < 8; i++) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      buf.write(_inviteAlphabet[seed % _inviteAlphabet.length]);
    }
    return buf.toString();
  }

  @override
  Future<GroupInviteCodeDto> getOrCreateInviteCode(
    String groupId, {
    required String idempotencyKey,
  }) async {
    final g = _groups[groupId];
    if (g == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy nhóm.',
      );
    }
    if (g.ownerId != currentUserId) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Chỉ chủ nhóm mới có quyền tạo mã mời nhóm.',
      );
    }
    if (g.isArchived) {
      throw const ApiError(
        statusCode: 409,
        code: 'GROUP_ARCHIVED',
        message: 'Nhóm đã được lưu trữ, không thể tạo mã mời.',
      );
    }
    final now = DateTime.now().toUtc();
    final existing = _inviteCodesByGroupId[groupId];
    if (existing != null && existing.expiresAt.isAfter(now)) {
      return GroupInviteCodeDto(
        code: existing.code,
        expiresAt: existing.expiresAt.toIso8601String(),
        groupId: groupId,
      );
    }
    final used = _inviteCodesByGroupId.values.map((e) => e.code).toSet();
    var code = _mintInviteCode();
    while (used.contains(code)) {
      code = _mintInviteCode();
    }
    final expiresAt = now.add(const Duration(days: 7));
    _inviteCodesByGroupId[groupId] = (
      code: code,
      expiresAt: expiresAt,
      groupId: groupId,
    );
    return GroupInviteCodeDto(
      code: code,
      expiresAt: expiresAt.toIso8601String(),
      groupId: groupId,
    );
  }

  @override
  Future<JoinGroupByCodeResultDto> joinGroupByCode({
    required String code,
    required String idempotencyKey,
  }) async {
    final normalized = normalizeGroupInviteCode(code);
    if (normalized.isEmpty) {
      throw const ApiError(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Mã mời nhóm không được để trống.',
      );
    }
    if (normalized.length > 32) {
      throw const ApiError(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Mã mời nhóm không hợp lệ.',
      );
    }
    final now = DateTime.now().toUtc();
    final match = _inviteCodesByGroupId.values
        .where((e) => e.code == normalized && e.expiresAt.isAfter(now))
        .firstOrNull;
    if (match == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Mã mời nhóm không hợp lệ hoặc đã hết hạn.',
      );
    }
    final g = _groups[match.groupId];
    if (g == null || g.isArchived) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Mã mời nhóm không hợp lệ hoặc đã hết hạn.',
      );
    }

    final existingMember =
        g.members.where((m) => m.userId == currentUserId).firstOrNull;
    final nowIso = now.toIso8601String();
    for (final entry in _invitations.entries.toList()) {
      final inv = entry.value;
      if (inv.groupId == g.id &&
          inv.inviteeUserId == currentUserId &&
          inv.status == 'PENDING') {
        _invitations[entry.key] = GroupInvitationDto(
          id: inv.id,
          groupId: inv.groupId,
          groupName: inv.groupName,
          inviterId: inv.inviterId,
          inviterName: inv.inviterName,
          inviteeUserId: inv.inviteeUserId,
          inviteeEmail: inv.inviteeEmail,
          inviteeDisplayName: inv.inviteeDisplayName,
          status: 'ACCEPTED',
          createdAt: inv.createdAt,
          respondedAt: nowIso,
        );
      }
    }

    if (existingMember != null) {
      return JoinGroupByCodeResultDto(
        groupId: g.id,
        groupName: g.name,
        role: existingMember.role,
        alreadyMember: true,
        group: g,
      );
    }

    final emailEntry = _knownUsersByEmail.entries
        .where((e) => e.value.$1 == currentUserId)
        .firstOrNull;
    final resolvedName = currentDisplayName.trim().isNotEmpty
        ? currentDisplayName.trim()
        : (emailEntry?.value.$2 ?? 'Thành viên');
    final updatedGroup = GroupDetailDto(
      id: g.id,
      name: g.name,
      description: g.description,
      ownerId: g.ownerId,
      isArchived: g.isArchived,
      version: g.version + 1,
      createdAt: g.createdAt,
      members: [
        ...g.members,
        GroupMemberDto(
          userId: currentUserId,
          displayName: resolvedName,
          email: emailEntry?.key ?? '',
          role: 'MEMBER',
          joinedAt: nowIso,
        ),
      ],
      pendingInvitations: g.pendingInvitations,
    );
    _groups[g.id] = updatedGroup;
    onGroupChanged?.call(updatedGroup);
    return JoinGroupByCodeResultDto(
      groupId: updatedGroup.id,
      groupName: updatedGroup.name,
      role: 'MEMBER',
      alreadyMember: false,
      group: updatedGroup,
    );
  }
}
