import '../../../core/network/api_error.dart';
import '../../../shared/data_envelope.dart';
import '../../bills/data/bill_fixtures.dart';
import '../domain/group_models.dart';
import '../domain/group_repository.dart';

/// In-memory [GroupRepository] for `--dart-define=EXMA_DEMO_MOCK=true` & widget tests.
class MockGroupRepository implements GroupRepository {
  static const maiId = '01930000-0000-7000-8000-000000000004';
  static const defaultClaimRequestId = '01930000-0000-7000-8340-000000000001';

  final Map<String, GroupDetailDto> _groups = {};
  final Map<String, GroupInvitationDto> _invitations = {};
  final Map<String, ClaimRequestDto> _claimsByBillId = {};
  int _seq = 10;

  String currentUserId;
  String currentDisplayName;

  MockGroupRepository({
    this.currentUserId = BillFixtures.an,
    this.currentDisplayName = 'An',
    List<GroupDetailDto>? initialGroups,
    List<GroupInvitationDto>? initialInvitations,
    Map<String, ClaimRequestDto>? initialClaimsByBillId,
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
          displayName: currentDisplayName,
          email: '$currentUserId@example.com',
          role: 'OWNER',
          joinedAt: now,
        ),
      ],
    );
    _groups[id] = created;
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
    final target = _knownUsersByEmail[email.trim().toLowerCase()];
    if (target == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy người dùng hợp lệ để mời.',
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
      status: 'PENDING',
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    _invitations[inv.id] = inv;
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
        _groups[inv.groupId] = GroupDetailDto(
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
              email: emailEntry?.key ?? '$currentUserId@example.com',
              role: 'MEMBER',
              joinedAt: now,
            ),
          ],
        );
      }
    }
    return updatedInv;
  }

  @override
  Future<ClaimRequestDto> openClaimRequest(
    String billId, {
    int? expectedVersion,
    required String idempotencyKey,
  }) async {
    final existing = _claimsByBillId[billId];
    if (existing != null && existing.isOpen) return existing;
    final created = ClaimRequestDto(
      id: existing == null
          ? defaultClaimRequestId
          : '01930000-0000-7000-8340-${(++_seq).toString().padLeft(12, '0')}',
      billId: billId,
      billVersion: (expectedVersion ?? 1) + 1,
      billContentVersion: existing?.billContentVersion ?? 1,
      status: 'OPEN',
      createdAt: DateTime.now().toUtc().toIso8601String(),
      submissions: existing?.submissions ?? const [],
    );
    _claimsByBillId[billId] = created;
    return created;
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
    final closed = ClaimRequestDto(
      id: existing.id,
      billId: existing.billId,
      billVersion: existing.billVersion + 1,
      billContentVersion: existing.billContentVersion,
      status: 'CLOSED',
      createdAt: existing.createdAt,
      closedAt: DateTime.now().toUtc().toIso8601String(),
      submissions: existing.submissions,
    );
    _claimsByBillId[billId] = closed;
    return closed;
  }

  @override
  Future<ClaimRequestDto?> getBillClaims(String billId) async =>
      _claimsByBillId[billId];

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
      final act = action.toUpperCase();
      if (act == 'REJECT' && (rejectReason == null || rejectReason.trim().isEmpty)) {
        throw const ApiError(
          statusCode: 422,
          code: 'VALIDATION_ERROR',
          message: 'Lý do từ chối không được để trống.',
        );
      }
      final nextStatus = act == 'APPROVE' ? 'APPROVED' : 'REJECTED';
      final nextBillVersion = cr.billVersion + 1;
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
}
