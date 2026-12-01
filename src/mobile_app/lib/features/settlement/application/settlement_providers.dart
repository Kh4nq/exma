import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/data/remote_bill_repository.dart';
import '../../bills/domain/bill_repository.dart';
import '../data/mock_settlement_repository.dart';
import '../data/remote_settlement_repository.dart';
import '../domain/settlement_models.dart';
import '../domain/settlement_repository.dart';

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

  const PickedQrImage({required this.path, this.bytes});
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
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    return picked?.path;
  }

  @override
  Future<PickedQrImage?> pickQrImageWithBytes() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return null;
    Uint8List? bytes;
    try {
      bytes = await picked.readAsBytes();
    } catch (_) {
      bytes = null;
    }
    return PickedQrImage(path: picked.path, bytes: bytes);
  }
}

final qrImagePickerProvider = Provider<QrImagePicker>(
  (ref) => const GalleryQrImagePicker(),
);

final _mockSettlementSingletonProvider = Provider<MockSettlementRepository>((ref) {
  final repo = MockSettlementRepository();
  ref.listen<SessionState>(billSessionProvider, (_, next) {
    if (next.userId != null) repo.currentUserId = next.userId!;
    if (next.userId != null && next.displayName != null) {
      repo.registerUserDisplayName(next.userId!, next.displayName!);
    }
  });
  return repo;
});

final mockSettlementSingletonProvider = _mockSettlementSingletonProvider;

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

final settlementRepositoryProvider = Provider<SettlementRepository>((ref) {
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
  return ref.watch(settlementRepositoryProvider).getDebtsSummary(
        scope: args.scope,
        groupId: args.groupId,
        counterpartyId: args.counterpartyId,
      );
});

final myPersonalDebtsProvider =
    FutureProvider.autoDispose<DataEnvelope<DebtsSummaryDto>>((ref) async {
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

/// Unfiltered vault bills (`limit: 100`) used by `ProfileScreen`, `DebtsScreen`,
/// and `SettlementCreateScreen` so active `billFilterProvider` filters on `/bills`
/// never corrupt payment status counts or strip source bill titles/summaries.
final settlementAllBillsProvider =
    FutureProvider.autoDispose<DataEnvelope<List<BillSummaryDto>>>((ref) async {
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (!demo && session.mode == AppMode.unauthenticated) {
    return DataEnvelope(
      data: const <BillSummaryDto>[],
      fetchedAt: DateTime.now().toUtc(),
    );
  }
  return ref
      .watch(billRepositoryProvider)
      .listBills(const BillFilterQuery(view: 'VAULT', limit: 100));
});
