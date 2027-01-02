import '../../../shared/data_envelope.dart';
import 'group_models.dart';

/// Repository contract for Groups, Invitations & Claims (FE3 / HD04 §2–3).
abstract class GroupRepository {
  Future<DataEnvelope<List<GroupDetailDto>>> listGroups();

  Future<DataEnvelope<GroupDetailDto>> getGroup(String groupId);

  Future<GroupDetailDto> createGroup({
    required String name,
    String? description,
    required String idempotencyKey,
  });

  Future<GroupDetailDto> updateGroup(
    String groupId, {
    required int expectedVersion,
    String? name,
    String? description,
    required String idempotencyKey,
  });

  Future<GroupInvitationDto> inviteMember(
    String groupId, {
    required String email,
    required String idempotencyKey,
  });

  Future<DataEnvelope<List<GroupInvitationDto>>> listIncomingInvitations();

  Future<GroupInvitationDto> respondInvitation(
    String invitationId, {
    required String action,
    required String idempotencyKey,
  });

  Future<ClaimRequestDto> openClaimRequest(
    String billId, {
    int? expectedVersion,
    required String idempotencyKey,
  });

  Future<void> approveAllClaims(
    String billId, {
    required int expectedVersion,
    required int expectedContentVersion,
    required List<String> expectedPendingIds,
    required bool finalize,
    required String idempotencyKey,
  });

  Future<ClaimRequestDto> closeClaimRequest(
    String billId, {
    int? expectedVersion,
    required String idempotencyKey,
  });

  /// Returns `null` when the bill exists and is accessible, but no claim request
  /// has been opened yet (`404` on `/bills/{bill_id}/claims`).
  Future<ClaimRequestDto?> getBillClaims(String billId);

  /// Fetches a specific claim request by ID (falls back to `null` on `404`).
  Future<ClaimRequestDto?> getClaimRequestById(String requestId);

  Future<ClaimRequestDto> submitClaimByRequestId(
    String claimRequestId, {
    required int expectedContentVersion,
    required List<String> selectedItemIds,
    bool notUsed = false,
    required String idempotencyKey,
  });

  Future<ProposalReviewResultDto> reviewProposal(
    String proposalId, {
    required String action,
    int? expectedVersion,
    int? expectedContentVersion,
    String? rejectReason,
    required String idempotencyKey,
  });

  Future<void> leaveGroup(
    String groupId, {
    required String idempotencyKey,
  });

  Future<void> removeMember(
    String groupId,
    String memberUserId, {
    required String idempotencyKey,
  });

  Future<GroupInviteCodeDto> getOrCreateInviteCode(
    String groupId, {
    required String idempotencyKey,
  });

  Future<JoinGroupByCodeResultDto> joinGroupByCode({
    required String code,
    required String idempotencyKey,
  });
}
