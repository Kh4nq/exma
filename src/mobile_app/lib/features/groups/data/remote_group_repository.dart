import 'dart:io';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/storage/exma_local_db.dart';
import '../../../shared/data_envelope.dart';
import '../domain/group_models.dart';
import '../domain/group_repository.dart';

/// Account REST implementation for Groups, Invitations, and Claims (HD04 §2–3).
class RemoteGroupRepository implements GroupRepository {
  final ApiClient _client;
  final AccountReadCacheStore? _cacheStore;
  final String? _userId;
  final String? Function()? _activeUserId;
  final bool Function()? _isSessionActiveOverride;

  const RemoteGroupRepository(
    this._client, {
    AccountReadCacheStore? cacheStore,
    String? userId,
    String? Function()? activeUserId,
    bool Function()? isSessionActive,
  })  : _cacheStore = cacheStore,
        _userId = userId,
        _activeUserId = activeUserId,
        _isSessionActiveOverride = isSessionActive;

  bool get _hasSessionGuard =>
      _activeUserId != null || _isSessionActiveOverride != null;

  bool get _isSessionActive {
    final activeGuard = _isSessionActiveOverride;
    if (activeGuard != null && !activeGuard()) return false;
    final resolver = _activeUserId;
    if (resolver != null) {
      return _userId != null && _userId.isNotEmpty && resolver() == _userId;
    }
    return true;
  }

  void _ensureSessionActive() {
    if (!_isSessionActive) {
      throw const ApiError(
        statusCode: 401,
        code: 'SESSION_CHANGED',
        message: 'Phiên đăng nhập đã thay đổi. Vui lòng thử lại.',
      );
    }
  }

  bool get _canUseCache =>
      _cacheStore != null &&
      _userId != null &&
      _userId.isNotEmpty &&
      _isSessionActive;

  bool _isOfflineError(Object error) {
    if (error is SocketException) return true;
    if (error is NetworkUncertainException) return true;
    if (error is ApiError) {
      return error.code == 'NETWORK_ERROR' || error.code == 'OFFLINE';
    }
    return false;
  }

  bool _isSessionChangedError(Object error) =>
      error is ApiError && error.code == 'SESSION_CHANGED';

  @override
  Future<DataEnvelope<List<GroupDetailDto>>> listGroups() async {
    if (_hasSessionGuard) _ensureSessionActive();
    final startEpoch = _canUseCache
        ? await _cacheStore!.readGroupCacheEpoch(userId: _userId!)
        : 0;
    if (_hasSessionGuard) _ensureSessionActive();
    try {
      final res = await _client.get('/groups');
      if (_hasSessionGuard) _ensureSessionActive();
      final raw = (res.data['items'] as List?) ?? const [];
      final groups = raw
          .map((e) => GroupDetailDto.fromJson(e as Map<String, dynamic>))
          .where((g) => !g.isArchived)
          .toList();
      if (_canUseCache) {
        try {
          await _cacheStore!.putGroupListSnapshot(
            userId: _userId!,
            groups: groups.map((g) => g.toJson()).toList(),
            fetchedAt: res.serverTime,
            expectedEpoch: startEpoch,
          );
        } catch (_) {}
      }
      if (_hasSessionGuard) _ensureSessionActive();
      return DataEnvelope(data: groups, fetchedAt: res.serverTime);
    } catch (error) {
      if (_isSessionChangedError(error)) rethrow;
      if (_hasSessionGuard && !_isSessionActive) _ensureSessionActive();
      if (_canUseCache && _isOfflineError(error)) {
        Map<String, dynamic>? cached;
        try {
          cached = await _cacheStore!.get(
            userId: _userId!,
            entityType: 'GROUP_LIST',
            entityId: 'my_groups',
          );
        } catch (_) {}
        if (_hasSessionGuard) _ensureSessionActive();
        if (cached != null) {
          try {
            final payload = cached['payload'] as Map<String, dynamic>;
            final items = ((payload['items'] as List?) ?? const [])
                .map((e) => GroupDetailDto.fromJson(e as Map<String, dynamic>))
                .toList();
            return DataEnvelope(
              data: items,
              isFromStaleCache: true,
              fetchedAt: cached['fetched_at'] as DateTime?,
            );
          } catch (_) {}
        }
      }
      rethrow;
    }
  }

  @override
  Future<DataEnvelope<GroupDetailDto>> getGroup(String groupId) async {
    if (_hasSessionGuard) _ensureSessionActive();
    final startEpoch = _canUseCache
        ? await _cacheStore!.readGroupCacheEpoch(userId: _userId!)
        : 0;
    if (_hasSessionGuard) _ensureSessionActive();
    try {
      final res = await _client.get('/groups/$groupId');
      if (_hasSessionGuard) _ensureSessionActive();
      final group = GroupDetailDto.fromJson(res.data);
      if (group.id != groupId) {
        throw const ApiError(
          code: 'INVALID_RESPONSE',
          message: 'Dữ liệu nhóm trả về không khớp. Vui lòng thử lại.',
        );
      }
      if (_canUseCache) {
        try {
          await _cacheStore!.putGroupSnapshot(
            userId: _userId!,
            groupJson: group.toJson(),
            fetchedAt: res.serverTime,
            expectedEpoch: startEpoch,
          );
        } catch (_) {}
      }
      if (_hasSessionGuard) _ensureSessionActive();
      return DataEnvelope(data: group, fetchedAt: res.serverTime);
    } on ApiError catch (e) {
      if (_isSessionChangedError(e)) rethrow;
      if (_hasSessionGuard && !_isSessionActive) _ensureSessionActive();
      if (e.statusCode == 403 || e.statusCode == 404) {
        final applied = await _invalidateGroupCache(
          groupId,
          pruneGroupList: true,
          includeBills: true,
          expectedEpoch: startEpoch,
        );
        if (!applied) {
          await _reconcileGroupMembershipAfterAmbiguousRace(groupId);
        }
        if (_hasSessionGuard && !_isSessionActive) _ensureSessionActive();
      }
      if (_canUseCache && _isOfflineError(e)) {
        final cached = await _readCachedGroup(groupId);
        if (_hasSessionGuard) _ensureSessionActive();
        if (cached != null) return cached;
      }
      rethrow;
    } catch (error) {
      if (_hasSessionGuard && !_isSessionActive) _ensureSessionActive();
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCachedGroup(groupId);
        if (_hasSessionGuard) _ensureSessionActive();
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<DataEnvelope<GroupDetailDto>?> _readCachedGroup(String groupId) async {
    try {
      final cached = await _cacheStore!.get(
        userId: _userId!,
        entityType: 'GROUP',
        entityId: groupId,
      );
      if (!_isSessionActive) return null;
      if (cached == null) return null;
      return DataEnvelope(
        data: GroupDetailDto.fromJson(cached['payload'] as Map<String, dynamic>),
        isFromStaleCache: true,
        fetchedAt: cached['fetched_at'] as DateTime?,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<GroupDetailDto> createGroup({
    required String name,
    String? description,
    required String idempotencyKey,
  }) async {
    _ensureSessionActive();
    final trimmedDesc = description?.trim();
    final res = await _client.post(
      '/groups',
      idempotencyKey: idempotencyKey,
      body: {
        'name': name.trim(),
        if (trimmedDesc != null && trimmedDesc.isNotEmpty)
          'description': trimmedDesc,
      },
    );
    _ensureSessionActive();
    return GroupDetailDto.fromJson(res.data);
  }

  @override
  Future<GroupDetailDto> updateGroup(
    String groupId, {
    required int expectedVersion,
    String? name,
    String? description,
    required String idempotencyKey,
  }) async {
    _ensureSessionActive();
    final res = await _client.patch(
      '/groups/$groupId',
      idempotencyKey: idempotencyKey,
      body: {
        'expected_version': expectedVersion,
        if (name != null) 'name': name.trim(),
        'description': description?.trim(),
      },
    );
    _ensureSessionActive();
    return GroupDetailDto.fromJson(res.data);
  }

  @override
  Future<GroupInvitationDto> inviteMember(
    String groupId, {
    required String email,
    required String idempotencyKey,
  }) async {
    _ensureSessionActive();
    final res = await _client.post(
      '/groups/$groupId/invitations',
      idempotencyKey: idempotencyKey,
      body: {'email': email.trim().toLowerCase()},
    );
    _ensureSessionActive();
    return GroupInvitationDto.fromJson(res.data);
  }

  @override
  Future<DataEnvelope<List<GroupInvitationDto>>> listIncomingInvitations() async {
    if (_hasSessionGuard) _ensureSessionActive();
    final res = await _client.get('/invitations/incoming');
    if (_hasSessionGuard) _ensureSessionActive();
    final raw = (res.data['items'] as List?) ?? const [];
    final items = raw
        .map((e) => GroupInvitationDto.fromJson(e as Map<String, dynamic>))
        .toList();
    return DataEnvelope(data: items, fetchedAt: res.serverTime);
  }

  @override
  Future<GroupInvitationDto> respondInvitation(
    String invitationId, {
    required String action,
    required String idempotencyKey,
  }) async {
    _ensureSessionActive();
    final res = await _client.post(
      '/invitations/$invitationId/respond',
      idempotencyKey: idempotencyKey,
      body: {'action': action.toUpperCase()},
    );
    _ensureSessionActive();
    return GroupInvitationDto.fromJson(res.data);
  }

  @override
  Future<ClaimRequestDto> openClaimRequest(
    String billId, {
    int? expectedVersion,
    required String idempotencyKey,
  }) async {
    if (_hasSessionGuard) _ensureSessionActive();
    final res = await _client.post(
      '/bills/$billId/claim-requests',
      idempotencyKey: idempotencyKey,
      body: {
        if (expectedVersion != null) 'expected_version': expectedVersion,
      },
    );
    if (_hasSessionGuard) _ensureSessionActive();
    return ClaimRequestDto.fromJson(res.data);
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
    if (_hasSessionGuard) _ensureSessionActive();
    await _client.post('/bills/$billId/claims/approve-all',
        idempotencyKey: idempotencyKey,
        body: {
          'expected_version': expectedVersion,
          'expected_content_version': expectedContentVersion,
          'expected_pending_ids': expectedPendingIds,
          'close_collection': finalize,
          'confirm_bill': finalize,
        });
    if (_hasSessionGuard) _ensureSessionActive();
  }

  @override
  Future<ClaimRequestDto> closeClaimRequest(
    String billId, {
    int? expectedVersion,
    required String idempotencyKey,
  }) async {
    if (_hasSessionGuard) _ensureSessionActive();
    final res = await _client.post(
      '/bills/$billId/claim-requests/close',
      idempotencyKey: idempotencyKey,
      body: {
        if (expectedVersion != null) 'expected_version': expectedVersion,
      },
    );
    if (_hasSessionGuard) _ensureSessionActive();
    return ClaimRequestDto.fromJson(res.data);
  }

  @override
  Future<ClaimRequestDto?> getBillClaims(String billId) async {
    if (_hasSessionGuard) _ensureSessionActive();
    try {
      final res = await _client.get('/bills/$billId/claims');
      if (_hasSessionGuard) _ensureSessionActive();
      return ClaimRequestDto.fromJson(res.data);
    } on ApiError catch (e) {
      if (_hasSessionGuard && !_isSessionActive) _ensureSessionActive();
      if (e.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<ClaimRequestDto?> getClaimRequestById(String requestId) async {
    if (_hasSessionGuard) _ensureSessionActive();
    try {
      final res = await _client.get('/claim-requests/$requestId');
      if (_hasSessionGuard) _ensureSessionActive();
      return ClaimRequestDto.fromJson(res.data);
    } on ApiError catch (e) {
      if (_hasSessionGuard && !_isSessionActive) _ensureSessionActive();
      if (e.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<ClaimRequestDto> submitClaimByRequestId(
    String claimRequestId, {
    required int expectedContentVersion,
    required List<String> selectedItemIds,
    bool notUsed = false,
    required String idempotencyKey,
  }) async {
    if (_hasSessionGuard) _ensureSessionActive();
    final cleanIds = notUsed ? const <String>[] : selectedItemIds;
    final res = await _client.post(
      '/claim-requests/$claimRequestId/proposals',
      idempotencyKey: idempotencyKey,
      body: {
        'expected_content_version': expectedContentVersion,
        'selected_item_ids': cleanIds,
        'not_used': notUsed || cleanIds.isEmpty,
      },
    );
    if (_hasSessionGuard) _ensureSessionActive();
    return ClaimRequestDto.fromJson(res.data);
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
    if (_hasSessionGuard) _ensureSessionActive();
    final trimmedReason = rejectReason?.trim();
    final res = await _client.post(
      '/claim-proposals/$proposalId/review',
      idempotencyKey: idempotencyKey,
      body: {
        'action': action.toUpperCase(),
        if (expectedVersion != null) 'expected_version': expectedVersion,
        if (expectedContentVersion != null)
          'expected_content_version': expectedContentVersion,
        if (trimmedReason != null && trimmedReason.isNotEmpty)
          'reject_reason': trimmedReason,
      },
    );
    if (_hasSessionGuard) _ensureSessionActive();
    return ProposalReviewResultDto.fromJson(res.data);
  }

  Future<bool> _invalidateGroupCache(
    String groupId, {
    bool invalidateGroupList = false,
    bool pruneGroupList = false,
    bool includeBills = false,
    int? expectedEpoch,
  }) async {
    if (!_canUseCache) return true;
    try {
      return await _cacheStore!.evictGroupMembershipCache(
        userId: _userId!,
        groupId: groupId,
        invalidateGroupList: invalidateGroupList,
        pruneGroupList: pruneGroupList,
        includeBills: includeBills,
        expectedEpoch: expectedEpoch,
      );
    } catch (_) {
      return true;
    }
  }

  Future<void> _reconcileGroupMembershipAfterAmbiguousRace(
    String groupId,
  ) async {
    if (!_canUseCache) return;
    try {
      final reconcileEpoch =
          await _cacheStore!.readGroupCacheEpoch(userId: _userId!);
      if (!_canUseCache) return;
      final res = await _client.get('/groups');
      if (!_canUseCache) return;
      final raw = (res.data['items'] as List?) ?? const [];
      final groups = raw
          .map((e) => GroupDetailDto.fromJson(e as Map<String, dynamic>))
          .where((g) => !g.isArchived)
          .toList();
      await _cacheStore.putGroupListSnapshot(
        userId: _userId,
        groups: groups.map((g) => g.toJson()).toList(),
        fetchedAt: res.serverTime,
        expectedEpoch: reconcileEpoch,
        evictAbsentGroupId: groupId,
        includeBillsOnEvict: true,
      );
    } catch (_) {
      // Offline or transient failure: keep latest committed cache state
      // intact instead of guessing.
    }
  }

  @override
  Future<void> leaveGroup(
    String groupId, {
    required String idempotencyKey,
  }) async {
    _ensureSessionActive();
    final startEpoch = _canUseCache
        ? await _cacheStore!.readGroupCacheEpoch(userId: _userId!)
        : 0;
    _ensureSessionActive();
    await _client.post(
      '/groups/$groupId/leave',
      idempotencyKey: idempotencyKey,
      body: const <String, dynamic>{},
    );
    _ensureSessionActive();
    final applied = await _invalidateGroupCache(
      groupId,
      pruneGroupList: true,
      includeBills: true,
      expectedEpoch: startEpoch,
    );
    if (!applied) {
      await _reconcileGroupMembershipAfterAmbiguousRace(groupId);
    }
    _ensureSessionActive();
  }

  @override
  Future<void> removeMember(
    String groupId,
    String memberUserId, {
    required String idempotencyKey,
  }) async {
    _ensureSessionActive();
    final startEpoch = _canUseCache
        ? await _cacheStore!.readGroupCacheEpoch(userId: _userId!)
        : 0;
    _ensureSessionActive();
    await _client.delete(
      '/groups/$groupId/members/$memberUserId',
      idempotencyKey: idempotencyKey,
    );
    _ensureSessionActive();
    final removedSelf = memberUserId == _userId;
    final applied = await _invalidateGroupCache(
      groupId,
      invalidateGroupList: !removedSelf,
      pruneGroupList: removedSelf,
      includeBills: removedSelf,
      expectedEpoch: startEpoch,
    );
    if (!applied) {
      await _reconcileGroupMembershipAfterAmbiguousRace(groupId);
    }
    _ensureSessionActive();
  }

  @override
  Future<GroupInviteCodeDto> getOrCreateInviteCode(
    String groupId, {
    required String idempotencyKey,
  }) async {
    _ensureSessionActive();
    final startEpoch = _canUseCache
        ? await _cacheStore!.readGroupCacheEpoch(userId: _userId!)
        : 0;
    _ensureSessionActive();
    try {
      final res = await _client.post(
        '/groups/$groupId/invite-code',
        idempotencyKey: idempotencyKey,
        body: const <String, dynamic>{},
      );
      _ensureSessionActive();
      final dto = GroupInviteCodeDto.fromJson(res.data);
      if (dto.groupId != groupId || dto.code.isEmpty) {
        throw const ApiError(
          code: 'INVALID_RESPONSE',
          message: 'Mã mời nhóm trả về không khớp. Vui lòng thử lại.',
        );
      }
      return dto;
    } on ApiError catch (e) {
      if (_isSessionChangedError(e)) rethrow;
      _ensureSessionActive();
      if (e.statusCode == 404) {
        final applied = await _invalidateGroupCache(
          groupId,
          pruneGroupList: true,
          includeBills: true,
          expectedEpoch: startEpoch,
        );
        if (!applied) {
          await _reconcileGroupMembershipAfterAmbiguousRace(groupId);
        }
        _ensureSessionActive();
      }
      rethrow;
    }
  }

  @override
  Future<JoinGroupByCodeResultDto> joinGroupByCode({
    required String code,
    required String idempotencyKey,
  }) async {
    _ensureSessionActive();
    final startEpoch = _canUseCache
        ? await _cacheStore!.readGroupCacheEpoch(userId: _userId!)
        : 0;
    _ensureSessionActive();
    final normalized = normalizeGroupInviteCode(code);
    final res = await _client.post(
      '/groups/join-by-code',
      idempotencyKey: idempotencyKey,
      body: {'code': normalized},
    );
    _ensureSessionActive();
    final result = JoinGroupByCodeResultDto.fromJson(res.data);
    if (result.groupId.trim().isEmpty || result.group.id != result.groupId) {
      throw const ApiError(
        code: 'INVALID_RESPONSE',
        message: 'Phản hồi tham gia nhóm không hợp lệ. Vui lòng thử lại.',
      );
    }
    if (_canUseCache && !result.group.isArchived) {
      try {
        final applied = await _cacheStore!.upsertJoinedGroupCache(
          userId: _userId!,
          groupJson: result.group.toJson(),
          fetchedAt: res.serverTime,
          expectedEpoch: startEpoch,
        );
        if (!applied) {
          await _reconcileGroupMembershipAfterAmbiguousRace(result.group.id);
        }
      } catch (_) {}
    }
    _ensureSessionActive();
    return result;
  }
}
