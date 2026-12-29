/// Domain DTOs for Groups, Invitations, and Claims (FE3 / HD04 §2–3).
class GroupMemberDto {
  final String userId;
  final String displayName;
  final String email;
  final String role; // OWNER | MEMBER
  final String joinedAt;

  const GroupMemberDto({
    required this.userId,
    required this.displayName,
    required this.email,
    required this.role,
    required this.joinedAt,
  });

  bool get isOwner => role.toUpperCase() == 'OWNER';

  factory GroupMemberDto.fromJson(Map<String, dynamic> json) => GroupMemberDto(
        userId: json['user_id'] as String,
        displayName: (json['display_name'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        role: (json['role'] as String?) ?? 'MEMBER',
        joinedAt: (json['joined_at'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'display_name': displayName,
        'email': email,
        'role': role,
        'joined_at': joinedAt,
      };
}

class GroupInvitationDto {
  final String id;
  final String groupId;
  final String groupName;
  final String inviterId;
  final String inviterName;
  final String inviteeUserId;
  final String? inviteeEmail;
  final String? inviteeDisplayName;
  final String status; // PENDING | ACCEPTED | DECLINED
  final String createdAt;
  final String? respondedAt;

  const GroupInvitationDto({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.inviterId,
    required this.inviterName,
    required this.inviteeUserId,
    this.inviteeEmail,
    this.inviteeDisplayName,
    required this.status,
    required this.createdAt,
    this.respondedAt,
  });

  factory GroupInvitationDto.fromJson(Map<String, dynamic> json) =>
      GroupInvitationDto(
        id: json['id'] as String,
        groupId: json['group_id'] as String,
        groupName: (json['group_name'] as String?) ?? '',
        inviterId: json['inviter_id'] as String,
        inviterName: (json['inviter_name'] as String?) ?? '',
        inviteeUserId: json['invitee_user_id'] as String,
        inviteeEmail:
            (json['invitee_email'] as String?) ?? (json['email'] as String?),
        inviteeDisplayName: (json['invitee_display_name'] as String?) ??
            (json['invitee_name'] as String?),
        status: (json['status'] as String?) ?? 'PENDING',
        createdAt: (json['created_at'] as String?) ?? '',
        respondedAt: json['responded_at'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'group_id': groupId,
        'group_name': groupName,
        'inviter_id': inviterId,
        'inviter_name': inviterName,
        'invitee_user_id': inviteeUserId,
        if (inviteeEmail != null) 'invitee_email': inviteeEmail,
        if (inviteeDisplayName != null)
          'invitee_display_name': inviteeDisplayName,
        'status': status,
        'created_at': createdAt,
        'responded_at': respondedAt,
      };
}

class GroupDetailDto {
  final String id;
  final String name;
  final String? description;
  final String ownerId;
  final bool isArchived;
  final int version;
  final String createdAt;
  final List<GroupMemberDto> members;
  final List<GroupInvitationDto> pendingInvitations;

  const GroupDetailDto({
    required this.id,
    required this.name,
    this.description,
    required this.ownerId,
    this.isArchived = false,
    required this.version,
    required this.createdAt,
    required this.members,
    this.pendingInvitations = const [],
  });

  String get ownerDisplayName {
    for (final m in members) {
      if (m.userId == ownerId || m.isOwner) return m.displayName;
    }
    return ownerId;
  }

  factory GroupDetailDto.fromJson(Map<String, dynamic> json) => GroupDetailDto(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        ownerId: json['owner_id'] as String,
        isArchived: (json['is_archived'] as bool?) ?? false,
        version: (json['version'] as int?) ?? 1,
        createdAt: (json['created_at'] as String?) ?? '',
        members: ((json['members'] as List?) ?? const [])
            .map((e) => GroupMemberDto.fromJson(e as Map<String, dynamic>))
            .toList(),
        pendingInvitations: ((json['pending_invitations'] as List?) ?? const [])
            .map((e) => GroupInvitationDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'owner_id': ownerId,
        'is_archived': isArchived,
        'version': version,
        'created_at': createdAt,
        'members': members.map((m) => m.toJson()).toList(),
        'pending_invitations':
            pendingInvitations.map((i) => i.toJson()).toList(),
      };
}

class ClaimSubmissionDto {
  final String id;
  final String claimRequestId;
  final String billId;
  final String memberId;
  final String memberName;
  final int billContentVersion;
  final List<String> selectedItemIds;
  final bool notUsed;
  final String status; // PENDING | APPROVED | REJECTED | SUPERSEDED
  final String? rejectReason;
  final String submittedAt;
  final String? reviewedAt;
  final String? reviewedBy;

  const ClaimSubmissionDto({
    required this.id,
    required this.claimRequestId,
    required this.billId,
    required this.memberId,
    required this.memberName,
    required this.billContentVersion,
    required this.selectedItemIds,
    this.notUsed = false,
    required this.status,
    this.rejectReason,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
  });

  factory ClaimSubmissionDto.fromJson(Map<String, dynamic> json) {
    final ids = ((json['selected_item_ids'] as List?) ?? const [])
        .map((e) => e as String)
        .toList();
    return ClaimSubmissionDto(
      id: json['id'] as String,
      claimRequestId: json['claim_request_id'] as String,
      billId: json['bill_id'] as String,
      memberId: json['member_id'] as String,
      memberName: (json['member_name'] as String?) ?? '',
      billContentVersion: (json['bill_content_version'] as int?) ?? 1,
      selectedItemIds: ids,
      notUsed: (json['not_used'] as bool?) ?? ids.isEmpty,
      status: (json['status'] as String?) ?? 'PENDING',
      rejectReason: json['reject_reason'] as String?,
      submittedAt: (json['submitted_at'] as String?) ?? '',
      reviewedAt: json['reviewed_at'] as String?,
      reviewedBy: json['reviewed_by'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'claim_request_id': claimRequestId,
        'bill_id': billId,
        'member_id': memberId,
        'member_name': memberName,
        'bill_content_version': billContentVersion,
        'selected_item_ids': selectedItemIds,
        'not_used': notUsed,
        'status': status,
        'reject_reason': rejectReason,
        'submitted_at': submittedAt,
        'reviewed_at': reviewedAt,
        'reviewed_by': reviewedBy,
      };
}

class ClaimRequestDto {
  final String id;
  final String billId;
  final int billVersion;
  final int billContentVersion;
  final String status; // OPEN | CLOSED
  final String createdAt;
  final String? closedAt;
  final List<ClaimSubmissionDto> submissions;

  const ClaimRequestDto({
    required this.id,
    required this.billId,
    required this.billVersion,
    required this.billContentVersion,
    required this.status,
    required this.createdAt,
    this.closedAt,
    required this.submissions,
  });

  bool get isOpen => status.toUpperCase() == 'OPEN';

  factory ClaimRequestDto.fromJson(Map<String, dynamic> json) =>
      ClaimRequestDto(
        id: json['id'] as String,
        billId: json['bill_id'] as String,
        billVersion: (json['bill_version'] as int?) ?? 1,
        billContentVersion: (json['bill_content_version'] as int?) ?? 1,
        status: (json['status'] as String?) ?? 'OPEN',
        createdAt: (json['created_at'] as String?) ?? '',
        closedAt: json['closed_at'] as String?,
        submissions: ((json['submissions'] as List?) ?? const [])
            .map((e) => ClaimSubmissionDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'bill_id': billId,
        'bill_version': billVersion,
        'bill_content_version': billContentVersion,
        'status': status,
        'created_at': createdAt,
        'closed_at': closedAt,
        'submissions': submissions.map((s) => s.toJson()).toList(),
      };
}

class ProposalReviewResultDto {
  final String proposalId;
  final String billId;
  final String status;
  final String? rejectReason;
  final int billVersion;
  final int billContentVersion;

  const ProposalReviewResultDto({
    required this.proposalId,
    required this.billId,
    required this.status,
    this.rejectReason,
    required this.billVersion,
    required this.billContentVersion,
  });

  factory ProposalReviewResultDto.fromJson(Map<String, dynamic> json) =>
      ProposalReviewResultDto(
        proposalId: json['proposal_id'] as String,
        billId: json['bill_id'] as String,
        status: json['status'] as String,
        rejectReason: json['reject_reason'] as String?,
        billVersion: (json['bill_version'] as int?) ?? 1,
        billContentVersion: (json['bill_content_version'] as int?) ?? 1,
      );
}

/// Normalizes a user-entered invite code by trimming, removing whitespace,
/// and converting ASCII letters to uppercase.
String normalizeGroupInviteCode(String raw) =>
    raw.trim().replaceAll(RegExp(r'\s+'), '').toUpperCase();

class GroupInviteCodeDto {
  final String code;
  final String expiresAt;
  final String groupId;

  const GroupInviteCodeDto({
    required this.code,
    required this.expiresAt,
    required this.groupId,
  });

  DateTime? get expiresAtUtc => DateTime.tryParse(expiresAt.trim())?.toUtc();

  bool isExpiredAt(DateTime nowUtc) {
    final exp = expiresAtUtc;
    if (exp == null) return true;
    return !exp.isAfter(nowUtc.toUtc());
  }

  factory GroupInviteCodeDto.fromJson(Map<String, dynamic> json) =>
      GroupInviteCodeDto(
        code: normalizeGroupInviteCode((json['code'] as String?) ?? ''),
        expiresAt: (json['expires_at'] as String?) ?? '',
        groupId: (json['group_id'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'code': code,
        'expires_at': expiresAt,
        'group_id': groupId,
      };
}

class JoinGroupByCodeResultDto {
  final String groupId;
  final String groupName;
  final String role;
  final bool alreadyMember;
  final GroupDetailDto group;

  const JoinGroupByCodeResultDto({
    required this.groupId,
    required this.groupName,
    required this.role,
    required this.alreadyMember,
    required this.group,
  });

  factory JoinGroupByCodeResultDto.fromJson(Map<String, dynamic> json) {
    final group =
        GroupDetailDto.fromJson(json['group'] as Map<String, dynamic>);
    return JoinGroupByCodeResultDto(
      groupId: (json['group_id'] as String?) ?? group.id,
      groupName: (json['group_name'] as String?) ?? group.name,
      role: (json['role'] as String?) ?? 'MEMBER',
      alreadyMember: (json['already_member'] as bool?) ?? false,
      group: group,
    );
  }

  Map<String, dynamic> toJson() => {
        'group_id': groupId,
        'group_name': groupName,
        'role': role,
        'already_member': alreadyMember,
        'group': group.toJson(),
      };
}
