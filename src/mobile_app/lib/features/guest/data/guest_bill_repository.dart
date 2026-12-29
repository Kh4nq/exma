import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../../core/domain/bill_splitter.dart';
import '../../../core/domain/vi_text_normalizer.dart';
import '../../../core/storage/exma_local_db.dart';
import '../../bills/domain/bill_repository.dart';

/// Offline Guest [BillRepository] backed by `guest_*` tables in `exma_local.db`.
/// Strictly isolated from `account_read_cache` and server APIs (HD02 §3 & §6).
class GuestBillRepository implements BillRepository {
  final ExmaLocalDb _localDb;
  final String _guestOwnerId;
  final Uuid _uuid;

  const GuestBillRepository(
    this._localDb, {
    String guestOwnerId = ExmaLocalDb.defaultGuestId,
    Uuid uuid = const Uuid(),
  })  : _guestOwnerId = guestOwnerId,
        _uuid = uuid;

  Future<void> upsertParticipant(String id, String displayName) async {
    final normalizedId = normalizeBeneficiaryId(id);
    final db = await _localDb.database;
    await db.insert(
      'guest_participants',
      {
        'id': normalizedId,
        'display_name': displayName.trim(),
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, String>> listParticipantNames() async {
    final db = await _localDb.database;
    return _loadParticipantNames(db);
  }

  Future<Map<String, String>> _loadParticipantNames(DatabaseExecutor db) async {
    final rows = await db.query('guest_participants');
    return {
      for (final r in rows) r['id'] as String: r['display_name'] as String,
    };
  }

  @override
  Future<DataEnvelope<List<BillSummaryDto>>> listBills(
      BillFilterQuery query) async {
    final db = await _localDb.database;
    final where = <String>['status = ?'];
    final args = <Object?>[
      query.view == 'TRASH' ? 'TRASHED' : 'CONFIRMED',
    ];
    if (query.view != 'TRASH') {
      where[0] = "status IN ('DRAFT', 'CONFIRMED', 'CANCELLED')";
      args.removeAt(0);
    }
    if (query.fromDate != null) {
      where.add('purchase_date >= ?');
      args.add(query.fromDate);
    }
    if (query.toDate != null) {
      where.add('purchase_date <= ?');
      args.add(query.toDate);
    }
    if (query.scope != null) {
      where.add('scope = ?');
      args.add(query.scope);
    }
    if (query.participantId != null && query.participantId!.isNotEmpty) {
      where.add(
        'EXISTS (SELECT 1 FROM guest_bill_items gi '
        'JOIN guest_item_allocations ga ON ga.bill_item_id = gi.id '
        'WHERE gi.bill_id = guest_bills.id AND ga.beneficiary_id = ?)',
      );
      args.add(normalizeBeneficiaryId(query.participantId!));
    }

    final rows = await db.query(
      'guest_bills',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'purchase_date DESC, created_at DESC',
      limit: query.limit,
      offset: query.offset,
    );
    final names = await _loadParticipantNames(db);
    final bills = <BillDetailDto>[
      for (final row in rows) await _hydrateBill(db, row, names),
    ];
    return DataEnvelope(data: bills, fetchedAt: DateTime.now().toUtc());
  }

  @override
  Future<DataEnvelope<BillDetailDto>> getBillDetail(String billId) async {
    final db = await _localDb.database;
    final rows = await db.query(
      'guest_bills',
      where: 'id = ?',
      whereArgs: [billId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy hóa đơn khách.',
      );
    }
    final names = await _loadParticipantNames(db);
    return DataEnvelope(
      data: await _hydrateBill(db, rows.first, names),
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<BillDetailDto> createDraft(
    CreateBillInput input, {
    required String idempotencyKey,
  }) async {
    _rejectGroupInGuest(input.scope);
    input.validate(ownerId: _guestOwnerId);

    final db = await _localDb.database;
    final billId = 'guest_bill_${_uuid.v4()}';
    final now = DateTime.now().toUtc().toIso8601String();
    final totalVnd = input.totalAmountVnd;

    return db.transaction((txn) async {
      await txn.insert('guest_bills', {
        'id': billId,
        'owner_id': _guestOwnerId,
        'scope': input.scope,
        'title': input.title.trim(),
        'merchant_name': input.merchantName?.trim(),
        'purchase_date': input.purchaseDate,
        'payer_id': input.payerId ?? _guestOwnerId,
        'discount_vnd': input.discountVnd,
        'extra_fee_vnd': input.extraFeeVnd,
        'total_amount_vnd': totalVnd,
        'currency_code': input.currencyCode,
        'exchange_rate_to_vnd':
            input.currencyCode == 'VND' ? 1 : input.exchangeRateToVnd,
        'status': 'DRAFT',
        'version': 1,
        'content_version': 1,
        'created_at': now,
      });
      await _replaceItems(txn, billId, input.scope, input.items);
      // Hydration must succeed before committing a new guest draft. Otherwise
      // a retry after a failed read could create a second bill.
      final row = await _requireBill(txn, billId, expectedStatus: 'DRAFT');
      return _hydrateBill(txn, row, await _loadParticipantNames(txn));
    });
  }

  @override
  Future<BillDetailDto> updateDraft(
    String billId,
    UpdateBillInput input, {
    required String idempotencyKey,
  }) async {
    _rejectGroupInGuest(input.scope);
    input.validate(ownerId: _guestOwnerId);

    final db = await _localDb.database;
    final totalVnd = input.totalAmountVnd;

    await db.transaction((txn) async {
      final existing = await _requireBill(txn, billId, expectedStatus: 'DRAFT');
      _checkVersion(existing['version'] as int, input.expectedVersion, billId);

      final prevItemsRows = await txn.query(
        'guest_bill_items',
        where: 'bill_id = ?',
        whereArgs: [billId],
        orderBy: 'sort_order ASC',
      );
      final previousPricing = prevItemsRows
          .map(
            (r) => {
              'name': (r['name'] as String).trim(),
              'unit': (r['unit'] as String).trim(),
              'unit_price_vnd': r['unit_price_vnd'] as int,
              'quantity': r['quantity'].toString(),
            },
          )
          .toList();
      final nextPricing = input.items
          .map(
            (i) => {
              'name': i.name.trim(),
              'unit': i.unit.trim(),
              'unit_price_vnd': i.unitPriceVnd,
              'quantity': i.quantity.toString(),
            },
          )
          .toList();
      final contentChanged = existing['scope'] != input.scope ||
          jsonEncode(previousPricing) != jsonEncode(nextPricing);

      await txn.update(
        'guest_bills',
        {
          'scope': input.scope,
          'title': input.title.trim(),
          'merchant_name': input.merchantName?.trim(),
          'purchase_date': input.purchaseDate,
          'payer_id': input.payerId ?? _guestOwnerId,
          'discount_vnd': input.discountVnd,
          'extra_fee_vnd': input.extraFeeVnd,
          'total_amount_vnd': totalVnd,
          'currency_code': input.currencyCode,
          'exchange_rate_to_vnd':
              input.currencyCode == 'VND' ? 1 : input.exchangeRateToVnd,
          'version': (existing['version'] as int) + 1,
          'content_version':
              (existing['content_version'] as int) + (contentChanged ? 1 : 0),
        },
        where: 'id = ?',
        whereArgs: [billId],
      );
      await txn.delete('guest_bill_items',
          where: 'bill_id = ?', whereArgs: [billId]);
      await _replaceItems(txn, billId, input.scope, input.items);
    });

    return (await getBillDetail(billId)).data;
  }

  @override
  Future<BillDetailDto> confirmBill(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    final db = await _localDb.database;
    final now = DateTime.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      final existing = await _requireBill(txn, billId, expectedStatus: 'DRAFT');
      _checkVersion(existing['version'] as int, expectedVersion, billId);

      final itemCount = Sqflite.firstIntValue(await txn.rawQuery(
            'SELECT COUNT(*) FROM guest_bill_items WHERE bill_id = ?',
            [billId],
          )) ??
          0;
      if (itemCount == 0) {
        throw const ApiError(
          statusCode: 422,
          code: 'VALIDATION_ERROR',
          message: 'Hóa đơn phải có ít nhất 1 dòng hàng trước khi xác nhận.',
        );
      }

      final unallocatedCount = Sqflite.firstIntValue(await txn.rawQuery(
            'SELECT COUNT(*) FROM guest_bill_items gi '
            'WHERE gi.bill_id = ? '
            'AND NOT EXISTS (SELECT 1 FROM guest_item_allocations ga WHERE ga.bill_item_id = gi.id)',
            [billId],
          )) ??
          0;
      if (unallocatedCount > 0) {
        throw const ApiError(
          statusCode: 422,
          code: 'VALIDATION_ERROR',
          message:
              'Mỗi món trong hóa đơn chia trực tiếp phải có ít nhất 1 người hưởng trước khi xác nhận.',
        );
      }

      await txn.update(
        'guest_bills',
        {
          'status': 'CONFIRMED',
          'version': (existing['version'] as int) + 1,
          'confirmed_at': now,
        },
        where: 'id = ?',
        whereArgs: [billId],
      );
    });

    return (await getBillDetail(billId)).data;
  }

  @override
  Future<BillDetailDto> trashDraft(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) =>
      _transitionStatus(billId, 'DRAFT', 'TRASHED', expectedVersion);

  @override
  Future<BillDetailDto> restoreDraft(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) =>
      _transitionStatus(billId, 'TRASHED', 'DRAFT', expectedVersion);

  @override
  Future<CancelPreviewDto> getCancelPreview(String billId) async {
    final bill = (await getBillDetail(billId)).data;
    final ownerConsumedVnd = bill.participantSummaries
        .where((p) => p.userId == bill.ownerId)
        .fold<int>(0, (sum, p) => sum + p.consumedVnd);
    return CancelPreviewDto(
      billId: billId,
      version: bill.version,
      canCancel: bill.status == BillStatus.confirmed,
      ownerStatsReductionVnd: ownerConsumedVnd,
      voidedObligations: const [],
    );
  }

  @override
  Future<BillDetailDto> cancelBill(
    String billId, {
    required int expectedVersion,
    required String reason,
    required String idempotencyKey,
  }) async {
    if (reason.trim().isEmpty) {
      throw const ApiError(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Vui lòng nhập lý do hủy hóa đơn.',
      );
    }
    final db = await _localDb.database;
    await db.transaction((txn) async {
      final existing =
          await _requireBill(txn, billId, expectedStatus: 'CONFIRMED');
      _checkVersion(existing['version'] as int, expectedVersion, billId);
      await txn.update(
        'guest_bills',
        {
          'status': 'CANCELLED',
          'cancel_reason': reason.trim(),
          'cancelled_at': DateTime.now().toUtc().toIso8601String(),
          'version': (existing['version'] as int) + 1,
        },
        where: 'id = ?',
        whereArgs: [billId],
      );
    });
    return (await getBillDetail(billId)).data;
  }

  Future<BillDetailDto> _transitionStatus(
    String billId,
    String fromStatus,
    String toStatus,
    int expectedVersion,
  ) async {
    final db = await _localDb.database;
    await db.transaction((txn) async {
      final existing =
          await _requireBill(txn, billId, expectedStatus: fromStatus);
      _checkVersion(existing['version'] as int, expectedVersion, billId);
      await txn.update(
        'guest_bills',
        {'status': toStatus, 'version': (existing['version'] as int) + 1},
        where: 'id = ?',
        whereArgs: [billId],
      );
    });
    return (await getBillDetail(billId)).data;
  }

  void _rejectGroupInGuest(String scope) {
    if (scope == 'GROUP') {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Chế độ Khách không hỗ trợ hóa đơn Nhóm.',
      );
    }
  }

  Future<Map<String, Object?>> _requireBill(
    Transaction txn,
    String billId, {
    required String expectedStatus,
  }) async {
    final rows = await txn.query('guest_bills',
        where: 'id = ?', whereArgs: [billId], limit: 1);
    if (rows.isEmpty) {
      throw const ApiError(
          statusCode: 404,
          code: 'NOT_FOUND',
          message: 'Không tìm thấy hóa đơn.');
    }
    if (rows.first['status'] != expectedStatus) {
      throw const ApiError(
        statusCode: 409,
        code: 'INVALID_STATE_TRANSITION',
        message: 'Trạng thái hóa đơn không hợp lệ cho thao tác này.',
      );
    }
    return rows.first;
  }

  void _checkVersion(int actual, int expected, String billId) {
    if (actual != expected) {
      throw ApiError(
        statusCode: 409,
        code: 'VERSION_CONFLICT',
        message: 'Dữ liệu đã thay đổi. Vui lòng tải lại.',
        details: {
          'resource_type': 'BILL',
          'resource_id': billId,
          'expected_version': expected,
          'current_version': actual,
        },
      );
    }
  }

  Future<void> _replaceItems(
    Transaction txn,
    String billId,
    String scope,
    List<BillItemInput> items,
  ) async {
    for (var idx = 0; idx < items.length; idx++) {
      final item = items[idx];
      final itemId = 'guest_item_${_uuid.v4()}';
      final effectiveSplitMode = scope == 'PERSONAL' ? 'EQUAL' : item.splitMode;
      final effectiveWeights =
          scope == 'PERSONAL' || effectiveSplitMode == 'EQUAL'
              ? null
              : item.beneficiaryWeights;
      await txn.insert('guest_bill_items', {
        'id': itemId,
        'bill_id': billId,
        'sort_order': idx,
        'name': item.name.trim(),
        'normalized_name': normalizeVietnameseText(item.name),
        'unit': item.unit.trim(),
        'unit_price_vnd': item.unitPriceVnd,
        'quantity': item.quantity.toString(),
        'line_total_vnd': item.lineTotalVnd,
        'category_code': item.categoryCode.toJson(),
        'split_mode': effectiveSplitMode,
      });

      final beneficiaries =
          scope == 'PERSONAL' ? [_guestOwnerId] : item.beneficiaryIds;
      if (beneficiaries.isEmpty) continue;
      final shares = splitAmountVnd(
        lineTotalVnd: item.lineTotalVnd,
        beneficiaryIds: beneficiaries,
        splitMode: effectiveSplitMode,
        beneficiaryWeights: effectiveWeights,
      );
      for (final entry in shares.entries) {
        await txn.insert('guest_item_allocations', {
          'bill_item_id': itemId,
          'beneficiary_id': entry.key,
          'share_amount_vnd': entry.value,
          'split_weight': effectiveWeights?[entry.key],
        });
      }
    }
  }

  Future<BillDetailDto> _hydrateBill(
    DatabaseExecutor db,
    Map<String, Object?> row,
    Map<String, String> names,
  ) async {
    final billId = row['id'] as String;
    final ownerId = row['owner_id'] as String;
    final payerId = row['payer_id'] as String;
    final totalVnd = row['total_amount_vnd'] as int;

    final itemRows = await db.query(
      'guest_bill_items',
      where: 'bill_id = ?',
      whereArgs: [billId],
      orderBy: 'sort_order ASC',
    );

    var consumedByUser = <String, int>{};
    final items = <BillItem>[];
    for (final ir in itemRows) {
      final itemId = ir['id'] as String;
      final allocRows = await db.query(
        'guest_item_allocations',
        where: 'bill_item_id = ?',
        whereArgs: [itemId],
        orderBy: 'beneficiary_id ASC',
      );
      final shares = <BillItemShare>[];
      for (final ar in allocRows) {
        final bid = ar['beneficiary_id'] as String;
        final amt = ar['share_amount_vnd'] as int;
        consumedByUser[bid] = (consumedByUser[bid] ?? 0) + amt;
        shares.add(BillItemShare(
          beneficiaryId: bid,
          displayName: names[bid] ?? bid,
          shareAmountVnd: amt,
          splitWeight: ar['split_weight'] as int?,
        ));
      }
      items.add(BillItem(
        id: itemId,
        name: ir['name'] as String,
        unit: ir['unit'] as String,
        unitPriceVnd: ir['unit_price_vnd'] as int,
        quantity: ExactQuantity.parse(ir['quantity'] as String),
        lineTotalVnd: ir['line_total_vnd'] as int,
        categoryCode: ItemCategory.fromJson(ir['category_code'] as String),
        splitMode: (ir['split_mode'] as String?) ?? 'EQUAL',
        allocations: shares,
      ));
    }

    final discount = row['discount_vnd'] as int;
    final fee = row['extra_fee_vnd'] as int;
    // Partial drafts still contain unassigned lines in the subtotal.
    if (consumedByUser.isNotEmpty &&
        items.every((i) => i.allocations.isNotEmpty))
      consumedByUser = allocateBillAdjustments(consumedByUser,
          discountVnd: discount, extraFeeVnd: fee);
    final participantIds = <String>{payerId, ...consumedByUser.keys}.toList()
      ..sort((a, b) => a.compareTo(b));
    final summaries = participantIds.map((id) {
      final consumed = consumedByUser[id] ?? 0;
      final paid = id == payerId ? totalVnd : 0;
      return ParticipantSummary(
        userId: id,
        displayName: names[id] ?? id,
        consumedVnd: consumed,
        paidAdvanceVnd: paid,
        netObligationVnd: paid - consumed,
      );
    }).toList();

    return BillDetailDto(
      id: billId,
      ownerId: ownerId,
      payerId: payerId,
      scope: BillScopeType.fromJson(row['scope'] as String),
      title: row['title'] as String,
      merchantName: row['merchant_name'] as String?,
      purchaseDate: row['purchase_date'] as String,
      totalAmountVnd: totalVnd,
      discountVnd: discount,
      extraFeeVnd: fee,
      currencyCode: (row['currency_code'] as String?) ?? 'VND',
      exchangeRateToVnd: (row['exchange_rate_to_vnd'] as int?) ?? 1,
      status: BillStatus.fromJson(row['status'] as String),
      claimStatus: BillClaimStatus.none,
      paymentStatus: BillPaymentStatus.notApplicable,
      cancelReason: row['cancel_reason'] as String?,
      cancelledAt: row['cancelled_at'] as String?,
      version: row['version'] as int,
      contentVersion: row['content_version'] as int,
      createdAt: row['created_at'] as String,
      confirmedAt: row['confirmed_at'] as String?,
      items: items,
      participantSummaries: summaries,
      obligations: const [],
    );
  }
}
