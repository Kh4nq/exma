import '../../../core/domain/bill_splitter.dart';
import 'bill_models.dart';

/// Reject overflow before constructing a draft or displaying a wrapped sum.
int? checkedTotalVnd(Iterable<int> amounts) {
  final total = amounts.fold<BigInt>(
      BigInt.zero, (sum, amount) => sum + BigInt.from(amount));
  return !total.isNegative && total <= maxExactVnd ? total.toInt() : null;
}

class BillItemInput {
  final String name, unit;
  final int unitPriceVnd;
  final ExactQuantity quantity;
  final ItemCategory categoryCode;
  final List<String> beneficiaryIds;
  final String splitMode;
  final Map<String, int> beneficiaryWeights;
  BillItemInput({
    required this.name,
    required this.unit,
    required this.unitPriceVnd,
    required this.quantity,
    this.categoryCode = ItemCategory.uncategorized,
    List<String> beneficiaryIds = const [],
    String splitMode = 'EQUAL',
    Map<String, int> beneficiaryWeights = const {},
  })  : beneficiaryIds = List.unmodifiable(
          beneficiaryIds.map(normalizeBeneficiaryId),
        ),
        splitMode = splitMode.trim().toUpperCase(),
        beneficiaryWeights = Map.unmodifiable({
          for (final entry in beneficiaryWeights.entries)
            normalizeBeneficiaryId(entry.key): entry.value,
        }) {
    if (name.trim().isEmpty ||
        name.trim().length > 200 ||
        unit.trim().isEmpty ||
        unit.trim().length > 50) throw ArgumentError('Invalid item name/unit');
    quantity.lineTotalVnd(unitPriceVnd);
    if (this.beneficiaryIds.toSet().length != this.beneficiaryIds.length)
      throw ArgumentError('Duplicate beneficiary');
    if (this.splitMode != 'EQUAL' &&
        this.splitMode != 'PERCENT' &&
        this.splitMode != 'RATIO') {
      throw ArgumentError('Invalid split mode');
    }
    if (this.splitMode != 'EQUAL' && this.beneficiaryIds.isNotEmpty) {
      if (this.beneficiaryWeights.values.any((w) => w <= 0) ||
          !this.beneficiaryIds.every(this.beneficiaryWeights.containsKey)) {
        throw ArgumentError('Invalid split weights');
      }
      if (this.splitMode == 'PERCENT') {
        final totalPct = this
            .beneficiaryIds
            .fold<int>(0, (s, id) => s + this.beneficiaryWeights[id]!);
        if (totalPct != 100) {
          throw ArgumentError('Percent weights must sum to 100');
        }
      }
    }
  }
  int get lineTotalVnd => quantity.lineTotalVnd(unitPriceVnd);
  factory BillItemInput.fromJson(Map<String, dynamic> j) => BillItemInput(
        name: j['name'] as String,
        unit: j['unit'] as String,
        unitPriceVnd: j['unit_price_vnd'] as int,
        quantity: ExactQuantity.parse(j['quantity'] as String),
        categoryCode: ItemCategory.fromJson(
          j['category_code'] as String? ?? 'UNCATEGORIZED',
        ),
        beneficiaryIds: (j['beneficiary_ids'] as List? ?? []).cast<String>(),
        splitMode: (j['split_mode'] as String? ?? 'EQUAL').toUpperCase(),
        beneficiaryWeights: {
          for (final e
              in (j['beneficiary_weights'] as Map? ?? const {}).entries)
            e.key as String: (e.value as num).toInt(),
        },
      );
  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'unit': unit.trim(),
        'unit_price_vnd': unitPriceVnd,
        'quantity': quantity.toString(),
        'category_code': categoryCode.toJson(),
        'beneficiary_ids': beneficiaryIds,
        if (splitMode != 'EQUAL') ...{
          'split_mode': splitMode,
          'beneficiary_weights': {
            for (final id in beneficiaryIds)
              if (beneficiaryWeights.containsKey(id)) id: beneficiaryWeights[id]!,
          },
        },
      };
}

class CreateBillInput {
  final String title, purchaseDate;
  final String? merchantName, groupId, payerId;
  final int discountVnd, extraFeeVnd;
  int get subtotalVnd =>
      checkedTotalVnd(items.map((i) => i.lineTotalVnd)) ??
      (throw RangeError('Tổng hóa đơn vượt giới hạn'));
  int get totalAmountVnd =>
      checkedTotalVnd([subtotalVnd, -discountVnd, extraFeeVnd]) ??
      (throw RangeError('Tổng tiền sau điều chỉnh không hợp lệ'));
  final String scope;
  final String currencyCode;
  final int exchangeRateToVnd;
  final List<BillItemInput> items;
  const CreateBillInput({
    required this.title,
    this.merchantName,
    required this.purchaseDate,
    required this.scope,
    this.groupId,
    this.payerId,
    this.discountVnd = 0,
    this.extraFeeVnd = 0,
    this.currencyCode = 'VND',
    this.exchangeRateToVnd = 1,
    required this.items,
  });

  /// Empty PERSONAL beneficiaries are assigned by the repository on draft save.
  void validate({
    required String ownerId,
    bool forConfirmation = false,
    Set<String>? groupMemberIds,
  }) {
    BillScopeType.fromJson(scope);
    const maxAdjustment = 1000000000000;
    if (discountVnd < 0 ||
        extraFeeVnd < 0 ||
        discountVnd > maxAdjustment ||
        extraFeeVnd > maxAdjustment ||
        checkedTotalVnd([subtotalVnd, -discountVnd, extraFeeVnd]) == null) {
      throw RangeError('Tổng tiền sau điều chỉnh không hợp lệ');
    }
    final payer = payerId ?? ownerId;
    if ((scope == 'PERSONAL' && payer != ownerId) ||
        (scope == 'GROUP' &&
            groupMemberIds != null &&
            !groupMemberIds.contains(payer)) ||
        (scope == 'DIRECT' &&
            payer != ownerId &&
            (forConfirmation ||
                items.any((i) => i.beneficiaryIds.isNotEmpty)) &&
            !items.any((i) => i.beneficiaryIds.contains(payer)))) {
      throw ArgumentError('INVALID_BENEFICIARY_SCOPE');
    }
    if (title.trim().isEmpty) throw ArgumentError('Empty title');
    if (currencyCode.trim().isEmpty || exchangeRateToVnd < 1) {
      throw ArgumentError('Invalid currency or exchange rate');
    }
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(purchaseDate) ||
        DateTime.tryParse(purchaseDate)?.toIso8601String().substring(0, 10) !=
            purchaseDate) throw ArgumentError('Invalid purchase date');
    if ((scope == 'GROUP') != (groupId != null && groupId!.isNotEmpty) ||
        (scope != 'GROUP' && groupId != null))
      throw ArgumentError('Invalid group scope');
    if (forConfirmation && items.isEmpty) throw ArgumentError('No items');
    for (final item in items) {
      if (scope == 'PERSONAL' &&
          (item.beneficiaryIds.any((id) => id != ownerId) ||
              (forConfirmation && item.beneficiaryIds.length != 1)))
        throw ArgumentError('INVALID_BENEFICIARY_SCOPE');
      if (scope == 'GROUP' &&
          groupMemberIds != null &&
          (!groupMemberIds.contains(ownerId) ||
              !item.beneficiaryIds.every(groupMemberIds.contains)))
        throw ArgumentError('INVALID_BENEFICIARY_SCOPE');
      if (forConfirmation && item.beneficiaryIds.isEmpty)
        throw ArgumentError('Missing beneficiary');
    }
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'merchant_name': merchantName,
        'purchase_date': purchaseDate,
        'scope': scope,
        'group_id': groupId,
        if (payerId != null) 'payer_id': payerId,
        'discount_vnd': discountVnd,
        'extra_fee_vnd': extraFeeVnd,
        if (currencyCode != 'VND' || exchangeRateToVnd != 1) ...{
          'currency_code': currencyCode.trim().toUpperCase(),
          'exchange_rate_to_vnd':
              currencyCode.trim().toUpperCase() == 'VND' ? 1 : exchangeRateToVnd,
        },
        'items': items.map((e) => e.toJson()).toList(),
      };
  factory CreateBillInput.fromJson(Map<String, dynamic> j) => CreateBillInput(
        title: j['title'] as String,
        merchantName: j['merchant_name'] as String?,
        purchaseDate: j['purchase_date'] as String,
        scope: j['scope'] as String,
        groupId: j['group_id'] as String?,
        payerId: j['payer_id'] as String?,
        discountVnd: j['discount_vnd'] as int? ?? 0,
        extraFeeVnd: j['extra_fee_vnd'] as int? ?? 0,
        currencyCode: (j['currency_code'] as String? ?? 'VND').toUpperCase(),
        exchangeRateToVnd: j['exchange_rate_to_vnd'] as int? ?? 1,
        items: (j['items'] as List)
            .map((e) => BillItemInput.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class UpdateBillInput extends CreateBillInput {
  final int expectedVersion;
  const UpdateBillInput({
    required this.expectedVersion,
    required super.title,
    super.merchantName,
    required super.purchaseDate,
    required super.scope,
    super.groupId,
    super.payerId,
    super.discountVnd,
    super.extraFeeVnd,
    super.currencyCode = 'VND',
    super.exchangeRateToVnd = 1,
    required super.items,
  });
  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'expected_version': expectedVersion,
      };
  factory UpdateBillInput.fromJson(Map<String, dynamic> j) => UpdateBillInput(
        expectedVersion: j['expected_version'] as int,
        title: j['title'] as String,
        merchantName: j['merchant_name'] as String?,
        purchaseDate: j['purchase_date'] as String,
        scope: j['scope'] as String,
        groupId: j['group_id'] as String?,
        payerId: j['payer_id'] as String?,
        discountVnd: j['discount_vnd'] as int? ?? 0,
        extraFeeVnd: j['extra_fee_vnd'] as int? ?? 0,
        currencyCode: (j['currency_code'] as String? ?? 'VND').toUpperCase(),
        exchangeRateToVnd: j['exchange_rate_to_vnd'] as int? ?? 1,
        items: (j['items'] as List)
            .map((e) => BillItemInput.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class BillFilter {
  final String view;
  final String? fromDate, toDate, scope, groupId, participantId, paymentStatus;
  final int limit, offset;
  const BillFilter({
    this.view = 'VAULT',
    this.fromDate,
    this.toDate,
    this.scope,
    this.groupId,
    this.participantId,
    this.paymentStatus,
    this.limit = 50,
    this.offset = 0,
  });
  Map<String, dynamic> toJson() => {
        'view': view,
        if (fromDate != null) 'from_date': fromDate,
        if (toDate != null) 'to_date': toDate,
        if (scope != null) 'scope': scope,
        if (groupId != null) 'group_id': groupId,
        if (participantId != null) 'participant_id': participantId,
        if (paymentStatus != null) 'payment_status': paymentStatus,
        'limit': limit,
        'offset': offset,
      };
}

typedef BillFilterQuery = BillFilter;
