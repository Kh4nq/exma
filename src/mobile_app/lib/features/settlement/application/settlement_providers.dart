import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/domain/vi_text_normalizer.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/data/mock_bill_repository.dart';
import '../../bills/data/remote_bill_repository.dart';
import '../../bills/domain/bill_repository.dart';
import '../../groups/application/group_providers.dart';
import '../../notifications/application/notification_controller.dart';
import '../data/mock_settlement_repository.dart';
import '../data/remote_settlement_repository.dart';
import '../domain/settlement_models.dart';
import '../domain/settlement_repository.dart';

const _vietQrBankCodeMap = <String, String>{
  'vietcombank': 'VCB',
  'vcb': 'VCB',
  'techcombank': 'TCB',
  'tcb': 'TCB',
  'mbbank': 'MB',
  'mb': 'MB',
  'acb': 'ACB',
  'bidv': 'BIDV',
  'vietinbank': 'ICB',
  'ctg': 'ICB',
  'icb': 'ICB',
  'tpbank': 'TPB',
  'tpb': 'TPB',
  'vpbank': 'VPB',
  'vpb': 'VPB',
  'sacombank': 'STB',
  'stb': 'STB',
  'agribank': 'VBA',
  'vba': 'VBA',
  'vib': 'VIB',
  'hdbank': 'HDB',
  'hdb': 'HDB',
  'eximbank': 'EIB',
  'eib': 'EIB',
  'lpbank': 'LPB',
  'lienvietpostbank': 'LPB',
  'lpb': 'LPB',
  'seabank': 'SEAB',
  'seab': 'SEAB',
  'ocb': 'OCB',
  'msb': 'MSB',
  'shb': 'SHB',
  'namabank': 'NAB',
  'nab': 'NAB',
  'abbank': 'ABB',
  'abb': 'ABB',
  'pvcombank': 'PVCB',
  'pvcb': 'PVCB',
  'scb': 'SCB',
  'bacabank': 'BAB',
  'bab': 'BAB',
  'kienlongbank': 'KLB',
  'klb': 'KLB',
  'cake': 'CAKE',
  'timo': 'TIMO',
};

const _viCasePreservingMap = <String, String>{
  'à': 'a', 'á': 'a', 'ả': 'a', 'ã': 'a', 'ạ': 'a',
  'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
  'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a',
  'À': 'A', 'Á': 'A', 'Ả': 'A', 'Ã': 'A', 'Ạ': 'A',
  'Ă': 'A', 'Ằ': 'A', 'Ắ': 'A', 'Ẳ': 'A', 'Ẵ': 'A', 'Ặ': 'A',
  'Â': 'A', 'Ầ': 'A', 'Ấ': 'A', 'Ẩ': 'A', 'Ẫ': 'A', 'Ậ': 'A',
  'đ': 'd', 'Đ': 'D',
  'è': 'e', 'é': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ẹ': 'e',
  'ê': 'e', 'ề': 'e', 'ế': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e',
  'È': 'E', 'É': 'E', 'Ẻ': 'E', 'Ẽ': 'E', 'Ẹ': 'E',
  'Ê': 'E', 'Ề': 'E', 'Ế': 'E', 'Ể': 'E', 'Ễ': 'E', 'Ệ': 'E',
  'ì': 'i', 'í': 'i', 'ỉ': 'i', 'ĩ': 'i', 'ị': 'i',
  'Ì': 'I', 'Í': 'I', 'Ỉ': 'I', 'Ĩ': 'I', 'Ị': 'I',
  'ò': 'o', 'ó': 'o', 'ỏ': 'o', 'õ': 'o', 'ọ': 'o',
  'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o',
  'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
  'Ò': 'O', 'Ó': 'O', 'Ỏ': 'O', 'Õ': 'O', 'Ọ': 'O',
  'Ô': 'O', 'Ồ': 'O', 'Ố': 'O', 'Ổ': 'O', 'Ỗ': 'O', 'Ộ': 'O',
  'Ơ': 'O', 'Ờ': 'O', 'Ớ': 'O', 'Ở': 'O', 'Ỡ': 'O', 'Ợ': 'O',
  'ù': 'u', 'ú': 'u', 'ủ': 'u', 'ũ': 'u', 'ụ': 'u',
  'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u',
  'Ù': 'U', 'Ú': 'U', 'Ủ': 'U', 'Ũ': 'U', 'Ụ': 'U',
  'Ư': 'U', 'Ừ': 'U', 'Ứ': 'U', 'Ử': 'U', 'Ữ': 'U', 'Ự': 'U',
  'ỳ': 'y', 'ý': 'y', 'ỷ': 'y', 'ỹ': 'y', 'ỵ': 'y',
  'Ỳ': 'Y', 'Ý': 'Y', 'Ỷ': 'Y', 'Ỹ': 'Y', 'Ỵ': 'Y',
};

String _stripDiacriticsPreservingCase(String raw) {
  final buf = StringBuffer();
  for (final rune in raw.runes) {
    if (rune >= 0x0300 && rune <= 0x036f) continue;
    final ch = String.fromCharCode(rune);
    buf.write(_viCasePreservingMap[ch] ?? ch);
  }
  return buf.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

String? _resolveVietQrBankCode(String? bankName) {
  if (bankName == null || bankName.trim().isEmpty) return null;
  final compact = normalizeVietnameseText(bankName).replaceAll(' ', '');
  if (compact.isEmpty) return null;
  final mapped = _vietQrBankCodeMap[compact];
  if (mapped != null) return mapped;
  final trimmed = bankName.trim();
  if (RegExp(r'^[A-Za-z0-9]{2,10}$').hasMatch(trimmed)) {
    return trimmed.toUpperCase();
  }
  return null;
}

bool canOpenVietQr(TransferDetailDto t) {
  final account = t.accountNumber?.replaceAll(RegExp(r'\s+'), '') ?? '';
  final code = _resolveVietQrBankCode(t.bankName);
  return code != null &&
      _vietQrBankCodeMap.containsValue(code) &&
      RegExp(r'^[0-9]{4,19}$').hasMatch(account) &&
      t.amountVnd > 0 &&
      t.amountVnd <= 1000000000000 &&
      t.recipientId == t.toUserId &&
      t.toUserId.isNotEmpty &&
      t.batchStatus == 'ISSUED' &&
      (t.status == 'UNREPORTED' || t.status == 'DISPUTED');
}

/// Builds a valid Napas247 VietQR QuickLink URI (or `dl.vietqr.io` fallback when
/// the recipient bank code is unknown) without mutating transfer state (UC-16).
Uri buildVietQrQuickLinkUri({
  String? bankName,
  required String accountNumber,
  required int amountVnd,
  String? accountHolder,
  String? memo,
}) {
  final cleanAccount = accountNumber.replaceAll(RegExp(r'\s+'), '');
  final cleanMemo =
      memo == null ? null : _stripDiacriticsPreservingCase(memo);
  final cleanHolder =
      accountHolder == null ? null : _stripDiacriticsPreservingCase(accountHolder);
  final bankCode = _resolveVietQrBankCode(bankName);

  if (bankCode != null && cleanAccount.isNotEmpty) {
    return Uri.https(
      'img.vietqr.io',
      '/image/$bankCode-$cleanAccount-compact2.png',
      {
        'amount': '$amountVnd',
        if (cleanMemo != null && cleanMemo.isNotEmpty) 'addInfo': cleanMemo,
        if (cleanHolder != null && cleanHolder.isNotEmpty)
          'accountName': cleanHolder,
      },
    );
  }

  return Uri.https(
    'dl.vietqr.io',
    '/pay',
    {
      'account': cleanAccount,
      'amount': '$amountVnd',
      if (cleanMemo != null && cleanMemo.isNotEmpty) 'addInfo': cleanMemo,
    },
  );
}

/// Launches an external banking app / URI without mutating transfer state (UC-16).
abstract class ExternalBankLauncher {
  Future<bool> openBankApp(Uri uri);
}

class UrlLauncherBankLauncher implements ExternalBankLauncher {
  const UrlLauncherBankLauncher();

  @override
  Future<bool> openBankApp(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

final externalBankLauncherProvider = Provider<ExternalBankLauncher>(
  (ref) => const UrlLauncherBankLauncher(),
);

class PickedQrImage {
  final String path;
  final Uint8List? bytes;
  final String? fileName;

  const PickedQrImage({required this.path, this.bytes, this.fileName});
}

abstract class QrImagePicker {
  Future<String?> pickQrImagePath();
}

abstract class BytesQrImagePicker implements QrImagePicker {
  Future<PickedQrImage?> pickQrImageWithBytes();
}

class GalleryQrImagePicker implements BytesQrImagePicker {
  const GalleryQrImagePicker();

  @override
  Future<String?> pickQrImagePath() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 88,
    );
    return picked?.path;
  }

  @override
  Future<PickedQrImage?> pickQrImageWithBytes() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 88,
    );
    if (picked == null) return null;
    Uint8List? bytes;
    try {
      bytes = await picked.readAsBytes();
    } catch (_) {
      bytes = null;
    }
    return PickedQrImage(path: picked.path, bytes: bytes, fileName: picked.name);
  }
}

final qrImagePickerProvider = Provider<QrImagePicker>(
  (ref) => const GalleryQrImagePicker(),
);

final _mockSettlementLedgerRevisionProvider = StateProvider<int>((ref) => 0);

final Provider<MockSettlementRepository> _mockSettlementSingletonProvider =
    Provider<MockSettlementRepository>((ref) {
  final session = ref.read(billSessionProvider);
  final repo = MockSettlementRepository(
    currentUserId: session.userId ?? '01930000-0000-7000-8000-000000000001',
  );
  if (session.userId != null && session.displayName != null) {
    repo.registerUserDisplayName(session.userId!, session.displayName!);
  }
  repo.resolveGroupOwnerId = (groupId) {
    try {
      return ref.read(mockGroupSingletonProvider).peekGroupOwnerId(groupId);
    } catch (_) {
      return null;
    }
  };

  BillRepository? maybeBillRepo;
  try {
    maybeBillRepo = ref.read(billRepositoryProvider);
  } catch (_) {
    maybeBillRepo = null;
  }

  if (maybeBillRepo is MockBillRepository) {
    final billRepo = maybeBillRepo;
    // Catch-up initial sync in case bills were confirmed or cancelled before
    // any settlement screen was visited in this session.
    for (final bill in billRepo.currentBills) {
      if (bill.status == BillStatus.cancelled) {
        repo.syncCancelledBill(bill.id);
      } else if (bill.status == BillStatus.confirmed) {
        repo.syncConfirmedBill(bill);
      }
    }

    void billListener(BillDetail bill) {
      if (bill.status == BillStatus.confirmed) {
        repo.syncConfirmedBill(bill);
        ref.read(_mockSettlementLedgerRevisionProvider.notifier).state++;
      } else if (bill.status == BillStatus.cancelled) {
        repo.syncCancelledBill(bill.id);
        ref.read(_mockSettlementLedgerRevisionProvider.notifier).state++;
      }
    }

    billRepo.addBillChangedListener(billListener);
    ref.onDispose(() => billRepo.removeBillChangedListener(billListener));

    repo.onBillLedgerSynced = (
      billId, {
      required obligations,
      activeBatchId,
      pendingTransferId,
    }) {
      billRepo.syncObligationsFromLedger(
        billId,
        obligations: obligations,
        activeSettlementBatchId: activeBatchId,
        pendingTransferId: pendingTransferId,
      );
      ref.invalidate(unfilteredBillListProvider);
      ref.invalidate(billListProvider);
      ref.invalidate(settlementAllBillsProvider);
      ref.invalidate(billDetailProvider(billId));
    };
  }

  ref.listen<SessionState>(billSessionProvider, (_, next) {
    if (next.userId != null) repo.currentUserId = next.userId!;
    if (next.userId != null && next.displayName != null) {
      repo.registerUserDisplayName(next.userId!, next.displayName!);
    }
  });
  if (ref.read(demoModeProvider)) {
    repo.onNotification =
        ref.read(mockNotificationSingletonProvider).pushNotification;
  }
  return repo;
});

final Provider<MockSettlementRepository> mockSettlementSingletonProvider =
    _mockSettlementSingletonProvider;

final remoteSettlementRepositoryProvider =
    Provider<RemoteSettlementRepository>((ref) {
  final session = ref.watch(billSessionProvider);
  return RemoteSettlementRepository(
    ref.watch(apiClientProvider),
    cacheStore: ref.watch(accountReadCacheProvider),
    userId: session.userId,
  );
});

final remotePaymentProfileRepositoryProvider =
    Provider<RemotePaymentProfileRepository>((ref) {
  final session = ref.watch(billSessionProvider);
  return RemotePaymentProfileRepository(
    ref.watch(apiClientProvider),
    cacheStore: ref.watch(accountReadCacheProvider),
    userId: session.userId,
  );
});

final Provider<SettlementRepository> settlementRepositoryProvider =
    Provider<SettlementRepository>((ref) {
  final demo = ref.watch(demoModeProvider);
  final session = ref.watch(billSessionProvider);
  if (!demo && session.mode == AppMode.authenticated) {
    final billRepo = ref.watch(billRepositoryProvider);
    if (billRepo is RemoteBillRepository) {
      return ref.watch(remoteSettlementRepositoryProvider);
    }
  }
  final mock = ref.watch(_mockSettlementSingletonProvider);
  if (session.userId != null) mock.currentUserId = session.userId!;
  return mock;
});

final paymentProfileRepositoryProvider =
    Provider<PaymentProfileRepository>((ref) {
  final demo = ref.watch(demoModeProvider);
  final session = ref.watch(billSessionProvider);
  if (!demo && session.mode == AppMode.authenticated) {
    final billRepo = ref.watch(billRepositoryProvider);
    if (billRepo is RemoteBillRepository) {
      return ref.watch(remotePaymentProfileRepositoryProvider);
    }
  }
  final mock = ref.watch(_mockSettlementSingletonProvider);
  if (session.userId != null) mock.currentUserId = session.userId!;
  return mock;
});

typedef DebtsQueryArgs = ({
  String scope,
  String? groupId,
  String? counterpartyId,
});

final debtsSummaryProvider = FutureProvider.autoDispose
    .family<DataEnvelope<DebtsSummaryDto>, DebtsQueryArgs>((ref, args) async {
  ref.watch(_mockSettlementLedgerRevisionProvider);
  return ref.watch(settlementRepositoryProvider).getDebtsSummary(
        scope: args.scope,
        groupId: args.groupId,
        counterpartyId: args.counterpartyId,
      );
});

final myPersonalDebtsProvider =
    FutureProvider.autoDispose<DataEnvelope<DebtsSummaryDto>>((ref) async {
  ref.watch(_mockSettlementLedgerRevisionProvider);
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (!demo && session.mode != AppMode.authenticated) {
    return DataEnvelope(
      data: const DebtsSummaryDto(
        scope: 'PERSONAL',
        myToPayVnd: 0,
        myToReceiveVnd: 0,
      ),
      fetchedAt: DateTime.now().toUtc(),
    );
  }
  return ref.watch(settlementRepositoryProvider).getDebtsSummary(
        scope: 'PERSONAL',
      );
});

final settlementBatchProvider = FutureProvider.autoDispose
    .family<DataEnvelope<SettlementBatchDto>, String>((ref, batchId) async {
  return ref.watch(settlementRepositoryProvider).getBatch(batchId);
});

final transferDetailProvider = FutureProvider.autoDispose
    .family<DataEnvelope<TransferDetailDto>, String>((ref, transferId) async {
  return ref.watch(settlementRepositoryProvider).getTransferDetail(transferId);
});

final transferRecipientQrProvider = FutureProvider.autoDispose
    .family<List<int>, String>((ref, transferId) async {
  return ref
      .watch(paymentProfileRepositoryProvider)
      .getTransferRecipientQrBytes(transferId);
});

final myPaymentProfileProvider =
    FutureProvider.autoDispose<DataEnvelope<PaymentProfileDto>>((ref) async {
  return ref.watch(paymentProfileRepositoryProvider).getMyPaymentProfile();
});

final myQrImageBytesProvider = FutureProvider.autoDispose<Uint8List?>((ref) async {
  final profileEnv = await ref.watch(myPaymentProfileProvider.future);
  if (!profileEnv.data.hasQr || profileEnv.isFromStaleCache) {
    return null;
  }
  try {
    final bytes = await ref.watch(paymentProfileRepositoryProvider).getMyQrBytes();
    if (bytes.isEmpty) return null;
    return Uint8List.fromList(bytes);
  } on ApiError catch (e) {
    if (e.statusCode == 404 || e.code == 'NOT_FOUND') {
      return null;
    }
    rethrow;
  }
});

/// Unfiltered vault bills (`limit: 100`) used by `ProfileScreen`, `DebtsScreen`,
/// and `SettlementCreateScreen` so active `billFilterProvider` filters on `/bills`
/// never corrupt payment status counts or strip source bill titles/summaries.
final settlementAllBillsProvider =
    FutureProvider.autoDispose<DataEnvelope<List<BillSummaryDto>>>((ref) async {
  return ref.watch(unfilteredBillListProvider.future);
});
