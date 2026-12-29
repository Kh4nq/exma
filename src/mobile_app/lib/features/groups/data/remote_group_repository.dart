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

  const RemoteGroupRepository(
    this._client, {
    AccountReadCacheStore? cacheStore,
    String? userId,
    String? Function()? activeUserId,
  })  : _cacheStore = cacheStore,
        _userId = userId,
        _activeUserId = activeUserId;

  bool get _isSessionActive {
    final resolver = _activeUserId;
    if (resolver == null) return true;
    return _userId != null && _userId.isNotEmpty && resolver() == _userId;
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

  @override
  Future<DataEnvelope<List<GroupDetailDto>>> listGroups() async {
    try {
      final res = await _client.get('/groups');
      final raw = (res.data['items'] as List?) ?? const [];
      final groups = raw
          .map((e) => GroupDetailDto.fromJson(e as Map<String, dynamic>))
          .where((g) => !g.isArchived)
          .toList();
      if (_canUseCache) {
        try {
          final existingList = await _cacheStore!.get(
            userId: _userId!,
            entityType: 'GROUP_LIST',
            entityId: 'my_groups',
          );
          final existingVersion = (existingList?['version'] as int?) ?? 1;
          final existingFetched = existingList?['fetched_at'] as DateTime?;
          final effectiveFetched = existingFetched != null &&
                  res.serverTime.isBefore(existingFetched)
              ? existingFetched
              : res.serverTime;
          await _cacheStore.put(
            userId: _userId,
            entityType: 'GROUP_LIST',
            entityId: 'my_groups',
            payload: {'items': groups.map((g) => g.toJson()).toList()},
            version: existingVersion,
            fetchedAt: effectiveFetched,
          );
          for (final g in groups) {
            await _cacheStore.put(
              userId: _userId,
              entityType: 'GROUP',
              entityId: g.id,
              payload: g.toJson(),
              version: g.version,
              fetchedAt: res.serverTime,
            );
          }
        } catch (_) {}
      }
      return DataEnvelope(data: groups, fetchedAt: res.serverTime);
    } catch (error) {
      if (_canUseCache && _isOfflineError(error)) {
        try {
          final cached = await _cacheStore!.get(
            userId: _userId!,
            entityType: 'GROUP_LIST',
            entityId: 'my_groups',
          );
          if (cached != null) {
            final payload = cached['payload'] as Map<String, dynamic>;
            final items = ((payload['items'] as List?) ?? const [])
                .map((e) => GroupDetailDto.fromJson(e as Map<String, dynamic>))
                .toList();
            return DataEnvelope(
              data: items,
              isFromStaleCache: true,
              fetchedAt: cached['fetched_at'] as DateTime?,
            );
          }
        } catch (_) {}
      }
      rethrow;
    }
  }

  @override
  Future<DataEnvelope<GroupDetailDto>> getGroup(String groupId) async {
    try {
      final res = await _client.get('/groups/$groupId');
      final group = GroupDetailDto.fromJson(res.data);
      if (group.id != groupId) {
        throw const ApiError(
          code: 'INVALID_RESPONSE',
          message: 'Dữ liệu nhóm trả về không khớp. Vui lòng thử lại.',
        );
      }
      if (_canUseCache) {
        try {
          await _cacheStore!.put(
            userId: _userId!,
            entityType: 'GROUP',
            entityId: group.id,
            payload: group.toJson(),
            version: group.version,
            fetchedAt: res.serverTime,
          );
        } catch (_) {}
      }
      return DataEnvelope(data: group, fetchedAt: res.serverTime);
    } on ApiError catch (e) {
      if (e.statusCode == 403 || e.statusCode == 404) {
        await _invalidateGroupCache(
          groupId,
          pruneGroupList: true,
          includeBills: true,
        );
      }
      if (_canUseCache && _isOfflineError(e)) {
        final cached = await _readCachedGroup(groupId);
        if (cached != null) return cached;
      }
      rethrow;
    } catch (error) {
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCachedGroup(groupId);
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
    final res = await _client.patch(
      '/groups/$groupId',
      idempotencyKey: idempotencyKey,
      body: {
        'expected_version': expectedVersion,
        if (name != null) 'name': name.trim(),
        'description': description?.trim(),
      },
    );
    return GroupDetailDto.fromJson(res.data);
  }

  @override
  Future<GroupInvitationDto> inviteMember(
    String groupId, {
    required String email,
    required String idempotencyKey,
  }) async {
    final res = await _client.post(
      '/groups/$groupId/invitations',
      idempotencyKey: idempotencyKey,
      body: {'email': email.trim().toLowerCase()},
    );
    return GroupInvitationDto.fromJson(res.data);
  }

  @override
  Future<DataEnvelope<List<GroupInvitationDto>>> listIncomingInvitations() async {
    final res = await _client.get('/invitations/incoming');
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
    final res = await _client.post(
      '/invitations/$invitationId/respond',
      idempotencyKey: idempotencyKey,
      body: {'action': action.toUpperCase()},
    );
    return GroupInvitationDto.fromJson(res.data);
  }

  @override
  Future<ClaimRequestDto> openClaimRequest(
    String billId, {
    int? expectedVersion,
    required String idempotencyKey,
  }) async {
    final res = await _client.post(
      '/bills/$billId/claim-requests',
      idempotencyKey: idempotencyKey,
      body: {
        if (expectedVersion != null) 'expected_version': expectedVersion,
      },
    );
    return ClaimRequestDto.fromJson(res.data);
  }

  @override
  Future<ClaimRequestDto> closeClaimRequest(
    String billId, {
    int? expectedVersion,
    required String idempotencyKey,
  }) async {
    final res = await _client.post(
      '/bills/$billId/claim-requests/close',
      idempotencyKey: idempotencyKey,
      body: {
        if (expectedVersion != null) 'expected_version': expectedVersion,
      },
    );
    return ClaimRequestDto.fromJson(res.data);
  }

  @override
  Future<ClaimRequestDto?> getBillClaims(String billId) async {
    try {
      final res = await _client.get('/bills/$billId/claims');
      return ClaimRequestDto.fromJson(res.data);
    } on ApiError catch (e) {
      if (e.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<ClaimRequestDto?> getClaimRequestById(String requestId) async {
    try {
      final res = await _client.get('/claim-requests/$requestId');
      return ClaimRequestDto.fromJson(res.data);
    } on ApiError catch (e) {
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
    return ProposalReviewResultDto.fromJson(res.data);
  }

  Future<void> _pruneGroupFromListCache(String groupId) async {
    if (!_canUseCache) return;
    try {
      final cachedList = await _cacheStore!.get(
        userId: _userId!,
        entityType: 'GROUP_LIST',
        entityId: 'my_groups',
      );
      if (cachedList == null) return;
      final payload = cachedList['payload'] as Map<String, dynamic>;
      final rawItems = (payload['items'] as List?) ?? const [];
      final remaining = rawItems
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((item) => item['id'] != groupId)
          .toList();
      if (remaining.length == rawItems.length) return;
      final existingVersion = (cachedList['version'] as int?) ?? 1;
      final existingFetched = cachedList['fetched_at'] as DateTime?;
      await _cacheStore.put(
        userId: _userId,
        entityType: 'GROUP_LIST',
        entityId: 'my_groups',
        payload: {'items': remaining},
        version: existingVersion,
        fetchedAt: existingFetched ?? DateTime.now().toUtc(),
      );
    } catch (_) {}
  }

  Future<void> _invalidateGroupCache(
    String groupId, {
    bool invalidateGroupList = false,
    bool pruneGroupList = false,
    bool includeBills = false,
  }) async {
    if (!_canUseCache) return;
    try {
      await _cacheStore!.delete(
        userId: _userId!,
        entityType: 'GROUP',
        entityId: groupId,
      );
      if (invalidateGroupList) {
        await _cacheStore.delete(
          userId: _userId,
          entityType: 'GROUP_LIST',
          entityId: 'my_groups',
        );
      } else if (pruneGroupList) {
        await _pruneGroupFromListCache(groupId);
      }
      if (includeBills) {
        await _cacheStore.deleteBillsForScope(
          userId: _userId,
          groupId: groupId,
        );
      }
    } catch (_) {}
  }

  @override
  Future<void> leaveGroup(
    String groupId, {
    required String idempotencyKey,
  }) async {
    _ensureSessionActive();
    await _client.post(
      '/groups/$groupId/leave',
      idempotencyKey: idempotencyKey,
      body: const <String, dynamic>{},
    );
    await _invalidateGroupCache(
      groupId,
      pruneGroupList: true,
      includeBills: true,
    );
  }

  @override
  Future<void> removeMember(
    String groupId,
    String memberUserId, {
    required String idempotencyKey,
  }) async {
    _ensureSessionActive();
    await _client.delete(
      '/groups/$groupId/members/$memberUserId',
      idempotencyKey: idempotencyKey,
    );
    final removedSelf = memberUserId == _userId;
    await _invalidateGroupCache(
      groupId,
      invalidateGroupList: !removedSelf,
      pruneGroupList: removedSelf,
      includeBills: removedSelf,
    );
  }

  @override
  Future<GroupInviteCodeDto> getOrCreateInviteCode(
    String groupId, {
    required String idempotencyKey,
  }) async {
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
      if (e.statusCode == 404) {
        await _invalidateGroupCache(
          groupId,
          pruneGroupList: true,
          includeBills: true,
        );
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
        await _cacheStore!.put(
          userId: _userId!,
          entityType: 'GROUP',
          entityId: result.group.id,
          payload: result.group.toJson(),
          version: result.group.version,
          fetchedAt: res.serverTime,
        );
        final cachedList = await _cacheStore.get(
          userId: _userId,
          entityType: 'GROUP_LIST',
          entityId: 'my_groups',
        );
        final existing = cachedList == null
            ? const <GroupDetailDto>[]
            : (((cachedList['payload'] as Map<String, dynamic>)['items']
                        as List?) ??
                    const [])
                .map((e) => GroupDetailDto.fromJson(e as Map<String, dynamic>))
                .where((g) => g.id != result.group.id && !g.isArchived)
                .toList();
        final updated = [result.group, ...existing];
        final existingVersion = (cachedList?['version'] as int?) ?? 1;
        final existingFetched = cachedList?['fetched_at'] as DateTime?;
        final effectiveFetched =
            existingFetched != null && res.serverTime.isBefore(existingFetched)
                ? existingFetched
                : res.serverTime;
        await _cacheStore.put(
          userId: _userId,
          entityType: 'GROUP_LIST',
          entityId: 'my_groups',
          payload: {'items': updated.map((g) => g.toJson()).toList()},
          version: existingVersion,
          fetchedAt: effectiveFetched,
        );
      } catch (_) {}
    }
    return result;
  }
}
